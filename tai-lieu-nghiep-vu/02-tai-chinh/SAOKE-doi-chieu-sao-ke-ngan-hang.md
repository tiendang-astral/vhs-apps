# Đối chiếu sao kê ngân hàng `SAOKE`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** mã nguồn `Timori-Quan-tri-tai-chinh/app/services/bankrec.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Ngân quỹ hoặc KTTH tải sao kê xuất từ internet banking lên TIMORI ONE để so từng giao dịch trên ngân hàng với chứng từ đã ghi sổ của đúng tài khoản đó. Phần mềm tự khớp phần lớn giao dịch; các dòng còn lại người đối chiếu khớp tay, lập chứng từ Thu Chi ngay từ dòng sao kê (phí ngân hàng, lãi tiền gửi, tiền khách chuyển…), hoặc bỏ qua có lý do. Kết quả là bảng đối chiếu tại một ngày giải thích được chênh lệch giữa số dư ngân hàng và số dư sổ, và dashboard cảnh báo tài khoản chưa khớp.

**Yêu cầu kỹ thuật:** Tệp sao kê .xlsx hoặc .csv, tối đa 5 MB và 20.000 dòng giao dịch. Màn hình xem trước hiện tối đa 500 dòng. Lập chứng từ hàng loạt tối đa 300 dòng một lần. Phần mềm nhận cột theo tiêu đề sao kê của các ngân hàng Việt Nam; nếu không nhận được thì dùng file mẫu chuẩn của phần mềm. Chưa kết nối ngân hàng tự động.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Ngân quỹ / KTTH tải sao kê, xem trước"] --> B["Xác nhận nhập"]
    B --> C["Xem dòng chưa khớp"]
    C --> D["Khớp tay với chứng từ đã ghi sổ"]
    C --> E["Bỏ qua, ghi lý do"]
    C --> G["Lập chứng từ Thu Chi từ dòng sao kê"]
    subgraph CT["Chứng từ thu chi"]
        G2{"Duyệt theo tuyến"}
    end
    G --> G2
    G2 -- "Trả lại" --> G
    G2 -- "Ghi sổ" --> K
    D --> K["Xem bảng đối chiếu"]
    E --> K
    K --> F(["Kết thúc"])
```

Người đối chiếu tải tệp sao kê; phần mềm đọc tệp, nhận tài khoản theo số tài khoản in trên sao kê, cho xem trước số dòng mới, số dòng đã nhập trước đây và các cảnh báo. Khi xác nhận, phần mềm lưu các dòng mới và tự khớp ngay. Với các dòng còn lại, người đối chiếu chọn một trong ba cách: khớp tay với chứng từ đã ghi sổ, bỏ qua kèm lý do, hoặc lập chứng từ Thu Chi từ dòng sao kê. Chứng từ lập từ sao kê đi tiếp luồng duyệt của Chứng từ thu chi; khi được ghi sổ, nó tự khớp với dòng sao kê đã sinh ra nó. Cuối cùng người đối chiếu xem bảng đối chiếu tại ngày cần chốt.

**Tuyến duyệt**

Chứng từ lập từ dòng sao kê là giao dịch tiền đã vào hoặc đã ra trên tài khoản, nên không có bước Ngân quỹ chi. Tuyến phụ thuộc vào loại chứng từ:

| Loại chứng từ lập từ sao kê | Các bước duyệt | Mã |
|---|---|---|
| Phí ngân hàng / SMS, Lãi tiền gửi | KTTH kiểm tra → Kế toán trưởng nhóm → ghi sổ | `chk → ktt` |
| Khoản thu khác (trừ giải ngân vay) | Như khoản thu thường theo ngưỡng N (CHUNGTU) | `chk → ktt → ctl → dir` · `… → pre → dir → chair` |
| Giải ngân, trả gốc, trả lãi, phí khoản vay | KTTH kiểm tra → Kế toán trưởng nhóm → CFO xác nhận | `chk → ktt → ctl` |
| Khoản chi khác | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → KSNB xác nhận | `chk → ktt → ctl → pre` |

- Công ty chưa có Kế toán trưởng nhóm thì bỏ bước này.
- Người lập là KTTH thì bỏ bước KTTH kiểm tra; Kế toán trưởng nhóm kiểm tra đầu tiên, chưa có thì CFO (CHUNGTU).

## 2. Sơ đồ trạng thái

Mỗi dòng sao kê có một trạng thái:

```mermaid
stateDiagram-v2
    state "Chưa khớp" as open
    state "Đã khớp" as matched
    state "Bỏ qua" as ignored
    [*] --> open: Nhập sao kê
    open --> matched: Tự khớp / Khớp tay
    open --> matched: Chứng từ lập từ dòng được ghi sổ
    matched --> open: Bỏ khớp / Chứng từ mở lại, hủy, sửa
    open --> ignored: Bỏ qua
    ignored --> open: Khôi phục
    open --> [*]: Xóa lần nhập
```

Dòng đã lập chứng từ vẫn ở Chưa khớp cho tới khi chứng từ đó được ghi sổ; trong lúc này dòng không khớp với chứng từ khác và không bỏ qua được. Nếu chứng từ bị xóa hoặc hủy, dòng được gỡ liên kết và trở lại như dòng chưa xử lý. Xóa một lần nhập sẽ gỡ khớp và xóa mọi dòng của lần nhập đó.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chưa khớp | Giao dịch trên ngân hàng chưa tìm được chứng từ tương ứng trên sổ (có thể đã lập chứng từ đang chờ duyệt) | `open` |
| Đã khớp | Đã ghép với một hoặc nhiều bút toán đã ghi sổ của cùng tài khoản, tổng tiền bằng nhau | `matched` |
| Bỏ qua | Người đối chiếu xác định không cần chứng từ (ví dụ giao dịch hoàn trả trong ngày, ngân hàng tự hủy) và đã ghi lý do | `ignored` |

## 3. Input & Output

**Input** – thông tin người đối chiếu nhập vào:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tệp sao kê | Có | .xlsx hoặc .csv (tệp .xls đời cũ bị từ chối); có cột Ngày và cột Ghi nợ / Ghi có hoặc cột Số tiền; tối đa 5 MB, 20.000 dòng | `file` |
| Tài khoản ngân hàng | Khi phần mềm không tự nhận được | Chỉ tài khoản ngân hàng, thuộc công ty người dùng phụ trách; nếu sao kê ghi số tài khoản khác thì bị chặn | `account_id` |
| Số dư đầu kỳ | Khi tệp không có cột số dư | Số dư trước giao dịch đầu tiên | `opening` |
| Ghi chú lần nhập | Không | – | `note` |
| Lập chứng từ: các dòng sao kê | Có | Cùng một tài khoản, cùng chiều tiền, chưa khớp, chưa bỏ qua, chưa lập chứng từ | `line_ids` |
| Lập chứng từ: loại | Không | Bỏ trống thì phần mềm gợi ý theo nội dung sao kê; phải cùng chiều với tiền trên sao kê | `kind` |
| Lập chứng từ: đối tượng, hạng mục, khoản vay, nội dung, ghi chú | Theo loại chứng từ (CHUNGTU) | Nội dung bỏ trống thì lấy nội dung sao kê | `counterparty` · `category_id` · `loan_id` · `description` · `note` |
| Lập chứng từ: gửi duyệt luôn | Không | Mặc định có | `submit` |
| Khớp tay: dòng sao kê và bút toán | Có | Cùng tài khoản; tổng sao kê bằng tổng bút toán; bút toán chưa khớp với dòng khác | `line_ids` · `entries` |
| Bỏ qua: lý do | Có | – | `note` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Lần nhập sao kê | Khi xác nhận nhập | Danh sách lần nhập của tài khoản, kèm khoảng ngày, số dư đầu và cuối, cảnh báo | `bank_statements` |
| Dòng sao kê | Khi nhập; bỏ qua dòng đã nhập trước đây | Màn hình đối chiếu của tài khoản | `bank_lines` |
| Cặp khớp | Khi tự khớp, khớp tay, hoặc chứng từ lập từ dòng được ghi sổ | Ghi rõ cách khớp (tự động, tay, từ chính dòng), người khớp và thời điểm | `bank_groups` |
| Chứng từ Thu Chi | Khi lập từ dòng sao kê | Thu Chi & Vay nợ, đi luồng duyệt CHUNGTU | `doc_cashbook.bank_origin` |
| Bảng đối chiếu tại một ngày | Khi xem tài khoản | Số dư ngân hàng, số dư sổ, chênh lệch và các khoản giải thích chênh lệch (xem Thuật ngữ) | `recon` |
| Tổng quan và cảnh báo | Khi mở trang tổng quan, Dashboard, Kiểm soát | Tài khoản chưa nhập sao kê, quá 7 ngày chưa nhập, số dòng chưa khớp, tài khoản còn lệch | `overview()` · `alerts()` |
| File mẫu sao kê chuẩn | Khi người dùng tải | Tệp Excel có số tài khoản, ô số dư đầu kỳ và cột tự kiểm tra số dư | `template()` |
| Trạng thái khớp sao kê của chứng từ | Khi phần mềm kế toán lấy chứng từ | Phần mềm kế toán dùng làm chứng cứ thanh toán không dùng tiền mặt | `invrisk.bank_match()` |
| Nhật ký tài khoản | Mỗi lần nhập, xóa, khớp, bỏ khớp, bỏ qua, lập chứng từ, tự gỡ khớp | Trên màn hình đối chiếu (50 dòng gần nhất) | `bank_events` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ Ngân quỹ, KTTH và người được giao quyền đối chiếu sao kê được nhập, khớp, bỏ qua, lập chứng từ và xóa lần nhập, trong phạm vi công ty mình phụ trách.
- **R2** Chỉ đối chiếu sao kê cho tài khoản ngân hàng, không cho quỹ tiền mặt.
- **R3** Số tài khoản in trên sao kê phải là số của tài khoản đã chọn.
- **R4** Một giao dịch chỉ được nhập một lần. Phần mềm nhận diện giao dịch theo ngày, số tiền và số dư sau giao dịch; tệp không có số dư thì theo ngày, số tiền và thứ tự trong ngày.
- **R5** Dòng sao kê chỉ khớp với bút toán đã ghi sổ của đúng tài khoản đó, và mỗi bút toán chỉ khớp một lần.
- **R6** Tự khớp chỉ ghép dòng và chứng từ cùng số tiền, cùng chiều. Ưu tiên chứng từ có số UNC xuất hiện trong nội dung sao kê (lệch tối đa 60 ngày); sau đó chọn chứng từ gần ngày nhất, trong khoảng sổ ghi trước sao kê tối đa 20 ngày hoặc sau tối đa 5 ngày. Nhiều chứng từ cùng số UNC có tổng bằng một dòng sao kê (ví dụ chi lương gộp) được khớp chung.
- **R7** Khớp tay cho phép nhiều dòng với nhiều chứng từ, nhưng tổng hai bên phải bằng nhau.
- **R8** Bỏ qua phải ghi lý do; dòng đã lập chứng từ không bỏ qua được.
- **R9** Chứng từ lập từ sao kê phải có đúng tài khoản, đúng chiều và đúng số tiền của các dòng sao kê liên kết; các dòng gộp vào một chứng từ phải cùng chiều.
- **R10** Chứng từ lập từ sao kê không cần tệp chứng từ gốc và không có bước Ngân quỹ chi; người đối chiếu được lập dù không có quyền lập Thu Chi.
- **R11** Khi chứng từ đã khớp bị mở lại, hủy hoặc đổi số tiền, phần mềm tự gỡ khớp ở lần đối chiếu tiếp theo.
- **R12** Cặp khớp giữa dòng sao kê và chứng từ lập từ chính dòng đó không bỏ khớp được; muốn sửa thì đề nghị mở lại chứng từ.
- **R13** Không xóa được lần nhập có dòng đã lập chứng từ.
- **R14** Với file mẫu chuẩn, số dư phải chạy liên tục từ số dư đầu kỳ và mọi dòng phải có số dư; có lỗi thì không cho nhập.
- **R15** Mọi thao tác đều được ghi vào nhật ký của tài khoản.

**Edge case**

*Khi đọc tệp*

- **E1** Tệp .xls đời cũ → phần mềm chặn và hướng dẫn lưu lại thành .xlsx.
- **E2** Không nhận được cột Ngày và cột số tiền → phần mềm chặn và hướng dẫn dùng tệp xuất trực tiếp từ internet banking hoặc file mẫu chuẩn.
- **E3** Tệp của ngân hàng có số dư chạy không khớp, hoặc đầu kỳ cộng phát sinh khác cuối kỳ → phần mềm cảnh báo có thể thiếu dòng, vẫn cho nhập. Với file mẫu chuẩn thì chặn (R14).
- **E4** Một dòng có cả ghi nợ và ghi có → phần mềm tách thành hai dòng và cảnh báo.
- **E5** Sao kê xếp mới nhất trước, hoặc gồm nhiều khối theo tháng → phần mềm tự sắp lại theo ngày và giờ.
- **E6** Tệp không có số tài khoản, hoặc số tài khoản trùng nhiều tài khoản → người dùng phải chọn tài khoản.
- **E7** Tệp quá 5 MB hoặc quá 20.000 dòng → phần mềm chặn, hướng dẫn tách theo tháng.

*Khi nhập*

- **E8** Nhập lại sao kê đã nhập → chỉ lưu các dòng mới; nếu không có dòng mới thì báo "Mọi dòng đã được nhập trước đây" (R4).
- **E9** Dòng mới có cùng ngày và số tiền với dòng đã nhập nhưng khác số dư hoặc định dạng tệp → phần mềm cảnh báo có thể trùng, vẫn cho nhập.
- **E10** Số dư đầu kỳ khác số dư cuối của lần nhập trước, hoặc giữa hai lần nhập cách nhau hơn 7 ngày → phần mềm cảnh báo có thể thiếu giao dịch.
- **E11** Lần nhập đầu tiên của tài khoản có số dư đầu khác số dư trên phần mềm → phần mềm cảnh báo, hướng dẫn kiểm tra số dư khai báo đầu kỳ của tài khoản.
- **E12** Hai người cùng nhập một sao kê một lúc → không có dòng nào bị lưu hai lần (R4). ⚠ Hiện người nhập sau nhận lỗi chung của hệ thống, không có thông báo dễ hiểu.

*Khi khớp và lập chứng từ*

- **E13** Hai khoản chi cùng số tiền, gần ngày nhau, chứng từ không ghi số UNC → tự khớp chọn chứng từ gần ngày nhất, có thể ghép nhầm; người đối chiếu bỏ khớp rồi khớp tay (R6).
- **E14** Khớp tay hai bên lệch tiền → phần mềm chặn và cho biết số lệch (R7).
- **E15** Bỏ qua mà không ghi lý do → phần mềm chặn (R8).
- **E16** Chọn loại chứng từ ngược chiều tiền trên sao kê, hoặc gộp dòng tiền vào với dòng tiền ra → phần mềm chặn (R9).
- **E17** Lập hàng loạt → dòng nào lỗi thì bỏ qua và báo lại để xử lý riêng; chứng từ lập được mà chưa gửi được (ví dụ thiếu đối tượng) thì để Nháp kèm lý do. Quá 300 dòng thì chặn.
- **E18** Chứng từ lập từ sao kê bị trả lại → về Nháp; người đối chiếu vẫn sửa, gửi lại hoặc xóa được (R10). Chứng từ bị xóa hoặc hủy thì dòng sao kê được gỡ liên kết.
- **E19** Lãi tiền gửi trả cuối tháng không ghi nội dung (thường gặp ở Agribank) → khoản tiền vào dưới 1 triệu đồng không có nội dung được gợi ý loại Lãi tiền gửi.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Ngân quỹ | Nhập, khớp, bỏ khớp, bỏ qua, lập chứng từ, xóa lần nhập ở mọi tài khoản ngân hàng | `treasury` |
| KTTH | Như Ngân quỹ, với tài khoản của công ty được giao | `chief_accountant` |
| Kế toán viên được giao quyền đối chiếu | Như KTTH, với công ty được giao | `bank.reconcile` |
| CFO, Kiểm soát nội bộ, Chủ tịch | Xem tổng quan và màn hình đối chiếu mọi tài khoản | `cfo` · `auditor` · `chairman` |
| Giám đốc nhóm, Kế toán trưởng nhóm | Xem tổng quan và màn hình đối chiếu tài khoản của công ty mình | `director` · `group_chief` |
| Người duyệt chứng từ lập từ sao kê | Duyệt theo tuyến ở Chứng từ thu chi | – |
| Vai trò khác | Không xem được | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Sao kê | Danh sách giao dịch trên tài khoản do ngân hàng xuất ra | `bank_statements` |
| Số dư sổ | Số dư khai báo đầu kỳ của tài khoản cộng mọi chứng từ đã ghi sổ đến ngày xem | `_book_balance()` |
| Số dư ngân hàng | Số dư đầu kỳ của lần nhập sao kê đầu tiên cộng mọi dòng sao kê đến ngày xem | `_bank_balance()` |
| Chênh lệch đầu kỳ | Số dư ngân hàng trừ số dư sổ tại ngày trước dòng sao kê đầu tiên | `open_diff` |
| Lệch thời điểm | Phần chênh do chứng từ đã khớp nhưng ghi sổ khác ngày với ngân hàng | `timing` |
| Chưa giải thích được | Phần chênh lệch còn lại sau khi trừ chênh lệch đầu kỳ, dòng chưa khớp, dòng bỏ qua, lệch thời điểm và chứng từ chưa có trên sao kê; cần bằng 0 | `unexplained` |
| File mẫu sao kê chuẩn | Tệp Excel của phần mềm để chép số liệu từ sổ phụ khi tệp ngân hàng không đọc được | `TIMORI-MAU-SAO-KE` |
| UNC | Ủy nhiệm chi; số UNC ghi trên chứng từ giúp tự khớp chính xác | `doc_no` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ thu chi | Cung cấp bút toán đã ghi sổ để khớp; nhận chứng từ Thu Chi lập từ dòng sao kê và duyệt theo tuyến. Khi chứng từ ghi sổ, mở lại hoặc hủy, kết quả khớp tự cập nhật |
| Dashboard, Kiểm soát | Hiện cảnh báo tài khoản chưa nhập sao kê, lâu chưa nhập, còn dòng chưa khớp hoặc còn lệch |
| Phần mềm kế toán | Cung cấp số dư đầu kỳ của tài khoản; nhận thông tin chứng từ đã khớp sao kê làm chứng cứ thanh toán không dùng tiền mặt |
