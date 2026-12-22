# Số dư ban đầu `SODU`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** mã nguồn `Timori-ke-toan-app/opening.mjs`; `test-so-du-ban-dau.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Khi một công ty bắt đầu dùng phần mềm kế toán, kế toán khai ngày bắt đầu và nhập số dư tại ngày đó theo từng nhóm: số dư tài khoản, tiền ngân hàng và quỹ, công nợ khách hàng, nhà cung cấp, nhân viên, tồn kho, vốn góp theo từng cổ đông. Công cụ dụng cụ, tài sản cố định và chi phí trả trước lấy từ sổ tài sản. Tất cả hợp thành một chứng từ số dư đầu kỳ. Kế toán trưởng kiểm tra rồi ghi sổ; khi ghi sổ, số dư đầu của từng tài khoản ngân hàng, quỹ được chuyển cho TIMORI ONE để chặn âm quỹ và đối chiếu sao kê.

**Yêu cầu kỹ thuật:** Mỗi nhóm nhập tối đa 20.000 dòng. Màn hình tổng quan hiện tình trạng số dư ban đầu của mọi công ty người dùng được giao. Chưa có số liệu về khối lượng.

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
    D -- "Còn lỗi" --> B
    D -- "Ghi sổ" --> E(["Kết thúc"])
    E -. "Cần sửa" .-> F["Kế toán trưởng bỏ ghi sổ để sửa"]
    F --> B
```

Kế toán viên khai ngày bắt đầu dùng phần mềm, rồi nhập số dư ở từng nhóm. Mỗi lần lưu một nhóm, phần mềm lập lại chứng từ số dư đầu kỳ ở trạng thái nháp. Tài sản cố định, công cụ dụng cụ và chi phí trả trước không nhập ở đây mà mở thẻ ở sổ tài sản với ngày bắt đầu dùng trước ngày số dư; phần mềm tự đưa nguyên giá và hao mòn lũy kế vào chứng từ. Màn hình hiện danh sách kiểm tra. Kế toán trưởng ghi sổ khi không còn lỗi. Sau khi ghi sổ, muốn sửa thì Kế toán trưởng bỏ ghi sổ trước.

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

Nếu kế toán xóa hết mọi dòng của mọi nhóm, chứng từ nháp bị hủy và màn hình trở về tình trạng chưa có số liệu. Trạng thái Nháp và Đã ghi sổ là trạng thái của chứng từ số dư đầu kỳ (xem CHUNGTUKT).

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chưa khai ngày | Công ty chưa có ngày số dư ban đầu; chưa nhập được nhóm nào | `opening_meta` trống |
| Nháp | Đã có số liệu, chứng từ số dư đầu kỳ đang nháp, còn sửa được | `draft` |
| Đã ghi sổ | Số dư đã vào sổ sách; mọi nhóm bị khóa sửa | `posted` |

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
| Danh sách kiểm tra | Khi mở màn hình | Lỗi (chặn ghi sổ), cảnh báo, thông tin: cân Nợ – Có, đủ tài khoản ngân hàng, khế ước vay, vốn góp, tồn kho, tài sản, TK không còn chi tiết, số dư ngược tính chất | `checks()` |
| Số dư đầu tài khoản ngân hàng, quỹ | Khi ghi sổ | Lưu ở danh mục tài khoản ngân hàng, quỹ; TIMORI ONE lấy về để chặn âm quỹ, đối chiếu sao kê | `cash_accounts.opening_balance` |
| Tổng quan các công ty | Khi mở màn hình tổng quan | Ngày số dư, số dòng từng nhóm, tổng Nợ, Có, số lỗi, cảnh báo | `summary()` |
| Nhật ký | Mỗi lần khai ngày, lưu nhóm, ghi sổ, bỏ ghi sổ | Nhật ký thao tác | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Mỗi công ty có một ngày số dư ban đầu và một chứng từ số dư đầu kỳ.
- **R2** Phải khai ngày số dư ban đầu trước khi nhập số dư.
- **R3** Ngày số dư ban đầu không được sau ngày của chứng từ đã ghi sổ sớm nhất.
- **R4** Mỗi số dư nhập vào đúng nhóm của tài khoản; nhóm Số dư tài khoản không nhận tài khoản đã có nhóm riêng.
- **R5** Tài khoản theo dõi công nợ phải có đối tượng.
- **R6** Chỉ ghi sổ khi tổng dư Nợ bằng tổng dư Có và không còn lỗi trong danh sách kiểm tra.
- **R7** Chỉ Kế toán trưởng ghi sổ và bỏ ghi sổ số dư ban đầu.
- **R8** Đã ghi sổ thì không sửa ngày, không sửa nhóm nào cho đến khi bỏ ghi sổ.
- **R9** Tài sản cố định, CCDC, chi phí trả trước chỉ lấy từ sổ tài sản; không nhập tay ở đây.
- **R10** Khi ghi sổ, số dư đầu và ngày của từng tài khoản ngân hàng, quỹ được cập nhật theo số dư ban đầu.
- **R11** Vốn góp chủ sở hữu nhập theo từng cổ đông có trong hồ sơ pháp lý của công ty.
- **R12** Lưu một nhóm là thay toàn bộ các dòng cũ của nhóm đó.

**Edge case**

- **E1** Có tài khoản ngân hàng, quỹ đã duyệt chưa nhập số dư → cảnh báo, yêu cầu nhập cả số dư 0 để xác nhận.
- **E2** Tổng Nợ khác tổng Có → lỗi, chặn ghi sổ; phần mềm gợi ý thường do chưa nhập vốn 4111 hoặc lợi nhuận chưa phân phối 4211 (R6).
- **E3** Đã có chứng từ ghi sổ trước ngày số dư → chặn khai ngày đó (R3); nếu xảy ra sau khi khai ngày thì hiện lỗi và chặn ghi sổ số dư.
- **E4** Dư Có TK 341 theo từng bên cho vay khác dư nợ đầu kỳ của khế ước vay từ TIMORI ONE → cảnh báo.
- **E5** Vốn góp của một cổ đông lớn hơn số đã góp theo hồ sơ pháp lý, hoặc tổng vốn góp lớn hơn vốn điều lệ → cảnh báo.
- **E6** TK 4111 nhập ở nhóm Số dư tài khoản → lỗi, yêu cầu chuyển sang nhóm Vốn góp.
- **E7** Mã hàng có số lượng nhưng giá trị 0 → cảnh báo.
- **E8** Tài khoản đã nhập nay có tài khoản con hoặc ngừng theo dõi → lỗi, sửa ở nhóm tương ứng.
- **E9** Chứng từ số dư đầu kỳ lập riêng ngoài màn hình này → cảnh báo kiểm tra tính trùng.
- **E10** Kế toán hủy chứng từ số dư cũ rồi nhập lại → phần mềm nhường mã tham chiếu và lập chứng từ mới.
- **E11** Kế toán viên mở chứng từ số dư đầu kỳ ở danh sách Chứng từ và bấm ghi sổ → phải bị chặn như ở màn hình này (R7, R6). ⚠ Hiện kế toán viên ghi sổ được, phần mềm bỏ qua danh sách kiểm tra và không cập nhật số dư đầu tài khoản ngân hàng, quỹ cho TIMORI ONE.
- **E12** Kế toán sửa tay chứng từ số dư nháp ở danh sách Chứng từ → lần lưu nhóm sau, phần mềm lập lại chứng từ theo số liệu màn hình này. ⚠ Hiện phần sửa tay bị ghi đè mà không báo.
- **E13** Hai người cùng lưu một nhóm → người lưu sau phải được báo có thay đổi. ⚠ Hiện người lưu sau ghi đè toàn bộ nhóm của người trước (R12).
- **E14** Đã ghi sổ số dư, sau đó ghi sổ một chứng từ thường có ngày trước ngày số dư → phải bị chặn. ⚠ Hiện không chặn, chỉ hiện lỗi ở danh sách kiểm tra số dư ban đầu.
- **E15** Ghi sổ xong → số dư đầu tài khoản ngân hàng, quỹ cần sang TIMORI ONE ngay. ⚠ Hiện lệnh báo ngay cho TIMORI ONE chưa được nối; TIMORI ONE nhận ở lần lấy danh mục định kỳ.
- **E16** Bỏ ghi sổ khi ngày số dư thuộc kỳ đã khóa → chặn (xem CHUNGTUKT-R6).

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Khai ngày, nhập và sửa các nhóm, phân loại CCDC hay chi phí trả trước khi chưa ghi sổ; xem | `ketoan` |
| Kế toán trưởng, KTTH | Như Kế toán viên; ghi sổ và bỏ ghi sổ số dư ban đầu | `ktt` |
| Chỉ xem (Chủ tịch, CFO, Kiểm soát nội bộ) | Xem số dư và danh sách kiểm tra | `viewer` |
| Quản trị hệ thống | Như Kế toán trưởng ở mọi công ty | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Ngày số dư ban đầu | Ngày công ty bắt đầu dùng phần mềm kế toán | `opening_meta.date` |
| Chứng từ số dư đầu kỳ | Chứng từ tổng hợp mọi số dư ban đầu của công ty | `OB`, mã tham chiếu `OPENING` |
| Nhóm số dư | Một màn hình nhập số dư theo loại tài khoản | `section` |
| Số dư ngược tính chất | Tài khoản thường dư Nợ mà đang dư Có, hoặc ngược lại | `nature` |
| Hồ sơ pháp lý | Thông tin đăng ký doanh nghiệp, cổ đông, vốn góp lấy từ TIMORI ONE | `company_legal` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ kế toán | Chứng từ số dư đầu kỳ ghi sổ, bỏ ghi sổ theo quy tắc chung |
| Tài sản cố định, CCDC | Cung cấp thẻ tài sản có từ trước ngày số dư (nguyên giá, hao mòn, số tháng còn phân bổ) |
| Hàng tồn kho | Nhận tồn đầu kỳ theo mã hàng, kho |
| Khoản vay | Cung cấp dư nợ đầu kỳ khế ước để đối chiếu TK 341 |
| Hồ sơ pháp lý công ty | Cung cấp cổ đông, số đã góp, vốn điều lệ |
| Duyệt khai báo (TIMORI ONE) | Tài khoản ngân hàng, quỹ phải được duyệt mới nhập số dư được; nhận lại số dư đầu để chặn âm quỹ, đối chiếu sao kê |
| Hệ thống tài khoản | Quyết định tài khoản chi tiết dùng được |
