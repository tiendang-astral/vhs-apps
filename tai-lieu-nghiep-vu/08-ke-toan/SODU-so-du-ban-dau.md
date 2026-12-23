# Số dư ban đầu `SODU`

> **Căn cứ:** mã nguồn `Timori-ke-toan-app/opening.mjs`; `test-so-du-ban-dau.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Khi một công ty bắt đầu dùng phần mềm kế toán, kế toán khai ngày bắt đầu và nhập số dư tại ngày đó theo từng nhóm: số dư tài khoản, tiền ngân hàng và quỹ, công nợ khách hàng, nhà cung cấp, nhân viên, tồn kho, vốn góp theo từng cổ đông. Công cụ dụng cụ, tài sản cố định và chi phí trả trước lấy từ sổ tài sản. Tất cả hợp thành một chứng từ số dư đầu kỳ. Kế toán trưởng kiểm tra rồi ghi sổ; khi ghi sổ, số dư đầu của từng tài khoản ngân hàng, quỹ được chuyển cho TIMORI ONE để chặn âm quỹ và đối chiếu sao kê.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán viên khai ngày số dư ban đầu"] --> B["Kế toán viên nhập số dư từng nhóm"]
    subgraph TS["Tài sản cố định, CCDC"]
        C["Kế toán mở thẻ tài sản có từ trước ngày số dư"]
    end
    C --> D
    B --> D{"Kế toán trưởng kiểm tra, ghi sổ"}
    D -- "Còn lỗi: sửa lại" --> B
    D -- "Ghi sổ" --> E(["Kết thúc"])
    E -. "Bỏ ghi sổ để sửa" .-> F["Kế toán trưởng bỏ ghi sổ"]
    F --> B
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chưa khai ngày" as none
    state "Nháp" as draft
    state "Đã ghi sổ" as posted
    [*] --> none
    none --> draft: Khai ngày, nhập số dư
    draft --> posted: Kế toán trưởng ghi sổ
    posted --> draft: Kế toán trưởng bỏ ghi sổ
    posted --> [*]
```

**Ghi chú**

- Xóa hết mọi dòng của mọi nhóm → chứng từ nháp bị hủy, màn hình về tình trạng chưa có số liệu.
- Nháp và Đã ghi sổ là trạng thái của chứng từ số dư đầu kỳ, theo vòng trạng thái chung của chứng từ kế toán.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chưa khai ngày | Công ty chưa có ngày số dư ban đầu; chưa nhập được nhóm nào | `opening_meta` trống | – |
| Nháp | Đã có số liệu, chứng từ số dư đầu kỳ đang nháp, còn sửa được | `draft` | `setDate()` · `saveSection()` · `unpost()` · sửa thẻ tài sản liên quan |
| Đã ghi sổ | Số dư đã vào sổ sách; mọi nhóm bị khóa sửa | `posted` | `post()` |

## 3. Input & Output

**Input** – thông tin kế toán nhập:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày số dư ban đầu | Có, trước khi nhập nhóm nào | Không sau ngày của chứng từ đã ghi sổ sớm nhất; không thuộc kỳ đã khóa sổ; không đổi được khi đã ghi sổ | `opening_meta.date` |
| Tài khoản | Có, trừ nhóm ngân hàng và tồn kho | TK chi tiết đang theo dõi, đúng nhóm (bảng Theo loại) | `acc` |
| Dư Nợ / dư Có | Có một trong hai | Số nguyên không âm; không nhập cả hai trên một dòng | `debit` · `credit` |
| Đối tượng | Với TK theo dõi công nợ | Thuộc công ty; bắt buộc với 131, 331, 141, 334, 1388, 3388, 136, 336, 244, 344, 341, 1288, 2288, 138, 338 | `partner_id` |
| Số, ngày hóa đơn; hạn thanh toán | Không | Dùng cho tuổi nợ; thiếu ngày hóa đơn thì tuổi nợ tính từ ngày số dư | `ref_no` · `ref_date` · `due_date` |
| Tài khoản ngân hàng / quỹ | Với nhóm ngân hàng, quỹ | Tài khoản đã duyệt của công ty; TK kế toán lấy theo tài khoản đó | `cash_id` |
| Mã hàng, kho, số lượng | Với nhóm tồn kho | Không phải dịch vụ; có giá trị thì phải có số lượng; TK kho lấy theo mã hàng | `item_id` · `wh_id` · `qty` |
| Ghi chú | Không | Tối đa 300 ký tự | `note` |
| Loại tài sản CC | Không | Công cụ dụng cụ hoặc Chi phí trả trước (cùng TK 242) | `cc_type` |

**Theo loại** – các nhóm số dư:

| | Số dư tài khoản | Ngân hàng, quỹ | Khách hàng | Nhà cung cấp | Nhân viên | Tồn kho | Vốn góp | CCDC, TSCĐ, chi phí trả trước |
|---|---|---|---|---|---|---|---|---|
| Mã nhóm | `acc` | `bank` | `cust` | `supp` | `emp` | `stock` | `equity` | `ccdc` · `asset` · `prepaid` |
| Tài khoản | TK không có màn hình riêng (133, 3331, 341, 421…) | Theo tài khoản ngân hàng, quỹ | 131 | 331 | 141, 334, 1388, 3388 | Theo mã hàng (15x) | 4111 | Theo thẻ tài sản |
| Thông tin bắt buộc thêm | Đối tượng với TK công nợ | Tài khoản ngân hàng / quỹ đã duyệt | Đối tượng | Đối tượng | Đối tượng | Mã hàng, số lượng | Cổ đông | Nhập ở sổ tài sản |
| Kiểm tra riêng | Không nhận TK thuộc nhóm khác | Mọi tài khoản đã duyệt phải có dòng (số dư 0 cũng nhập 0) | Đối tượng nên là khách hàng | Đối tượng nên là nhà cung cấp | Đối tượng là nhân viên | Chỉ dư Nợ | Chỉ dư Có; cổ đông phải có trong hồ sơ pháp lý | Thẻ có ngày bắt đầu dùng trước ngày số dư, đang sử dụng |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Chứng từ số dư đầu kỳ | Mỗi lần khai ngày, lưu một nhóm, hoặc sửa thẻ tài sản liên quan | Một chứng từ nháp duy nhất của công ty, mã tham chiếu OPENING | `sync()` |
| Danh sách kiểm tra | Khi mở màn hình | Lỗi (chặn ghi sổ), cảnh báo, thông tin: cân Nợ – Có, đủ tài khoản ngân hàng, khế ước vay, vốn góp, tồn kho, tài sản, TK không còn chi tiết, số dư ngược tính chất (TK thường dư Nợ mà đang dư Có, hoặc ngược lại) | `checks()` |
| Số dư đầu tài khoản ngân hàng, quỹ | Khi ghi sổ | Số dư đầu và ngày số dư lưu ở danh mục tài khoản ngân hàng, quỹ; TIMORI ONE lấy về để chặn âm quỹ, đối chiếu sao kê | `cash_accounts.opening_balance` |
| Tổng quan các công ty | Khi mở màn hình tổng quan | Mọi công ty người dùng được giao: ngày số dư, số dòng từng nhóm, tổng Nợ, Có, số lỗi, cảnh báo | `summary()` |
| Nhật ký | Mỗi lần khai ngày, lưu nhóm, ghi sổ, bỏ ghi sổ | Nhật ký thao tác | `audit()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Mỗi công ty có một ngày số dư ban đầu và một chứng từ số dư đầu kỳ.
- **R2** Không có chứng từ đã ghi sổ nào trước ngày số dư ban đầu:
  - Đã có chứng từ ghi sổ trước ngày định khai → chặn khai ngày đó.
  - Chứng từ ghi sổ trước ngày số dư xuất hiện sau khi khai ngày → danh sách kiểm tra báo lỗi, chặn ghi sổ số dư.
  - ⚠ Hiện khi số dư đã ghi sổ, ghi sổ một chứng từ thường có ngày trước ngày số dư vẫn được; chỉ danh sách kiểm tra số dư ban đầu báo lỗi.
- **R3** Mỗi số dư nhập vào đúng nhóm của tài khoản. Nhóm Số dư tài khoản không nhận tài khoản đã có nhóm riêng (ví dụ 4111 phải nhập ở nhóm Vốn góp).
- **R4** Chỉ ghi sổ khi tổng dư Nợ bằng tổng dư Có và danh sách kiểm tra không còn lỗi. Lệch Nợ – Có thì phần mềm gợi ý thường do chưa nhập vốn 4111 hoặc lợi nhuận chưa phân phối 4211.
- **R5** Đã ghi sổ thì không sửa ngày, không sửa nhóm nào cho đến khi bỏ ghi sổ.
- **R6** Tài sản cố định, CCDC, chi phí trả trước chỉ lấy từ sổ tài sản (nguyên giá, hao mòn, số tháng còn phân bổ); không nhập tay ở đây.
- **R7** Lưu một nhóm là thay toàn bộ các dòng cũ của nhóm đó. Mỗi nhóm tối đa 20.000 dòng.

**Edge case**

- **E1** Có tài khoản ngân hàng, quỹ đã duyệt chưa nhập số dư → cảnh báo, yêu cầu nhập cả số dư 0 để xác nhận.
- **E2** Dư Có TK 341 theo từng bên cho vay khác dư nợ đầu kỳ của khế ước vay từ TIMORI ONE → cảnh báo.
- **E3** Vốn góp của một cổ đông lớn hơn số đã góp theo hồ sơ pháp lý, hoặc tổng vốn góp lớn hơn vốn điều lệ → cảnh báo.
- **E4** Mã hàng có số lượng nhưng giá trị 0 → cảnh báo.
- **E5** Tài khoản đã nhập nay có tài khoản con hoặc ngừng theo dõi → lỗi, sửa ở nhóm tương ứng.
- **E6** Chứng từ số dư đầu kỳ lập riêng ngoài màn hình này → cảnh báo kiểm tra tính trùng.
- **E7** Kế toán hủy chứng từ số dư cũ rồi nhập lại → phần mềm lập chứng từ mới thay chứng từ đã hủy.
- **E8** Kế toán viên mở chứng từ số dư đầu kỳ ở danh sách Chứng từ và bấm ghi sổ → phải bị chặn như ở màn hình này (R4). ⚠ Hiện kế toán viên ghi sổ được, bỏ qua danh sách kiểm tra và không cập nhật số dư đầu tài khoản ngân hàng, quỹ cho TIMORI ONE.
- **E9** Kế toán sửa tay chứng từ số dư nháp ở danh sách Chứng từ → lần lưu nhóm sau, chứng từ được lập lại theo số liệu màn hình này. ⚠ Hiện phần sửa tay bị ghi đè mà không báo.
- **E10** Hai người cùng lưu một nhóm → người lưu sau phải được báo có thay đổi. ⚠ Hiện người lưu sau ghi đè toàn bộ nhóm của người trước (R7).
- **E11** Ghi sổ xong → số dư đầu tài khoản ngân hàng, quỹ cần sang TIMORI ONE ngay. ⚠ Hiện chưa báo ngay; TIMORI ONE chỉ nhận ở lần lấy danh mục định kỳ.
- **E12** Bỏ ghi sổ khi ngày số dư thuộc kỳ đã khóa sổ, hoặc khi việc bỏ ghi sổ làm âm kho các chứng từ xuất đã ghi sổ sau đó → chặn, như mọi chứng từ kế toán.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Khai ngày, nhập và sửa các nhóm, phân loại CCDC hay chi phí trả trước khi chưa ghi sổ; xem | `ketoan` |
| Kế toán trưởng, KTTH | Như Kế toán viên; ghi sổ và bỏ ghi sổ số dư ban đầu | `ktt` |
| Chỉ xem (Chủ tịch, CFO, Kiểm soát nội bộ) | Xem số dư và danh sách kiểm tra | `viewer` |
| Quản trị hệ thống | Như Kế toán trưởng ở mọi công ty | `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Danh mục** (phần mềm Kế toán) | |
| └ Số dư ban đầu | Khai ngày, nhập số dư từng nhóm, xem danh sách kiểm tra và tổng quan các công ty, ghi sổ, bỏ ghi sổ |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Vai trò ghi theo phần mềm Kế toán (do TIMORI ONE cấp khi đăng nhập chung), trừ các bước làm ở TIMORI ONE. Mọi tài khoản test được giao công ty VHS; thử ở công ty VHS.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán viên khai ngày, nhập số dư từng nhóm | Kế toán viên | – | test.ketoan |
| Kế toán trưởng kiểm tra, ghi sổ, bỏ ghi sổ | Kế toán trưởng | – | test.kttruong hoặc test.ktth |
| Người chỉ xem | Chỉ xem | – | test.cfo |

**Kịch bản thử nhanh:**

1. Đăng nhập phần mềm Kế toán bằng test.ketoan, chọn VHS, vào Danh mục › Số dư ban đầu, khai ngày 31/12/2025 và bấm "Lưu ngày". Ngày số dư không được thuộc kỳ đã khóa sổ: nếu VHS đang khóa sổ (ví dụ sau kịch bản Chốt báo cáo tài chính), nhờ test.chutich mở khóa trước.
2. test.ketoan mở nhóm Khách hàng, nhập dư Nợ 131 của một khách hàng 50.000.000 đ; mở nhóm Số dư tài khoản, nhập dư Có 4212 50.000.000 đ. Mong đợi: một chứng từ số dư đầu kỳ ở trạng thái Nháp; danh sách kiểm tra không còn lỗi lệch Nợ – Có; test.ketoan không có nút ghi sổ.
3. Đăng nhập test.kttruong, bấm "Ghi sổ số dư ban đầu". Mong đợi: chứng từ số dư đầu kỳ Đã ghi sổ; không sửa được các nhóm nữa.
4. test.kttruong bấm "Bỏ ghi sổ để sửa". Mong đợi: chứng từ về Nháp, test.ketoan sửa được rồi Kế toán trưởng ghi sổ lại.
5. Nhóm Ngân hàng, quỹ chỉ thử được khi VHS có tài khoản ngân hàng, quỹ đã duyệt (hiện VHS chưa có, xem tài liệu Duyệt khai báo).
