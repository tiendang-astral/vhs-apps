# Đối chiếu sao kê ngân hàng `SAOKE`

> **Căn cứ:** mã nguồn `Timori-Quan-tri-tai-chinh/app/services/bankrec.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Ngân quỹ hoặc KTTH (kế toán phụ trách công ty) tải sao kê xuất từ internet banking lên TIMORI ONE để so từng giao dịch trên ngân hàng với chứng từ đã ghi sổ của đúng tài khoản đó. Phần mềm tự khớp phần lớn giao dịch; các dòng còn lại người đối chiếu khớp tay, lập chứng từ Thu Chi ngay từ dòng sao kê (phí ngân hàng, lãi tiền gửi, tiền khách chuyển…), hoặc bỏ qua có lý do. Kết quả là bảng đối chiếu tại một ngày giải thích được chênh lệch giữa số dư ngân hàng và số dư sổ, và dashboard cảnh báo tài khoản chưa khớp.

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
    G2 -- "Duyệt, ghi sổ" --> K
    D --> K["Xem bảng đối chiếu"]
    E --> K
    K --> F(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Phí ngân hàng / SMS, Lãi tiền gửi | KTTH kiểm tra → Kế toán trưởng nhóm → ghi sổ | `chk → ktt` |
| Khoản thu khác (trừ giải ngân vay) | Như khoản thu thường theo ngưỡng N (CHUNGTU) | `chk → ktt → ctl → dir` · `… → pre → dir → chair` |
| Giải ngân, trả gốc, trả lãi, phí khoản vay | KTTH kiểm tra → Kế toán trưởng nhóm → CFO xác nhận | `chk → ktt → ctl` |
| Khoản chi khác | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → KSNB xác nhận | `chk → ktt → ctl → pre` |

## 2. Sơ đồ trạng thái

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

**Ghi chú**

- Trạng thái tính cho từng dòng sao kê.
- Dòng đã lập chứng từ vẫn ở Chưa khớp cho tới khi chứng từ được ghi sổ; trong lúc này không khớp với chứng từ khác và không bỏ qua được.
- Chứng từ lập từ dòng bị xóa hoặc hủy → dòng được gỡ liên kết, trở lại như dòng chưa xử lý.
- Chứng từ đã khớp bị mở lại, hủy hoặc đổi số tiền → tự gỡ khớp ở lần mở đối chiếu tiếp theo.
- Xóa một lần nhập → gỡ khớp và xóa mọi dòng của lần nhập đó.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chưa khớp | Giao dịch trên ngân hàng chưa tìm được chứng từ tương ứng trên sổ (có thể đã lập chứng từ đang chờ duyệt) | `open` | `commit()` · `unmatch()` · `ignore()` khôi phục · tự gỡ khớp `_cleanup()` |
| Đã khớp | Đã ghép với một hoặc nhiều bút toán đã ghi sổ của cùng tài khoản, tổng tiền bằng nhau | `matched` | `auto_match()` · `match()` |
| Bỏ qua | Người đối chiếu xác định không cần chứng từ (ví dụ giao dịch hoàn trả trong ngày, ngân hàng tự hủy) và đã ghi lý do | `ignored` | `ignore()` |

## 3. Input & Output

**Input** – thông tin người đối chiếu nhập vào:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tệp sao kê | Có | .xlsx hoặc .csv (tệp .xls đời cũ bị từ chối); có cột Ngày và cột Ghi nợ / Ghi có hoặc cột Số tiền; tối đa 5 MB, 20.000 dòng | `file` |
| Tài khoản ngân hàng | Khi phần mềm không tự nhận được | Chỉ tài khoản ngân hàng, thuộc công ty người dùng phụ trách; nếu sao kê ghi số tài khoản khác thì bị chặn | `account_id` |
| Số dư đầu kỳ | Khi tệp không có cột số dư | Số dư trước giao dịch đầu tiên | `opening` |
| Ghi chú lần nhập | Không | – | `note` |
| Lập chứng từ: các dòng sao kê | Có | Cùng một tài khoản, cùng chiều tiền, chưa khớp, chưa bỏ qua, chưa lập chứng từ. Lập hàng loạt tối đa 300 dòng một lần | `line_ids` |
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
| Bảng đối chiếu tại một ngày | Khi xem tài khoản | Số dư ngân hàng, số dư sổ, chênh lệch và các khoản giải thích chênh lệch (R8) | `recon` |
| Tổng quan và cảnh báo | Khi mở trang tổng quan, Dashboard, Kiểm soát | Tài khoản chưa nhập sao kê, quá 7 ngày chưa nhập, số dòng chưa khớp, tài khoản còn lệch | `overview()` · `alerts()` |
| File mẫu sao kê chuẩn | Khi người dùng tải | Tệp Excel có số tài khoản, ô số dư đầu kỳ và cột tự kiểm tra số dư | `template()` |
| Trạng thái khớp sao kê của chứng từ | Khi phần mềm kế toán lấy chứng từ | Phần mềm kế toán dùng làm chứng cứ thanh toán không dùng tiền mặt | `invrisk.bank_match()` |
| Nhật ký tài khoản | Mỗi lần nhập, xóa, khớp, bỏ khớp, bỏ qua, lập chứng từ, tự gỡ khớp | Trên màn hình đối chiếu (50 dòng gần nhất) | `bank_events` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Trước khi nhập, phần mềm cho xem trước số dòng mới, số dòng đã nhập trước đây và các cảnh báo (hiện tối đa 500 dòng). Xác nhận thì lưu dòng mới và tự khớp ngay. Chưa kết nối ngân hàng tự động; sao kê do người đối chiếu tải lên.
- **R2** Một giao dịch chỉ được nhập một lần. Giao dịch nhận theo ngày, số tiền và số dư sau giao dịch; tệp không có số dư thì theo ngày, số tiền và thứ tự trong ngày. Nhập lại sao kê cũ thì chỉ lưu dòng mới; không có dòng mới thì báo "Mọi dòng đã được nhập trước đây".
- **R3** File mẫu sao kê chuẩn (tệp Excel của phần mềm, dùng khi tệp ngân hàng không đọc được): số dư phải chạy liên tục từ số dư đầu kỳ và mọi dòng phải có số dư; sai thì không cho nhập.
- **R4** Khớp:
  - Dòng sao kê chỉ khớp với bút toán đã ghi sổ của đúng tài khoản đó; mỗi bút toán chỉ khớp một lần.
  - Tự khớp chỉ ghép cùng số tiền, cùng chiều. Ưu tiên chứng từ có số UNC (ủy nhiệm chi) xuất hiện trong nội dung sao kê, lệch tối đa 60 ngày. Sau đó chọn chứng từ gần ngày nhất, sổ ghi trước sao kê tối đa 20 ngày hoặc sau tối đa 5 ngày.
  - Nhiều chứng từ cùng số UNC có tổng bằng một dòng sao kê (ví dụ chi lương gộp) được khớp chung.
  - Hai khoản cùng số tiền, gần ngày, không ghi số UNC có thể bị tự khớp nhầm; người đối chiếu bỏ khớp rồi khớp tay.
  - Khớp tay được nhiều dòng với nhiều chứng từ; hai bên lệch tiền thì phần mềm báo số lệch.
- **R5** Cặp khớp giữa dòng sao kê và chứng từ lập từ chính dòng đó không bỏ khớp được; muốn sửa thì đề nghị mở lại chứng từ.
- **R6** Chứng từ lập từ sao kê:
  - Phải đúng tài khoản, đúng chiều và đúng số tiền của các dòng sao kê liên kết.
  - Không cần tệp chứng từ gốc, không có bước Ngân quỹ chi (tiền đã vào hoặc ra trên tài khoản).
  - Người đối chiếu được lập dù không có quyền lập Thu Chi.
  - Công ty chưa có Kế toán trưởng nhóm thì bỏ bước này. Người lập là KTTH thì bỏ bước KTTH kiểm tra; Kế toán trưởng nhóm kiểm tra đầu tiên, chưa có thì CFO (CHUNGTU).
- **R7** Không xóa được lần nhập có dòng đã lập chứng từ.
- **R8** Bảng đối chiếu tại một ngày:
  - Số dư sổ: số dư đầu kỳ khai báo của tài khoản cộng mọi chứng từ đã ghi sổ đến ngày xem.
  - Số dư ngân hàng: số dư đầu kỳ của lần nhập sao kê đầu tiên cộng mọi dòng sao kê đến ngày xem.
  - Chênh lệch được giải thích bằng: chênh lệch đầu kỳ (tại ngày trước dòng sao kê đầu tiên), dòng chưa khớp, dòng bỏ qua, lệch thời điểm (chứng từ đã khớp nhưng ghi sổ khác ngày với ngân hàng) và chứng từ chưa có trên sao kê.
  - Phần còn lại là chưa giải thích được, cần bằng 0.

**Edge case**

*Khi đọc tệp*

- **E1** Không nhận được cột Ngày và cột số tiền → phần mềm chặn, hướng dẫn dùng tệp xuất trực tiếp từ internet banking hoặc file mẫu chuẩn. Phần mềm nhận cột theo tiêu đề sao kê của các ngân hàng Việt Nam.
- **E2** Tệp ngân hàng có số dư chạy không khớp, hoặc đầu kỳ cộng phát sinh khác cuối kỳ → cảnh báo có thể thiếu dòng, vẫn cho nhập. Với file mẫu chuẩn thì chặn (R3).
- **E3** Một dòng có cả ghi nợ và ghi có → tách thành hai dòng và cảnh báo.
- **E4** Sao kê xếp mới nhất trước, hoặc gồm nhiều khối theo tháng → tự sắp lại theo ngày và giờ.
- **E5** Tệp không có số tài khoản, hoặc số tài khoản trùng nhiều tài khoản → người dùng phải chọn tài khoản.

*Khi nhập*

- **E6** Dòng mới cùng ngày, cùng số tiền với dòng đã nhập nhưng khác số dư hoặc định dạng tệp → cảnh báo có thể trùng, vẫn cho nhập.
- **E7** Số dư đầu kỳ khác số dư cuối của lần nhập trước, hoặc hai lần nhập cách nhau hơn 7 ngày → cảnh báo có thể thiếu giao dịch.
- **E8** Lần nhập đầu tiên có số dư đầu khác số dư trên phần mềm → cảnh báo, hướng dẫn kiểm tra số dư khai báo đầu kỳ của tài khoản.
- **E9** Hai người cùng nhập một sao kê một lúc → không dòng nào bị lưu hai lần (R2). ⚠ Hiện người nhập sau nhận lỗi chung, không có thông báo dễ hiểu.

*Khi lập chứng từ*

- **E10** Lập hàng loạt → dòng nào lỗi thì bỏ qua và báo lại để xử lý riêng; chứng từ lập được mà chưa gửi được (ví dụ thiếu đối tượng) thì để Nháp kèm lý do.
- **E11** Chứng từ lập từ sao kê bị trả lại → về Nháp; người đối chiếu vẫn sửa, gửi lại hoặc xóa được (R6).
- **E12** Lãi tiền gửi trả cuối tháng không ghi nội dung (thường gặp ở Agribank) → khoản tiền vào dưới 1 triệu đồng không có nội dung được gợi ý loại Lãi tiền gửi.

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

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** | |
| ├ Đối chiếu sao kê | Xem tổng quan tài khoản; tải sao kê, xem trước, xác nhận nhập; tải file mẫu |
| ├ Đối chiếu sao kê › tab Sao kê chưa khớp, Sổ chưa có trên sao kê | Khớp tay, bỏ qua, lập chứng từ |
| ├ Đối chiếu sao kê › tab Đã khớp, Bỏ qua | Xem, bỏ khớp, khôi phục |
| └ Đối chiếu sao kê › tab Bảng đối chiếu, Lần nhập & nhật ký | Xem bảng đối chiếu; xem, xóa lần nhập; xem nhật ký |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người đối chiếu (mọi tài khoản) | Ngân quỹ – Thanh toán | – | test.nganquy |
| Người đối chiếu (tài khoản của công ty) | KTTH – Phụ trách kế toán | Được giao công ty VHS | test.ktth |
| Người đối chiếu được giao quyền | Kế toán viên | Được giao công ty VHS; có quyền "Đối chiếu sao kê" | test.ketoan |
| KTTH kiểm tra chứng từ lập từ sao kê | KTTH – Phụ trách kế toán | Được giao công ty VHS; bỏ bước này khi chính KTTH lập | test.ktth |
| Kế toán trưởng nhóm | Kế toán trưởng nhóm | Được giao công ty VHS | test.kttruong |
| CFO xác nhận (khoản vay, khoản chi khác, khoản thu khác) | Giám đốc tài chính (CFO) | – | test.cfo |
| KSNB xác nhận (khoản chi khác, khoản thu trên N) | Kiểm soát nội bộ | – | test.ksnb |
| Giám đốc nhóm, Chủ tịch (khoản thu khác theo ngưỡng N) | Giám đốc khối, Chủ tịch | Giám đốc khối được giao công ty VHS | test.giamdoc, test.chutich |
| Người không được xem | Nhân viên | – | test.nhanvien |

**Kịch bản thử nhanh:**

1. **Chuẩn bị:** đăng nhập test.ketoan → Nghiệp vụ › Đối chiếu sao kê → chọn tài khoản VP-VHS-358 → tải file mẫu sao kê chuẩn. Ghi số dư đầu kỳ bằng số dư hiện tại của tài khoản trên phần mềm, thêm hai dòng ngày hôm nay có số dư chạy liên tục: một dòng ghi nợ 11.000 đồng nội dung "Phí SMS", một dòng ghi có 50.000 đồng nội dung "Hoàn tiền thử". Nếu đã chạy kịch bản Chứng từ thu chi, thêm một dòng ghi nợ 500.000 đồng có số UNC của chứng từ đó trong nội dung.
2. test.ketoan tải tệp lên → xem trước → Xác nhận nhập. Mong đợi: các dòng mới được lưu; dòng 500.000 đồng (nếu có) tự sang tab Đã khớp. Tải lại đúng tệp đó → báo "Mọi dòng đã được nhập trước đây".
3. Tab Sao kê chưa khớp → chọn dòng 11.000 đồng → lập chứng từ (loại gợi ý Phí ngân hàng / SMS) → gửi duyệt. Mong đợi: chứng từ ở Nghiệp vụ › Thu Chi & Vay nợ, trạng thái Chờ KTTH kiểm tra, không đòi tệp gốc, không có bước Ngân quỹ.
4. test.ktth rồi test.kttruong duyệt ở Nghiệp vụ › Chứng từ chờ tôi xử lý. Mong đợi: Đã ghi sổ, dòng 11.000 đồng tự sang Đã khớp.
5. test.ketoan chọn dòng 50.000 đồng → Bỏ qua không ghi lý do → bị chặn; ghi lý do → dòng sang tab Bỏ qua. Mở tab Bảng đối chiếu tại hôm nay → thấy số dư ngân hàng, số dư sổ và các khoản giải thích chênh lệch. test.nhanvien không thấy mục Đối chiếu sao kê.
