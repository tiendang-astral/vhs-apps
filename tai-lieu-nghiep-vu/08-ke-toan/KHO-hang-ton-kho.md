# Hàng tồn kho `KHO`

> **Căn cứ:** mã nguồn `Timori-ke-toan-app/inventory.mjs`, `catimport.mjs`, phần kho trong `server.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Kế toán khai báo danh mục vật tư, hàng hóa và các kho của từng công ty (gõ tay, nhập từ file Excel, hoặc để phần mềm tự tạo mã khi nhập hóa đơn mua vào). Mọi lần nhập, xuất, bán hàng, chuyển kho đều đi qua chứng từ kế toán có ghi mã hàng và số lượng. Khi ghi sổ, phần mềm chặn các lỗi kế toán kho hay gặp: xuất khi chưa có hàng, xuất nhầm mã, sai tài khoản kho, số lượng lẻ cho hàng đếm theo cái. Cuối kỳ, kế toán kiểm kê để xử lý chênh lệch với sổ sách, Kế toán trưởng tính giá xuất kho bình quân trước khi kết chuyển và khóa sổ. Kết quả là tồn kho theo từng mã, từng kho đúng tại mọi ngày, và báo cáo Nhập – xuất – tồn dùng để lập báo cáo tài chính.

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
    K -- "Không chênh lệch" --> G
    Q -- "Ghi sổ chứng từ chênh lệch" --> G
    G["Kế toán trưởng tính giá xuất kho bình quân"] --> CK
    subgraph KS["Kết chuyển và khóa sổ"]
        CK["Kế toán trưởng kết chuyển, khóa sổ"]
    end
    CK --> E(["Kết thúc kỳ"])
```

## 2. Sơ đồ trạng thái

Trạng thái của một mã vật tư, hàng hóa trong danh mục:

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

**Ghi chú**

- Mã Chờ rà soát vẫn dùng được trên chứng từ như mã bình thường.
- Mã Chờ rà soát tự bị xóa khi không còn chứng từ, số dư ban đầu nào dùng (ví dụ kế toán sửa chứng từ hóa đơn sang hạch toán chi phí).
- Mã bị gộp chuyển Ngừng theo dõi, tên thêm "(đã gộp vào …)".
- Mã khai tay không xóa được, chỉ ngừng theo dõi.
- Chứng từ nhập, xuất kho theo trạng thái chung của chứng từ kế toán (Nháp, Đã ghi sổ, Đã hủy). Chỉ chứng từ đã ghi sổ làm thay đổi tồn kho.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ rà soát | Phần mềm tự tạo từ hóa đơn mua vào, ghi kèm số hóa đơn nguồn; Kiểm tra số liệu nhắc rà soát | `auto_src` có giá trị | `autoItem()` |
| Đang theo dõi | Dùng được cho mọi chứng từ nhập, xuất | `active = 1` | thêm mã · nhập từ file `run()` · sửa mã (rà soát, mở lại) |
| Ngừng theo dõi | Không nhập kho thêm; vẫn xuất được phần còn tồn và vẫn nhập được số dư ban đầu | `active = 0` | sửa mã · `merge()` |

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
| File danh mục | Có | .xlsx (sheet đầu tiên) hoặc CSV (dấu phân cách ; tab hoặc , tự nhận); có cột Mã và Tên ở dòng tiêu đề. Tối đa 5.000 dòng; gói gửi lên tối đa 12 MB (file gốc khoảng 9 MB) | `file` |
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
| Kiểm tra từng dòng | Như khi khai báo tay (R1) | Mã số thuế đúng dạng 10 số, 10 số-3 số hoặc 12 số; mỗi mã số thuế chỉ một mã cho mỗi loại; hạn thanh toán 0–3.650 ngày |
| Sửa mã đã có | Cập nhật ngay | Khi bật kết nối với TIMORI ONE, đổi tên, loại, mã số thuế, địa chỉ, tài khoản ngân hàng thì bỏ qua dòng (phải sửa từng đối tượng để KTTH – kế toán phụ trách công ty ở TIMORI ONE – duyệt); hạn thanh toán vẫn cập nhật |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Tồn kho tại ngày | Khi chọn mã hàng trên chứng từ | Hiện cạnh tên hàng: tồn toàn công ty, tồn từng kho, giá vốn bình quân; báo đỏ khi xuất, bán vượt tồn | `/api/inventory/onhand` |
| Gợi ý giá bán | Khi chọn mã hàng trên dòng bán | Giá bán bình quân 12 tháng, giá lần bán gần nhất, giá lần trước bán cho chính khách này; cảnh báo bán dưới giá vốn | `sale` |
| Dòng giá vốn tự thêm | Khi ghi sổ chứng từ bán kiêm phiếu xuất | Thêm dòng Nợ giá vốn / Có tài khoản kho cùng mã, cùng số lượng; giá vốn tài khoản 632 cùng đuôi với tài khoản doanh thu (ví dụ 51134 → 63234) nếu có | `issueLines()` · `cogsFor()` |
| Giá xuất tạm tính | Khi ghi sổ dòng xuất chưa có số tiền | Số tiền = số lượng × giá bình quân tại ngày | `avgCost()` |
| Bảng tồn kho, phiếu kiểm kê | Khi xem | Theo mã, theo kho, kèm giá trị và ngày phát sinh gần nhất; màn hình kiểm kê hiện 20 lần kiểm kê gần nhất | `stockAt()` · `sheet()` |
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
| Đơn giá nhập lệch quá 50% so với giá bình quân trước đó (không xét hàng nhập từ sản xuất) | Cảnh báo | `Đơn giá nhập bất thường` |
| Mã hàng trùng tên, cùng đơn vị tính | Cảnh báo | `Mã hàng trùng tên` |
| Dòng nhập, xuất chưa gắn kho (khi công ty đã có kho) | Cảnh báo | `Dòng kho chưa gắn kho` |
| Dưới tồn tối thiểu | Thông tin | `Dưới tồn tối thiểu` |
| Hàng không nhập, xuất trên 180 ngày (xem xét dự phòng giảm giá) | Thông tin | `Hàng chậm luân chuyển` |

## 4. Quy tắc & Edge case

**Quy tắc**

*Danh mục*

- **R1** Mã hàng:
  - Trong một công ty không có hai mã cùng tên và cùng đơn vị tính. Tạo trùng thì bị chặn và phần mềm chỉ ra mã cũ.
  - Mã đã có chứng từ thì không đổi được đơn vị tính, nhóm tài khoản kho, và không đổi giữa hàng tồn kho với dịch vụ. Bị chặn thì phần mềm hướng dẫn tạo mã mới hoặc lập chứng từ chuyển tài khoản kho. Với mã Chờ rà soát, chỉ tính chứng từ đã ghi sổ.
  - Nhóm tài khoản là ba chữ số đầu: 1561 và 1562 cùng nhóm 156.
- **R2** Gộp mã là chuyển mọi dòng chứng từ của mã tạo nhầm sang mã đúng, rồi ngừng theo dõi mã tạo nhầm. Chỉ gộp được hai mã cùng đơn vị tính, cùng nhóm tài khoản kho, và mã bị gộp không có chứng từ trong kỳ đã khóa sổ.
- **R3** Mã tự tạo từ hóa đơn mua vào:
  - Tên hàng trên hóa đơn được tự khớp với mã sẵn có. Chỉ tự tạo mã mới khi dòng được hạch toán vào tài khoản kho, có số lượng, và chưa có mã cùng tên, cùng đơn vị tính (kể cả mã đang ngừng theo dõi).
  - Mã chưa rà soát không được gắn vào dòng ghi thẳng chi phí, chi phí trả trước, tài sản cố định hay xây dựng dở dang; phần mềm tự bỏ mã khỏi các dòng này.

*Ghi sổ và bỏ ghi sổ*

- **R4** Tài khoản kho là các tài khoản hàng tồn kho 152, 153, 155, 156, 157, 158. Dòng có tài khoản kho:
  - Phải có mã hàng và số lượng lớn hơn 0. Mã dịch vụ không được hạch toán vào tài khoản kho.
  - Tài khoản kho trên dòng phải cùng nhóm với tài khoản kho của mã hàng.
  - Sai một trong hai điều trên thì bị chặn, kèm nhắc kiểm tra chọn nhầm mã (ví dụ mã hàng hóa trên tài khoản nguyên vật liệu).
- **R5** Hàng đếm theo cái, bộ… chỉ nhận số lượng nguyên, cả khi ghi sổ lẫn khi kiểm kê.
- **R6** Ghi sổ không được làm âm kho (số lượng xuất cộng dồn vượt số đã nhập) tại bất kỳ ngày nào, theo từng mã và từng kho. Tồn tính theo dòng thời gian; trong cùng ngày, hàng nhập tính trước hàng xuất. Bị chặn khi:
  - Xuất trước ngày hàng về: báo tồn tại ngày đó, nhắc ghi sổ phiếu nhập trước hoặc kiểm tra ngày phiếu nhập.
  - Một phiếu có nhiều dòng cùng mã, cộng lại vượt tồn: chặn ở dòng làm âm kho.
  - Phiếu xuất lùi ngày lấy mất hàng của phiếu xuất đã ghi sổ sau đó: chỉ ra chứng từ sau bị âm kho.
  - Xuất ở kho không có hàng trong khi kho khác còn: báo tồn toàn công ty, gợi ý lập phiếu chuyển kho trước.
- **R7** Bỏ ghi sổ chứng từ nhập không được làm âm kho của các chứng từ xuất đã ghi sổ sau đó. Bị chặn thì phần mềm chỉ ra phiếu xuất cần bỏ ghi sổ trước.
- **R8** Chứng từ bán kiêm phiếu xuất:
  - Trong cùng chứng từ có cả dòng bán và dòng xuất giá vốn, số lượng bán và xuất của từng mã phải bằng nhau. Dòng xuất chọn mã khác dòng bán thì bị chặn.
  - Chỉ tự thêm dòng giá vốn khi kế toán chưa tự lập dòng xuất kho nào trên chứng từ.
  - Bỏ chọn "Kiêm phiếu xuất kho" để lập phiếu xuất riêng thì vẫn ghi sổ được; Kiểm tra số liệu nhắc "Bán hàng chưa xuất kho" đến khi có phiếu xuất.
- **R9** Kho trên dòng chứng từ:
  - Công ty đã khai báo kho thì mọi dòng nhập, xuất kho phải gắn với một kho đang dùng của công ty.
  - Chuyển kho phải có kho xuất khác kho nhập. Công ty chưa khai báo kho mà ghi Nợ và Có cùng một tài khoản kho thì bị chặn, kèm hướng dẫn khai báo kho.
- **R10** Chứng từ nháp bán, xuất vượt tồn vẫn lưu được, chỉ bị chặn khi ghi sổ. Bán dưới giá vốn vẫn lưu được sau khi người lập xác nhận (để bán thanh lý).

*Kiểm kê và giá xuất kho*

- **R11** Kiểm kê là đếm hàng thực tế tại một ngày, một kho và so với tồn đã ghi sổ tại ngày đó.
  - Có chênh lệch thì phần mềm chỉ lập chứng từ nháp. Kế toán trưởng sửa tài khoản xử lý (bắt bồi thường, tính vào chi phí, ghi thu nhập) rồi ghi sổ.
  - Số thực tế khớp sổ sách thì không lập chứng từ, chỉ lưu biên bản kiểm kê.
- **R12** Giá xuất kho:
  - Là giá bình quân gia quyền cả kỳ của toàn công ty: (giá trị tồn đầu kỳ + giá trị nhập trong kỳ) chia (số lượng tồn đầu kỳ + số lượng nhập trong kỳ). Không tính riêng theo kho.
  - Kế toán trưởng chạy Tính giá xuất kho trước khi kết chuyển. Việc này chỉ thay số tiền các dòng xuất đã ghi sổ trong kỳ, không đụng kỳ đã khóa sổ.
  - Xuất hết hàng trong kỳ thì dòng xuất cuối cùng nhận phần chênh lệch làm tròn để giá trị tồn về đúng 0 đồng.

*Nhập từ file*

- **R13** Nhập danh mục từ file:
  - Bấm "Kiểm tra file" chỉ xem trước, không ghi gì vào danh mục; chỉ khi bấm "Nhập vào danh mục" mới ghi.
  - Mỗi mã hàng qua đúng các kiểm tra như khi khai báo tay (R1).
  - Dòng lỗi (mã xuất hiện hai lần trong file, thiếu mã, tên hoặc đơn vị tính, loại không hợp lệ, mã kho không có) được bỏ qua và báo lý do; các dòng khác vẫn nhập.
  - File quá 5.000 dòng hoặc không có dòng tiêu đề chứa cột Mã và Tên thì bị chặn cả file.

**Edge case**

*Danh mục và mã tự tạo*

- **E1** Kế toán trưởng rà soát mã tự tạo và đổi loại hoặc tài khoản kho → phần mềm điền lại tài khoản kho mới trên các chứng từ nháp đang dùng mã đó. ⚠ Hiện kế toán viên bấm Lưu mã cũng được tính là đã rà soát.
- **E2** Dòng hóa đơn mua vào hạch toán vào chi phí sản xuất dở dang (154) → không nên tự tạo mã vì 154 không phải tài khoản kho (R3). ⚠ Hiện vẫn tự tạo mã cho dòng 154 và xếp là hàng hóa.
- **E3** Khai báo mã trên tài khoản tổng hợp (ví dụ 156) khi công ty đã mở tài khoản chi tiết 1561 → nên chặn ngay khi khai báo. ⚠ Hiện cho lưu; đến khi ghi sổ chứng từ bán kiêm phiếu xuất hoặc chứng từ kiểm kê mới bị chặn.

*Kho*

- **E4** Công ty bắt đầu khai báo kho khi đã có chứng từ kho cũ không gắn kho → tồn cũ nằm ở nhóm "chưa gắn kho", xuất theo kho bị chặn; Kiểm tra số liệu cảnh báo "Dòng kho chưa gắn kho". ⚠ Hiện chưa gắn kho hàng loạt được; phải bỏ ghi sổ, sửa từng chứng từ cũ, và không làm được với chứng từ trong kỳ đã khóa.
- **E5** Ngừng dùng một kho còn hàng → nên chặn hoặc yêu cầu chuyển hết hàng đi trước. ⚠ Hiện cho ngừng; sau đó mọi phiếu xuất, chuyển kho từ kho này bị chặn, hàng bị kẹt đến khi mở lại kho.

*Kiểm kê và tính giá*

- **E6** Kiểm kê hai lần cùng ngày, cùng kho trước khi ghi sổ chứng từ chênh lệch lần đầu → lần sau phải bị chặn hoặc tính tiếp từ lần trước. ⚠ Hiện mỗi lần lưu lập thêm một chứng từ chênh lệch đầy đủ; ghi sổ cả hai sẽ điều chỉnh gấp đôi.
- **E7** Mã chênh lệch chưa từng có giá (chưa nhập kho lần nào) → cần báo kế toán nhập giá. ⚠ Hiện ghi chênh lệch vào biên bản nhưng bỏ qua, không lập dòng điều chỉnh và không báo.
- **E8** Chạy Tính giá xuất kho sau khi đã kết chuyển cuối kỳ → giá vốn đổi làm số kết chuyển sai, cần chặn hoặc nhắc kết chuyển lại. ⚠ Hiện không kiểm tra đã kết chuyển hay chưa.

*Nhập từ file*

- **E9** File .xls (Excel 97-2003) hoặc file Excel đặt mật khẩu → báo không đọc được, hướng dẫn lưu lại dạng .xlsx. Tệp đổi đuôi cũng được nhận ra đúng loại.
- **E10** Nhập khách hàng, nhà cung cấp gần trùng tên với đối tượng đã có (khác cách viết "Công ty TNHH…") → nên cảnh báo như khi thêm tay. ⚠ Hiện chỉ kiểm tra trùng mã số thuế, không kiểm tra tên gần trùng.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Khai báo, sửa mã hàng và kho; nhập danh mục từ file; lập, ghi sổ chứng từ nhập, xuất, bán, chuyển kho; kiểm kê; xem tồn kho, báo cáo, Kiểm tra số liệu của công ty được giao | `ketoan` |
| Kế toán trưởng | Như kế toán viên; thêm: rà soát mã tự tạo, gộp mã trùng, bỏ ghi sổ, quyết định xử lý chênh lệch kiểm kê, Tính giá xuất kho, kết chuyển, khóa sổ | `ktt` |
| Quản trị | Như Kế toán trưởng, ở mọi công ty | `admin` |
| Chỉ xem | Xem danh mục, tồn kho, phiếu kiểm kê, báo cáo của công ty được giao; không thao tác | `viewer` |
| Hành chính nhân sự | Không xem phần kho | `hcns` |

Công ty chưa được Chủ tịch duyệt ở TIMORI ONE hoặc bị từ chối thì không ai ghi được dữ liệu kho. Kỳ đã khóa sổ thì không kiểm kê, không ghi hay bỏ ghi sổ chứng từ kho, không tính giá xuất kho.

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Danh mục** (phần mềm Kế toán) | |
| ├ Vật tư, hàng hóa | Khai báo, sửa, nhập mã hàng từ file; rà soát mã Chờ rà soát; gộp mã trùng |
| └ Kho hàng | Khai báo kho |
| **Sổ sách** (phần mềm Kế toán) | |
| ├ Nhập – xuất – tồn kho | Xem báo cáo nhập, xuất, tồn theo mã hàng |
| ├ Tồn kho theo kho | Xem tồn từng mã ở từng kho |
| └ Kiểm kê kho | Nhập số đếm thực tế, lập chứng từ chênh lệch |
| **Cuối kỳ** (phần mềm Kế toán) | |
| └ Kết chuyển & khóa sổ › nút Tính giá xuất kho | Tính giá xuất kho |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Vai trò ghi theo phần mềm Kế toán (do TIMORI ONE cấp khi đăng nhập chung), trừ các bước làm ở TIMORI ONE. Mọi tài khoản test được giao công ty VHS; thử ở công ty VHS.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán khai báo kho, mã hàng; lập, ghi sổ chứng từ kho; kiểm kê | Kế toán viên | – | test.ketoan |
| Kế toán trưởng rà soát mã tự tạo, gộp mã, quyết định xử lý chênh lệch, tính giá xuất kho, bỏ ghi sổ | Kế toán trưởng | – | test.kttruong hoặc test.ktth |
| Người chỉ xem | Chỉ xem | – | test.cfo |

**Kịch bản thử nhanh:**

1. Đăng nhập phần mềm Kế toán bằng test.ketoan, chọn VHS. Ở Danh mục › Kho hàng thêm kho KHO-T; ở Danh mục › Vật tư, hàng hóa thêm mã VT-TEST, đơn vị cái, TK kho 152.
2. test.ketoan lập và ghi sổ chứng từ nhập kho ngày 01/12/2026: 10 cái VT-TEST vào KHO-T, đơn giá 100.000 đ, Có 331 một nhà cung cấp. Lập chứng từ xuất kho 12 cái ngày 02/12/2026 và bấm ghi sổ. Mong đợi: bị chặn vì xuất quá số tồn; sửa thành 4 cái thì ghi sổ được.
3. test.ketoan vào Sổ sách › Kiểm kê kho, ngày 15/12/2026, chọn KHO-T, nhập số thực tế 5, bấm "Lập chứng từ chênh lệch". Mong đợi: chứng từ nháp ghi thiếu 1 cái (Nợ 1381).
4. Đăng nhập test.kttruong, mở chứng từ chênh lệch, chọn cách xử lý rồi ghi sổ. Vào Cuối kỳ › Kết chuyển & khóa sổ, đặt kỳ 01/12/2026 – 31/12/2026, bấm "Tính giá xuất kho".
5. Mở Sổ sách › Nhập – xuất – tồn kho kỳ tháng 12/2026. Mong đợi: VT-TEST nhập 10, xuất 5, tồn 5 cái.
