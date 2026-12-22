# Hàng tồn kho `KHO`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** mã nguồn `Timori-ke-toan-app/inventory.mjs`, `catimport.mjs`, phần kho trong `server.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Kế toán khai báo danh mục vật tư, hàng hóa và các kho của từng công ty (gõ tay, nhập từ file Excel, hoặc để phần mềm tự tạo mã khi nhập hóa đơn mua vào). Mọi lần nhập, xuất, bán hàng, chuyển kho đều đi qua chứng từ kế toán có ghi mã hàng và số lượng. Khi ghi sổ, phần mềm chặn các lỗi kế toán kho hay gặp: xuất khi chưa có hàng, xuất nhầm mã, sai tài khoản kho, số lượng lẻ cho hàng đếm theo cái. Cuối kỳ, kế toán kiểm kê để xử lý chênh lệch với sổ sách, Kế toán trưởng tính giá xuất kho bình quân trước khi kết chuyển và khóa sổ. Kết quả là tồn kho theo từng mã, từng kho đúng tại mọi ngày, và báo cáo Nhập – xuất – tồn dùng để lập báo cáo tài chính.

**Yêu cầu kỹ thuật:** Mỗi lần nhập danh mục từ file tối đa 5.000 dòng; gói dữ liệu gửi lên tối đa 12 MB (file gốc khoảng 9 MB). Chỉ đọc file .xlsx (sheet đầu tiên) hoặc CSV. Màn hình kiểm kê hiện 20 lần kiểm kê gần nhất. Tồn kho được tính lại từ toàn bộ chứng từ đã ghi sổ mỗi lần xem hoặc ghi sổ, không lưu sẵn. Chưa có số liệu về khối lượng mã hàng và chứng từ.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán khai báo kho, mã hàng (gõ tay hoặc nhập từ Excel)"] --> C
    subgraph HD["Hóa đơn điện tử"]
        B["Kế toán nhập hóa đơn mua vào; hàng mới được tự tạo mã"]
    end
    B --> R{"Kế toán trưởng rà soát mã tự tạo"}
    R -- "Lưu" --> C
    C["Kế toán lập chứng từ nhập, xuất, bán, chuyển kho và ghi sổ"] --> K
    K["Cuối kỳ: kế toán kiểm kê, nhập số đếm thực tế"] --> Q{"Kế toán trưởng quyết định xử lý chênh lệch"}
    Q -- "Ghi sổ chứng từ chênh lệch" --> G
    G["Kế toán trưởng tính giá xuất kho bình quân"] --> CK
    subgraph KS["Kết chuyển và khóa sổ"]
        CK["Kế toán trưởng kết chuyển, khóa sổ"]
    end
    CK --> E(["Kết thúc kỳ"])
```

Kế toán khai báo kho (nếu công ty quản lý nhiều kho) và danh mục mã hàng. Mã hàng còn được phần mềm tự tạo khi nhập hóa đơn mua vào có hàng chưa có trong danh mục; các mã này nằm ở trạng thái "Chờ rà soát" cho đến khi Kế toán trưởng kiểm tra loại hàng, tài khoản kho, đơn vị tính và bấm Lưu. Trong kỳ, kế toán lập các chứng từ nhập kho, xuất kho, bán hàng (mặc định kiêm phiếu xuất), chuyển kho và ghi sổ; mỗi lần ghi sổ phần mềm kiểm tra tồn kho. Cuối kỳ, kế toán kiểm kê: phần mềm lập chứng từ nháp cho phần thừa, thiếu để Kế toán trưởng quyết định cách xử lý rồi ghi sổ. Sau đó Kế toán trưởng chạy "Tính giá xuất kho" để cập nhật giá vốn theo bình quân cả kỳ, rồi mới kết chuyển và khóa sổ.

**Tuyến duyệt**

Hàng tồn kho không có tuyến duyệt nhiều cấp. Hai bước cần Kế toán trưởng:

| Việc | Người thực hiện | Mã |
|---|---|---|
| Rà soát mã hàng tự tạo từ hóa đơn | Kế toán trưởng mở mã ở Danh mục vật tư, hàng hóa, kiểm tra rồi bấm Lưu | `auto_src → NULL` |
| Quyết định xử lý chênh lệch kiểm kê | Kế toán trưởng sửa tài khoản xử lý trên chứng từ nháp (bắt bồi thường, tính vào chi phí, ghi thu nhập) rồi ghi sổ | `NVK` nháp |
| Gộp mã trùng, tính giá xuất kho, bỏ ghi sổ | Chỉ Kế toán trưởng | `need(…, 'ktt')` |

## 2. Sơ đồ trạng thái

Sơ đồ dưới là trạng thái của một mã vật tư, hàng hóa trong danh mục. Chứng từ nhập, xuất kho đi theo trạng thái chung của chứng từ kế toán (Nháp, Đã ghi sổ, Đã hủy), và chỉ chứng từ đã ghi sổ mới làm thay đổi tồn kho.

```mermaid
stateDiagram-v2
    state "Chờ rà soát" as auto
    state "Đang theo dõi" as active
    state "Ngừng theo dõi" as inactive
    [*] --> active: Khai báo tay hoặc nhập từ file
    [*] --> auto: Tự tạo khi nhập hóa đơn
    auto --> active: Kế toán trưởng rà soát, bấm Lưu
    auto --> [*]: Tự xóa khi không còn chứng từ dùng
    active --> inactive: Ngừng theo dõi hoặc bị gộp vào mã khác
    inactive --> active: Mở lại
```

Mã "Chờ rà soát" vẫn dùng được trên chứng từ như mã bình thường. Khi kế toán sửa chứng từ bỏ mã này đi và không còn chứng từ, số dư ban đầu nào dùng nó, phần mềm tự xóa mã khỏi danh mục. Mã bị gộp chuyển sang Ngừng theo dõi và tên được thêm "(đã gộp vào …)". Mã khai tay không xóa được, chỉ ngừng theo dõi.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ rà soát | Phần mềm tự tạo từ hóa đơn mua vào, ghi kèm số hóa đơn nguồn; Kiểm tra số liệu nhắc rà soát | `auto_src` có giá trị |
| Đang theo dõi | Dùng được cho mọi chứng từ nhập, xuất | `active = 1` |
| Ngừng theo dõi | Không nhập kho thêm; vẫn xuất được phần còn tồn và vẫn nhập được số dư ban đầu | `active = 0` |

## 3. Input & Output

**Input** – thông tin khai báo mã vật tư, hàng hóa:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Mã | Có | Tối đa 30 ký tự, không trùng trong công ty | `code` |
| Tên | Có | Tối đa 300 ký tự. Không được trùng cả tên lẫn đơn vị tính với mã khác (không phân biệt dấu, hoa thường, khoảng trắng) | `name` |
| Đơn vị tính | Có | Không đổi được khi mã đã có chứng từ | `unit` |
| Loại | Không | Hàng hóa, Nguyên vật liệu, Công cụ dụng cụ, Thành phẩm, Dịch vụ (xem bảng Theo loại). Mặc định Hàng hóa | `kind` |
| Tài khoản kho | Với hàng tồn kho | Phải thuộc nhóm tài khoản của loại và có trong hệ thống tài khoản; được dùng tài khoản chi tiết (ví dụ 1561). Không đổi sang nhóm khác khi đã có chứng từ | `stock_acc` |
| Kho mặc định | Không | Kho của công ty; dùng khi dòng chứng từ không chọn kho | `wh_id` |
| Tồn tối thiểu | Không | Số không âm; dưới mức này Kiểm tra số liệu nhắc | `min_qty` |
| Chỉ số nguyên | Không | Bật thì số lượng phải là số nguyên. Các đơn vị cái, chiếc, bộ, con, hộp, thùng, kiện, cuộn, tấm, cây, bao, chai, lon, gói, quyển, đôi, máy, pallet… luôn coi là số nguyên | `int_qty` · `INT_UNITS` |
| Đang theo dõi | Không | Mặc định có | `active` |

Thông tin khai báo kho:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Mã kho, tên kho | Có | Mã không trùng trong công ty | `warehouses.code` · `name` |
| Địa chỉ | Không | Tối đa 300 ký tự | `address` |
| Đang dùng | Không | Kho ngừng dùng không chọn được trên chứng từ | `active` |

Thông tin kho trên dòng chứng từ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Mã hàng, số lượng | Khi dòng có tài khoản kho | Số lượng lớn hơn 0 | `item_id` · `qty` |
| Kho nhập / kho xuất | Khi công ty đã khai báo kho | Bỏ trống thì lấy kho mặc định của mã hàng; không có kho mặc định thì bị chặn | `wh_d` · `wh_c` |
| Số tiền dòng xuất | Không | Bỏ trống thì khi ghi sổ phần mềm tính theo giá bình quân tại ngày | `amount` |
| Kiêm phiếu xuất kho | Không | Chỉ ở chứng từ bán hàng, phiếu thu, báo có; mặc định chọn | `issue_stock` |

Thông tin kiểm kê, tính giá, gộp mã và nhập từ file:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày kiểm kê | Có | Không thuộc kỳ đã khóa sổ | `date` |
| Kho kiểm kê | Khi công ty có kho | Kho của công ty | `wh_id` |
| Số đếm thực tế | Không | Số không âm; số nguyên với hàng đếm. Ô bỏ trống thì mã đó không xét | `counts[].actual` |
| Lý do chênh lệch | Không | Tối đa 200 ký tự, ghi vào diễn giải dòng | `counts[].reason` |
| Kỳ tính giá xuất kho | Có | Từ ngày – đến ngày; ngày đầu kỳ không thuộc kỳ đã khóa | `from` · `to` |
| Mã bị gộp, mã giữ lại | Có | Hai mã khác nhau, cùng công ty, cùng đơn vị tính, cùng nhóm tài khoản kho | `from_id` · `to_id` |
| File danh mục | Có | .xlsx hoặc CSV (dấu phân cách ; tab hoặc , tự nhận); có cột Mã và Tên ở dòng tiêu đề | `file` |
| Mã đã có thì cập nhật | Không | Không chọn: giữ nguyên mã cũ. Chọn: cập nhật theo file, ô trống giữ giá trị cũ | `update` |

**Theo loại** – điểm khác nhau giữa các loại mã hàng:

| | Hàng hóa | Nguyên vật liệu | Công cụ dụng cụ | Thành phẩm | Dịch vụ |
|---|---|---|---|---|---|
| Mã loại | `HH` | `VT` | `CCDC` | `TP` | `DV` |
| Tài khoản kho | 156 hoặc 158 | 152 | 153 | 155 | Không có |
| Theo dõi nhập – xuất – tồn | Có | Có | Có | Có | Không; không được hạch toán vào tài khoản kho |
| Tự tạo mã từ hóa đơn | Khi dòng hạch toán vào 156 | Khi vào 152 | Khi vào 153 | Khi vào 155 | Không |

Mọi loại hàng tồn kho đều được hạch toán qua hàng mua đang đi đường (151) và hàng gửi đi bán (157) mà không bị coi là sai tài khoản.

Điểm khác nhau giữa hai danh mục nhập từ file:

| | Vật tư, hàng hóa | Khách hàng, nhà cung cấp, nhân viên |
|---|---|---|
| Mã danh mục | `items` | `partners` |
| Cột trong file mẫu | Mã, Tên, Đơn vị tính, Loại, TK kho, Mã kho mặc định, Tồn tối thiểu, Chỉ số nguyên | Mã, Tên, Loại (KH, NCC, NV, KHAC), Mã số thuế, Địa chỉ, Số tài khoản ngân hàng, Hạn thanh toán |
| Kiểm tra từng dòng | Như khi khai báo tay (R1–R5) | Mã số thuế đúng dạng 10 số, 10 số-3 số hoặc 12 số; mỗi mã số thuế chỉ một mã cho mỗi loại; hạn thanh toán 0–3.650 ngày |
| Sửa mã đã có | Cập nhật ngay | Khi bật kết nối với TIMORI ONE, đổi tên, loại, mã số thuế, địa chỉ, tài khoản ngân hàng thì bỏ qua dòng (phải sửa từng đối tượng để KTTH duyệt); hạn thanh toán vẫn cập nhật |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Tồn kho tại ngày | Khi chọn mã hàng trên chứng từ | Hiện cạnh tên hàng: tồn toàn công ty, tồn từng kho, giá vốn bình quân; báo đỏ khi xuất, bán vượt tồn | `/api/inventory/onhand` |
| Gợi ý giá bán | Khi chọn mã hàng trên dòng bán | Giá bán bình quân 12 tháng, giá lần bán gần nhất, giá lần trước bán cho chính khách này; cảnh báo bán dưới giá vốn | `sale` |
| Dòng giá vốn tự thêm | Khi ghi sổ chứng từ bán kiêm phiếu xuất | Thêm dòng Nợ giá vốn / Có tài khoản kho cùng mã, cùng số lượng; giá vốn tài khoản 632 cùng đuôi với tài khoản doanh thu (ví dụ 51134 → 63234) nếu có | `issueLines()` · `cogsFor()` |
| Giá xuất tạm tính | Khi ghi sổ dòng xuất chưa có số tiền | Số tiền = số lượng × giá bình quân tại ngày | `avgCost()` |
| Bảng tồn kho, phiếu kiểm kê | Khi xem | Theo mã, theo kho, kèm giá trị và ngày phát sinh gần nhất | `stockAt()` · `sheet()` |
| Chứng từ chênh lệch kiểm kê | Khi lưu kiểm kê có chênh lệch | Chứng từ nháp: thiếu Nợ 1381 / Có kho, thừa Nợ kho / Có 3381, theo giá bình quân; lưu kèm biên bản kiểm kê | `stocktakes` · `NVK` |
| Giá xuất kho cuối kỳ | Khi Kế toán trưởng chạy Tính giá xuất kho | Cập nhật số tiền mọi dòng xuất đã ghi sổ trong kỳ | `costing()` |
| Báo cáo Nhập – xuất – tồn | Khi xem | Chỉ chứng từ đã ghi sổ; có nút xem gồm chứng từ nháp (giá trị tạm tính) và ô "Vì sao số liệu kho có thể chưa đủ" | `R.stockMoves()` · `stock_gaps` |
| Kết quả kiểm tra kho | Màn Kiểm tra số liệu | Các mục ở bảng dưới; gửi sang TIMORI ONE cùng kết quả kiểm tra kế toán | `checks()` |
| Kết quả nhập từ file | Khi bấm Kiểm tra file và khi nhập | Từng dòng: Thêm mới, Cập nhật, Giữ nguyên hoặc Lỗi kèm lý do | `run()` |
| File mẫu | Khi tải | File .xlsx có sheet Danh mục (dòng mẫu) và sheet Hướng dẫn | `/api/catalog-template` |
| Nhật ký | Mỗi lần khai báo, gộp mã, kiểm kê, tính giá, nhập file, tự tạo hoặc tự xóa mã | Nhật ký thao tác của công ty | `audit()` |

Các mục kiểm tra kho trên màn Kiểm tra số liệu:

| Mục | Mức | Mã |
|---|---|---|
| Âm kho trong kỳ (dữ liệu cũ hoặc nhập khẩu trước khi có kiểm soát) | Lỗi | `Âm kho trong kỳ` |
| Còn hàng nhưng giá trị bằng 0 hoặc âm | Lỗi | `Còn hàng nhưng giá trị ≤ 0` |
| Dòng ghi tài khoản kho khác tài khoản của mã hàng | Lỗi | `TK kho khác TK của mặt hàng` |
| Số lượng lẻ cho hàng đếm | Lỗi | `Số lượng lẻ cho hàng đếm` |
| Mã hàng tự tạo từ hóa đơn chưa rà soát | Cảnh báo | `Mã hàng tự tạo từ hóa đơn chưa rà soát` |
| Hết hàng nhưng còn giá trị; chưa tính giá xuất kho | Cảnh báo | `Hết hàng nhưng còn giá trị` · `Chưa tính giá xuất kho` |
| Bán dưới giá vốn | Cảnh báo | `Bán dưới giá vốn` |
| Chứng từ nháp bán, xuất vượt tồn; phiếu xuất nháp vượt tồn | Cảnh báo | `Chứng từ nháp bán / xuất vượt tồn` · `Phiếu xuất nháp vượt tồn` |
| Bán hàng chưa xuất kho; xuất kho giá vốn chưa có doanh thu | Cảnh báo | `Bán hàng chưa xuất kho` · `Xuất kho giá vốn chưa có doanh thu` |
| Đơn giá nhập lệch quá 50% so với giá bình quân trước đó | Cảnh báo | `Đơn giá nhập bất thường` |
| Mã hàng trùng tên, cùng đơn vị tính | Cảnh báo | `Mã hàng trùng tên` |
| Dòng nhập, xuất chưa gắn kho (khi công ty đã có kho) | Cảnh báo | `Dòng kho chưa gắn kho` |
| Dưới tồn tối thiểu | Thông tin | `Dưới tồn tối thiểu` |
| Hàng không nhập, xuất trên 180 ngày (xem xét dự phòng giảm giá) | Thông tin | `Hàng chậm luân chuyển` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

*Danh mục*

- **R1** Trong một công ty không có hai mã hàng cùng tên và cùng đơn vị tính.
- **R2** Tài khoản kho của mã hàng phải thuộc đúng nhóm tài khoản của loại hàng.
- **R3** Mã hàng đã có chứng từ thì không đổi được đơn vị tính, nhóm tài khoản kho, và không đổi giữa hàng tồn kho với dịch vụ. Với mã đang chờ rà soát, chỉ tính chứng từ đã ghi sổ.
- **R4** Chỉ gộp được hai mã cùng đơn vị tính, cùng nhóm tài khoản kho, và mã bị gộp không có chứng từ trong kỳ đã khóa sổ. Gộp xong, mọi dòng chứng từ của mã bị gộp chuyển sang mã giữ lại.
- **R5** Phần mềm chỉ tự tạo mã hàng từ hóa đơn mua vào khi dòng hàng được hạch toán vào tài khoản kho, có số lượng, và chưa có mã cùng tên, cùng đơn vị tính (kể cả mã đang ngừng theo dõi).
- **R6** Mã tự tạo chưa rà soát không được gắn vào dòng ghi thẳng chi phí, chi phí trả trước, tài sản cố định hay xây dựng dở dang; phần mềm tự gỡ mã khỏi các dòng này.

*Ghi sổ và bỏ ghi sổ*

- **R7** Dòng có tài khoản kho phải có mã hàng và số lượng lớn hơn 0; mã dịch vụ không được hạch toán vào tài khoản kho.
- **R8** Tài khoản kho trên dòng chứng từ phải cùng nhóm với tài khoản kho của mã hàng.
- **R9** Hàng đếm theo cái, bộ… chỉ nhận số lượng nguyên, cả khi ghi sổ lẫn khi kiểm kê.
- **R10** Mã ngừng theo dõi không được nhập kho thêm, trừ số dư ban đầu.
- **R11** Ghi sổ không được làm tồn kho âm tại bất kỳ ngày nào, theo từng mã và từng kho. Tồn được tính theo dòng thời gian; trong cùng ngày, hàng nhập được tính trước hàng xuất.
- **R12** Bỏ ghi sổ chứng từ nhập không được làm âm kho của các chứng từ xuất đã ghi sổ sau đó.
- **R13** Trong cùng một chứng từ có cả dòng bán và dòng xuất giá vốn, số lượng bán và số lượng xuất của từng mã phải bằng nhau.
- **R14** Chứng từ bán kiêm phiếu xuất chỉ được tự thêm dòng giá vốn khi kế toán chưa tự lập dòng xuất kho nào trên chứng từ.
- **R15** Khi công ty đã khai báo kho, mọi dòng nhập, xuất kho phải gắn với một kho đang dùng của công ty; chuyển kho phải có kho xuất khác kho nhập.
- **R16** Chứng từ nháp bán, xuất vượt tồn vẫn lưu được và chỉ bị chặn khi ghi sổ; bán dưới giá vốn vẫn lưu được sau khi người lập xác nhận (để bán thanh lý).

*Kiểm kê và giá xuất kho*

- **R17** Kiểm kê so số thực tế với tồn đã ghi sổ tại ngày kiểm kê và chỉ lập chứng từ nháp; việc xử lý chênh lệch do Kế toán trưởng quyết định trước khi ghi sổ.
- **R18** Giá xuất kho là giá bình quân gia quyền cả kỳ của toàn công ty, tính bằng (giá trị tồn đầu kỳ + giá trị nhập trong kỳ) chia (số lượng tồn đầu kỳ + số lượng nhập trong kỳ); không tính riêng theo kho.
- **R19** Khi xuất hết hàng trong kỳ, dòng xuất cuối cùng nhận phần chênh lệch làm tròn để giá trị tồn về đúng 0 đồng.
- **R20** Tính giá xuất kho chỉ thay số tiền của các dòng xuất đã ghi sổ trong kỳ, không đụng kỳ đã khóa sổ.

*Nhập từ file*

- **R21** Bấm "Kiểm tra file" chỉ xem trước, không ghi gì vào danh mục; chỉ khi bấm "Nhập vào danh mục" mới ghi.
- **R22** Một dòng lỗi không chặn các dòng khác; dòng lỗi được bỏ qua và báo lý do.
- **R23** Mỗi mã hàng nhập từ file qua đúng các kiểm tra như khi khai báo tay (R1–R3).

**Edge case**

*Danh mục và mã tự tạo*

- **E1** Tạo mã mới cùng tên, cùng đơn vị tính với mã đã có, chỉ khác dấu hoặc hoa thường (ví dụ "KỆ  SELECTIVE 3 TẦNG") → phần mềm chặn và chỉ ra mã cũ (R1).
- **E2** Đổi đơn vị tính, tài khoản kho hoặc đổi sang dịch vụ cho mã đã có chứng từ → phần mềm chặn, hướng dẫn tạo mã mới hoặc lập chứng từ chuyển tài khoản kho (R3).
- **E3** Gộp hai mã khác đơn vị tính, khác tài khoản kho, hoặc mã bị gộp có chứng từ trong kỳ đã khóa → phần mềm chặn (R4).
- **E4** Kế toán trưởng rà soát mã tự tạo và đổi loại hoặc tài khoản kho → phần mềm điền lại tài khoản kho mới trên các chứng từ nháp đang dùng mã đó. ⚠ Hiện kế toán viên bấm Lưu mã cũng được tính là đã rà soát, không riêng Kế toán trưởng.
- **E5** Dòng hóa đơn mua vào được hạch toán vào chi phí sản xuất dở dang (154) → không nên tự tạo mã hàng vì đây không phải tài khoản kho (R5). ⚠ Hiện phần mềm vẫn tự tạo mã cho dòng 154 và xếp là hàng hóa.
- **E6** Kế toán sửa chứng từ hóa đơn sang hạch toán chi phí → mã tự tạo bị gỡ khỏi dòng; nếu không còn chứng từ hay số dư ban đầu nào dùng thì mã tự bị xóa (R6).
- **E7** Khai báo mã trên tài khoản tổng hợp (ví dụ 156) trong khi công ty đã mở tài khoản chi tiết 1561 → nên chặn ngay khi khai báo. ⚠ Hiện phần mềm cho lưu, đến khi ghi sổ chứng từ bán kiêm phiếu xuất hoặc chứng từ kiểm kê (dòng lấy tài khoản của mã) mới bị chặn vì dùng tài khoản tổng hợp.

*Ghi sổ, bỏ ghi sổ*

- **E8** Xuất trước ngày hàng về → phần mềm chặn, báo tồn tại ngày đó và nhắc ghi sổ phiếu nhập trước hoặc kiểm tra ngày phiếu nhập (R11).
- **E9** Một phiếu có nhiều dòng cùng mã, cộng lại vượt tồn → phần mềm chặn ở dòng làm âm kho (R11).
- **E10** Lập phiếu xuất lùi ngày, lấy mất hàng của phiếu xuất đã ghi sổ sau đó → phần mềm chặn và chỉ ra chứng từ sau bị âm kho (R11).
- **E11** Xuất ở kho không có hàng trong khi kho khác còn → phần mềm chặn, báo tồn toàn công ty và gợi ý lập phiếu chuyển kho trước (R11, R15).
- **E12** Bỏ ghi sổ phiếu nhập mà hàng đã được xuất → phần mềm chặn và chỉ ra phiếu xuất cần bỏ ghi sổ trước (R12).
- **E13** Chứng từ bán mã này nhưng dòng xuất giá vốn lại chọn mã khác → phần mềm chặn vì số lượng bán và xuất từng mã không khớp (R13).
- **E14** Bỏ chọn "Kiêm phiếu xuất kho" để lập phiếu xuất riêng → ghi sổ được; Kiểm tra số liệu nhắc "Bán hàng chưa xuất kho" đến khi có phiếu xuất (R14).
- **E15** Chọn mã dịch vụ trên dòng tài khoản kho, hoặc mã hàng hóa trên tài khoản nguyên vật liệu → phần mềm chặn và nhắc kiểm tra chọn nhầm mã (R7, R8).
- **E16** Chuyển kho mà kho xuất trùng kho nhập; hoặc công ty chưa khai báo kho mà ghi Nợ và Có cùng một tài khoản kho → phần mềm chặn, hướng dẫn khai báo kho (R15).

*Kho*

- **E17** Công ty bắt đầu khai báo kho khi đã có chứng từ kho cũ không gắn kho → tồn cũ nằm ở nhóm "chưa gắn kho", nên xuất theo kho bị chặn; Kiểm tra số liệu cảnh báo "Dòng kho chưa gắn kho". ⚠ Hiện chưa có chức năng gắn kho hàng loạt; phải bỏ ghi sổ và sửa từng chứng từ cũ, và không làm được với chứng từ trong kỳ đã khóa.
- **E18** Ngừng dùng một kho còn hàng → nên chặn hoặc yêu cầu chuyển hết hàng đi trước. ⚠ Hiện phần mềm cho ngừng dùng; sau đó mọi phiếu xuất, chuyển kho từ kho này đều bị chặn nên hàng bị kẹt cho đến khi mở lại kho.

*Kiểm kê và tính giá*

- **E19** Công ty có kho mà không chọn kho kiểm kê, số đếm âm, hoặc số lẻ cho hàng đếm → phần mềm chặn (R9).
- **E20** Số thực tế khớp sổ sách → không lập chứng từ, chỉ lưu biên bản kiểm kê.
- **E21** Kiểm kê hai lần cùng ngày, cùng kho trước khi ghi sổ chứng từ chênh lệch lần đầu → lần sau phải bị chặn hoặc tính tiếp từ lần trước. ⚠ Hiện mỗi lần lưu đều lập thêm một chứng từ chênh lệch đầy đủ, ghi sổ cả hai sẽ điều chỉnh gấp đôi.
- **E22** Mã chênh lệch chưa từng có giá (chưa nhập kho lần nào) → cần báo cho kế toán nhập giá. ⚠ Hiện phần mềm ghi chênh lệch vào biên bản nhưng bỏ qua, không lập dòng điều chỉnh và không báo.
- **E23** Chạy Tính giá xuất kho khi ngày đầu kỳ thuộc kỳ đã khóa sổ → phần mềm chặn (R20).
- **E24** Chạy Tính giá xuất kho sau khi đã kết chuyển cuối kỳ → giá vốn thay đổi làm số kết chuyển không còn đúng, cần chặn hoặc nhắc kết chuyển lại. ⚠ Hiện phần mềm không kiểm tra đã kết chuyển hay chưa.

*Nhập từ file*

- **E25** File .xls (Excel 97-2003) hoặc file Excel đặt mật khẩu → phần mềm báo không đọc được và hướng dẫn lưu lại dạng .xlsx. Phần mềm nhận dạng Excel theo nội dung tệp, không theo đuôi.
- **E26** File quá 5.000 dòng, không có dòng tiêu đề chứa cột Mã và Tên → phần mềm chặn cả file.
- **E27** Một mã xuất hiện hai lần trong file, thiếu mã, tên hoặc đơn vị tính, loại không hợp lệ, mã kho không có → dòng đó báo Lỗi, các dòng khác vẫn nhập (R22).
- **E28** Mã đã có trong danh mục mà không chọn "cập nhật" → dòng hiện Giữ nguyên, không thay đổi gì.
- **E29** Nhập khách hàng, nhà cung cấp gần trùng tên với đối tượng đã có (khác cách viết "Công ty TNHH…") → nên cảnh báo như khi thêm tay. ⚠ Hiện nhập từ file chỉ kiểm tra trùng mã số thuế, không kiểm tra tên gần trùng.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Khai báo, sửa mã hàng và kho; nhập danh mục từ file; lập, ghi sổ chứng từ nhập, xuất, bán, chuyển kho; kiểm kê; xem tồn kho, báo cáo, Kiểm tra số liệu của công ty được giao | `ketoan` |
| Kế toán trưởng | Như kế toán viên; thêm: rà soát mã tự tạo, gộp mã trùng, bỏ ghi sổ, quyết định xử lý chênh lệch kiểm kê, Tính giá xuất kho, kết chuyển, khóa sổ | `ktt` |
| Quản trị | Như Kế toán trưởng, ở mọi công ty | `admin` |
| Chỉ xem | Xem danh mục, tồn kho, phiếu kiểm kê, báo cáo của công ty được giao; không thao tác | `viewer` |
| Hành chính nhân sự | Không xem phần kho | `hcns` |

Công ty chưa được Chủ tịch duyệt ở TIMORI ONE hoặc bị từ chối thì không ai ghi được dữ liệu kho. Kỳ đã khóa sổ thì không kiểm kê, không ghi hay bỏ ghi sổ chứng từ kho, không tính giá xuất kho.

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Tài khoản kho | Các tài khoản hàng tồn kho: hàng mua đang đi đường, nguyên vật liệu, công cụ dụng cụ, thành phẩm, hàng hóa, hàng gửi đi bán, hàng hóa kho bảo thuế | `STOCK` = 152, 153, 155, 156, 157, 158 |
| Nhóm tài khoản | Ba chữ số đầu của tài khoản; 1561 và 1562 cùng nhóm 156 | `fam()` |
| Âm kho | Số lượng xuất cộng dồn vượt số lượng đã nhập tại một thời điểm | `firstNegative()` |
| Kiêm phiếu xuất kho | Chứng từ bán hàng đồng thời là phiếu xuất: khi ghi sổ phần mềm tự thêm dòng giá vốn | `issue_stock` |
| Giá bình quân tại ngày | Giá trị tồn chia số lượng tồn tính đến ngày chứng từ, dùng tạm cho dòng xuất chưa có giá | `avgCost()` |
| Giá bình quân cuối kỳ | Giá xuất kho chính thức của kỳ, Kế toán trưởng chạy trước khi kết chuyển | `costing()` |
| Mã tự tạo | Mã hàng phần mềm tạo khi nhập hóa đơn mua vào có hàng chưa có trong danh mục | `auto_src` |
| Gộp mã | Chuyển mọi chứng từ của mã tạo nhầm sang mã đúng rồi ngừng theo dõi mã tạo nhầm | `merge()` |
| Kiểm kê | Đếm hàng thực tế và so với sổ sách tại một ngày, một kho | `stocktake()` |
| KTTH | Kế toán phụ trách công ty ở TIMORI ONE | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ kế toán và ghi sổ | Mọi nhập, xuất kho đi qua chứng từ; khi ghi sổ, bỏ ghi sổ, chứng từ gọi các kiểm tra kho ở tài liệu này |
| Hóa đơn điện tử (nhập XML, quét cổng thuế) | Tạo chứng từ mua vào, tự khớp tên hàng với mã sẵn có và tự tạo mã hàng mới chờ rà soát |
| Số dư ban đầu | Nhập tồn kho đầu kỳ theo mã và kho; được phép với cả mã đang ngừng theo dõi |
| Giá thành sản xuất | Xuất nguyên vật liệu vào sản xuất và nhập kho thành phẩm; nhập từ sản xuất không bị xét là đơn giá nhập bất thường |
| Kết chuyển và khóa sổ | Chạy sau Tính giá xuất kho; khóa sổ chặn mọi thay đổi số liệu kho trong kỳ đã khóa |
| Dự phòng | Nhận gợi ý xem xét dự phòng giảm giá cho hàng chậm luân chuyển |
| Danh mục khách hàng, nhà cung cấp, nhân viên | Dùng chung chức năng nhập từ file; sửa thông tin đối tác đã có vẫn phải qua KTTH duyệt |
| Kiểm tra kế toán hằng tuần (TIMORI ONE) | Nhận các mục kiểm tra kho cùng kết quả Kiểm tra số liệu của phần mềm kế toán |
| Báo cáo tài chính | Dùng số liệu Nhập – xuất – tồn sau khi đã tính giá xuất kho |
