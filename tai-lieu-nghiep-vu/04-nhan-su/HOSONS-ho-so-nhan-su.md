# Hồ sơ nhân sự `HOSONS`

> **Căn cứ:** Quy định Chủ tịch ngày 15/11, 16/11, 19/11 và 20/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/hrmaster.py`, `hrreq.py`, `work.py`, `hrdash.py`; `Timori-ke-toan-app/payroll.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Hành chính nhân sự (HCNS) khai báo nhân viên mới, sửa hồ sơ (chức danh, ngày vào làm, thử việc), cấp tài khoản đăng nhập và quản lý hợp đồng lao động trên TIMORI ONE. Khai báo của nhân viên HCNS phải qua Trưởng phòng HCNS duyệt; riêng nhân viên mới còn qua KTTH và Giám đốc khối. TIMORI ONE là nơi gốc của danh sách nhân sự: duyệt xong, phần mềm kế toán tự lấy về để tính lương, không khai nhân viên trực tiếp bên đó nữa. Khi qua ngày làm việc cuối, tài khoản của người nghỉ việc tự bị khoá.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["HCNS khai nhân viên mới hoặc sửa hồ sơ"] --> B{"Duyệt theo tuyến"}
    B -- "Từ chối" --> A
    B -- "Duyệt" --> C
    subgraph TK["Tài khoản & phân quyền"]
        C["Chủ tịch chỉ định cấp trên, giao vai trò"]
    end
    C --> D["HCNS khai hợp đồng lao động, đính kèm bản đã ký"]
    D --> E(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Nhân viên HCNS khai nhân viên mới | Trưởng phòng HCNS → KTTH → Giám đốc khối | `hrh → ktth → dir` |
| Trưởng phòng HCNS khai nhân viên mới | KTTH → Giám đốc khối | `ktth → dir` |
| Nhân viên HCNS sửa hồ sơ, cấp tài khoản đăng nhập, khai nghỉ việc | Trưởng phòng HCNS | `hrh` |
| Trưởng phòng HCNS sửa hồ sơ, cấp tài khoản đăng nhập, khai nghỉ việc | Không cần duyệt; có hiệu lực ngay | – |
| Trưởng phòng HCNS đề nghị gộp hồ sơ nhân sự trùng | Chủ tịch | `chair` |
| Chủ tịch khai bất kỳ | Không cần duyệt; có hiệu lực ngay | – |

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ Trưởng phòng HCNS" as hrh
    state "Chờ KTTH" as ktth
    state "Chờ Giám đốc khối" as dir
    state "Chờ Chủ tịch" as chair
    state "Đã duyệt" as approved
    state "Bị từ chối" as rejected
    state "Đã rút lại" as cancelled
    [*] --> hrh: Nhân viên HCNS khai
    [*] --> chair: Trưởng phòng HCNS đề nghị gộp hồ sơ
    hrh --> ktth: Duyệt (nhân viên mới)
    ktth --> dir: Duyệt
    dir --> approved: Duyệt, tạo hồ sơ
    hrh --> approved: Duyệt (khai báo khác)
    chair --> approved: Duyệt, gộp hồ sơ
    hrh --> rejected: Từ chối
    hrh --> cancelled: Người khai rút lại
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

**Ghi chú**

- Sơ đồ là vòng đời một khai báo HCNS.
- Nhân viên mới do Trưởng phòng HCNS khai bắt đầu thẳng ở Chờ KTTH.
- Ở mọi bước đang chờ, người duyệt từ chối được và người khai rút lại được.
- Bị từ chối, Đã rút lại không mở lại được; HCNS khai một khai báo mới.
- Bản thân hồ sơ nhân sự không qua duyệt; tình trạng tự xác định theo ngày: Thử việc (chưa qua ngày hết thử việc), Chính thức, Đã nghỉ việc (đã qua ngày làm việc cuối).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ Trưởng phòng HCNS | Nhân viên HCNS đã khai, chờ Trưởng phòng HCNS duyệt | `pending` · `step=hrh` | `run()` (khai báo) |
| Chờ KTTH | Nhân viên mới, chờ KTTH của công ty duyệt | `pending` · `step=ktth` | `approve` · `run()` (Trưởng phòng HCNS khai) |
| Chờ Giám đốc khối | Nhân viên mới, chờ Giám đốc khối của công ty duyệt | `pending` · `step=dir` | `approve` |
| Chờ Chủ tịch | Đề nghị gộp hồ sơ trùng, chờ Chủ tịch duyệt | `pending` · `step=chair` | `run()` (đề nghị gộp) |
| Đã duyệt | Nội dung khai đã được thực hiện | `approved` | `approve` |
| Bị từ chối | Người duyệt từ chối, có ghi lý do; không có gì thay đổi | `rejected` | `reject` |
| Đã rút lại | Người khai rút lại trước khi được duyệt | `cancelled` | `cancel` |

## 3. Input & Output

**Input** – thông tin HCNS nhập khi khai nhân viên mới hoặc sửa hồ sơ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Họ tên | Có | Tối đa 200 ký tự | `full_name` |
| Không cấp tài khoản đăng nhập | Không | Dùng cho công nhân, lái xe, bảo vệ… Hồ sơ vẫn có trong danh mục, sơ đồ tổ chức và bảng lương | `no_login` |
| Tên đăng nhập | Khi có tài khoản | Viết liền không dấu, chữ thường, số, dấu chấm, gạch; không trùng tài khoản khác | `username` |
| Mật khẩu ban đầu | Khi có tài khoản | Tối thiểu 6 ký tự; chỉ lưu dạng đã mã hoá; lần đăng nhập đầu phải đổi | `password` |
| Công ty | Có | Công ty ký hợp đồng lao động và trả lương. HCNS chỉ chọn công ty mình được giao | `company_id` |
| Phòng ban | Không | HCNS chỉ đề xuất; phòng ban có hiệu lực khi khai báo đã duyệt xong. Phòng ban của một công ty thì công ty lấy theo phòng ban | `dept_id` |
| Cấp trên trực tiếp | Không | Chỉ Chủ tịch chỉ định; không được trỏ vòng (người này là cấp trên của người được chọn) | `manager_id` |
| Email | Không | Đúng định dạng email | `email` |
| Chức danh | Không | Tối đa 120 ký tự; để trống thì lấy theo chức danh trong thang lương bảo hiểm | `title` |
| Ngày vào làm | Có | Ngày hợp lệ | `join_date` |
| Ngày hết thử việc | Không | Sau ngày vào làm, thử việc tối đa 180 ngày (Bộ luật Lao động Điều 25) | `probation_end` |
| Bảo hiểm (chức danh, bậc, mức đóng, ngày bắt đầu đóng) | Có | Xem tài liệu BHXH | `scale_title` · `scale_step` · `ins_salary` · `ins_start` · `no_ins` |
| Bộ công cụ dụng cụ cấp kèm | Không | Duyệt xong phần mềm lập sẵn phiếu cấp phát (xem THIETBI) | `equip_kit_id` |

Thông tin HCNS nhập cho một hợp đồng lao động:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Nhân viên | Có | Hồ sơ đã có mã nhân viên; HCNS chỉ khai cho người thuộc công ty mình được giao | `user_id` |
| Loại hợp đồng | Có | Xem bảng Theo loại | `kind` |
| Số hợp đồng | Không | Tối đa 60 ký tự | `no` |
| Ngày ký | Không | Ngày hợp lệ | `sign_date` |
| Ngày bắt đầu | Có | Ngày hợp lệ | `start_date` |
| Ngày hết hạn | Theo loại | Sau ngày bắt đầu | `end_date` |
| Lương theo hợp đồng | Không | Số | `salary` |
| Chức danh | Không | Để trống thì lấy chức danh trên hồ sơ | `title` |
| Bản đã ký | Không | PDF, ảnh, Word hoặc ZIP; mỗi tệp tối đa 10 MB | `doc_files` (`labor_contract`) |
| Ngày chấm dứt, lý do chấm dứt | Khi chấm dứt | Không trước ngày bắt đầu; lý do tối đa 300 ký tự | `ended_at` · `end_reason` |

**Theo loại** – điểm khác nhau giữa các loại hợp đồng lao động:

| | Thử việc | Xác định thời hạn | Không xác định thời hạn | Phụ lục | Khoán việc, cộng tác viên, khác |
|---|---|---|---|---|---|
| Mã loại | `THU_VIEC` | `XDTH` | `KXDTH` | `PHU_LUC` | `KHAC` |
| Ngày hết hạn | Bắt buộc | Bắt buộc | Không được nhập | Không bắt buộc | Không bắt buộc |
| Giới hạn | Tối đa 180 ngày | Tối đa 36 tháng | – | – | – |
| Cảnh báo trên dashboard HCNS | Lỗi nếu đã hết thử việc mà hợp đồng đang hiệu lực vẫn là thử việc | Cảnh báo nếu đã ký quá 2 lần (lần sau phải là không xác định thời hạn) | – | Không tính là hợp đồng đang hiệu lực | – |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Mã nhân viên | Khi tạo hồ sơ; cấp lại khi chuyển sang công ty khác (mã cũ ghi vào lịch sử) | Dạng [mã công ty]-[số thứ tự 4 chữ số], ví dụ VHS-0012 | `emp_code` |
| Tài khoản đăng nhập | Khi duyệt xong nhân viên mới có tài khoản, hoặc khai báo cấp tài khoản | Vai trò Nhân viên, chỉ dùng Công việc & Nghỉ phép; chờ Chủ tịch giao vai trò | `users` · `role_pending` |
| Thông báo chờ duyệt | Khi khai và mỗi khi chuyển bước | Người giữ bước tiếp theo | `_notify()` |
| Thông báo kết quả | Khi duyệt từng bước, duyệt xong hoặc từ chối | Người khai | `_notify()` |
| Thông báo chỉ định cấp trên | Khi nhân viên mới do HCNS khai được duyệt xong | Chủ tịch | `_notify()` |
| Danh sách nhân sự gốc | Phần mềm báo ngay sau mỗi thay đổi; phần mềm kế toán còn tự lấy khi khởi động và theo chu kỳ | Phần mềm kế toán thêm người mới, cập nhật họ tên, phòng ban, chức danh, thử việc, mức đóng BH, ghi ngày nghỉ việc | `export()` · `/api/fin/hr-notify` |
| Lệnh gộp hồ sơ trùng | Khi gộp xong | Phần mềm kế toán chuyển dòng lương, công nợ sang mã giữ lại và báo kết quả | `person_merges` · `merge_list()` |
| Khoá tài khoản | Từ ngày sau ngày làm việc cuối | Tài khoản bị khoá, phiên đăng nhập đang mở hết hiệu lực | `sweep()` |
| Cảnh báo hợp đồng lao động | Khi mở dashboard HCNS | Chưa có hợp đồng, hết hạn trong 45 ngày tới, chưa có bản ký… | `contracts()` |
| Lịch sử | Mỗi thao tác | Ai làm, lúc nào, nội dung | `hr_request_events` · `log()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Danh sách nhân sự chỉ khai ở TIMORI ONE. Phần mềm kế toán không cho thêm nhân viên mới, không cho sửa mã, họ tên, tài khoản, chức danh, phòng ban, ngày vào làm, ngày nghỉ việc của người đã có hồ sơ gốc. Danh sách gửi phần mềm kế toán gồm cả người nghỉ việc trong 400 ngày gần nhất.
- **R2** Khai báo của nhân viên HCNS được kiểm tra ngay lúc khai nhưng chưa có hiệu lực cho tới khi duyệt xong.
- **R3** Người khai không được tự duyệt khai báo của mình.
- **R4** Người giữ từng bước:
  - Trưởng phòng HCNS phụ trách mọi công ty. KTTH (kế toán phụ trách công ty) và Giám đốc khối (màn hình phân quyền ghi "Giám đốc nhóm") là người được giao công ty của nhân viên.
  - Bước chưa có người giữ thì bỏ qua và ghi vào lịch sử. Cả tuyến không có ai thì khai báo có hiệu lực ngay; chưa có Trưởng phòng HCNS thì màn hình nhắc Chủ tịch giao người.
  - Chủ tịch duyệt hoặc từ chối thay ở mọi bước khi mở chi tiết, nhưng khai báo chỉ hiện ở mục chờ duyệt của Chủ tịch khi tới bước Chủ tịch.
- **R5** Đổi mức đóng bảo hiểm của người đã có mức được duyệt đi theo tuyến riêng (xem BHXH). Thông tin lương theo BANGLUONG. Khai nghỉ việc và bàn giao theo NGHIVIEC.
- **R6** Khi duyệt, nội dung được kiểm tra lại; còn sai thì không duyệt được. Duyệt xong, nội dung được thực hiện dưới tên người khai.
- **R7** Người duyệt không sửa nội dung khai. Thấy sai thì từ chối, ghi rõ lý do và ô cần sửa để HCNS khai lại.
- **R8** Chỉ Chủ tịch được xếp người vào phòng ban, chỉ định cấp trên trực tiếp và chuyển nhân viên sang công ty khác (TOCHUC mục 5). HCNS chỉ sửa họ tên, chức danh, ngày vào làm, thử việc, bảo hiểm, nghỉ việc.
- **R9** HCNS chỉ khai cho người thuộc công ty mình được giao. HCNS thuộc phòng ban dùng chung (TOCHUC-R5) còn phụ trách mọi người của các phòng ban dùng chung.
- **R10** Mỗi hồ sơ có một mã nhân viên duy nhất theo công ty trả lương (công ty ký hợp đồng lao động). Chuyển sang công ty khác thì cấp mã mới của công ty đó.
- **R11** Tài khoản của người nghỉ việc bị khoá từ ngày sau ngày làm việc cuối. Chủ tịch hoặc Quản trị mở khoá sau ngày đó thì không bị khoá lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R12** Qua ngày làm việc cuối, phần mềm tự chấm dứt các hợp đồng lao động đang hiệu lực của người đó (xem NGHIVIEC).
- **R13** Gộp hồ sơ trùng:
  - Không gộp tài khoản Quản trị hệ thống hoặc Chủ tịch.
  - Không gộp hai hồ sơ cùng có tài khoản đăng nhập. Hồ sơ kia có tài khoản thì hồ sơ giữ lại phải là hồ sơ có tài khoản.
  - Hai hồ sơ cùng có tên trong một bảng lương thì không gộp được; HCNS xoá dòng thừa trước.

**Edge case**

*Khi khai và duyệt*

- **E1** Tên đăng nhập bị người khác dùng mất trong lúc khai báo đang chờ → bấm duyệt bị chặn, báo rõ ô sai; người duyệt từ chối để HCNS khai lại (R6).
- **E2** Khai báo nhân viên mới lập trước ngày 17/11/2026 (chưa có ô ngày vào làm, bảo hiểm) → vẫn duyệt được; duyệt xong phần mềm nhắc HCNS bổ sung ở hồ sơ.
- **E3** Nhân viên mới không qua ai duyệt (cả tuyến không có người giữ) → hồ sơ được tạo ngay nhưng phòng ban HCNS đề xuất không được ghi, Chủ tịch xếp sau.
- **E4** Hai người cùng bấm duyệt một khai báo cùng lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện nội dung có thể bị thực hiện hai lần (ví dụ tạo hai hồ sơ cho cùng một người không có tài khoản).
- **E5** Có hơn 500 khai báo → mục chờ duyệt vẫn phải hiện đủ. ⚠ Hiện chỉ lấy 500 khai báo mới nhất rồi mới lọc theo quyền, nên khai báo cũ đang chờ có thể không hiện.
- **E6** Hai hồ sơ cùng công ty được tạo cùng lúc → phải nhận hai mã nhân viên khác nhau. ⚠ Hiện thao tác thứ hai bị báo lỗi thay vì tự nhận số tiếp theo.

*Nghỉ việc, chuyển công ty, đồng bộ với kế toán*

- **E7** Người đã qua ngày làm việc cuối nhưng chưa ai đăng nhập hoặc mở danh mục → tài khoản phải bị khoá đúng ngày. ⚠ Hiện chỉ khoá khi có người đăng nhập, mở danh mục nhân sự, hoặc phần mềm kế toán lấy danh sách; không có lịch chạy riêng.
- **E8** Chủ tịch xếp người vào phòng ban của công ty khác → hồ sơ được phân về công ty đó và cấp mã mới (R10). Cách đúng để chuyển công ty là lập điều chuyển (xem DIEUCHUYEN).
- **E9** Hồ sơ bị tắt Công việc & Nghỉ phép hoặc đổi sang Quản trị hệ thống → không còn trong danh sách gửi kế toán. ⚠ Hiện phần mềm kế toán ghi nghỉ việc ngay ngày đó dù HCNS chưa khai nghỉ việc.
- **E10** Phần mềm kế toán chưa kết nối hoặc đang lỗi → thao tác ở TIMORI ONE vẫn thành công; bên kế toán tự lấy lại ở lần đồng bộ sau.
- **E11** Người mới được thêm sang phần mềm kế toán khi còn thử việc → ghi là hợp đồng thử việc, chưa đóng bảo hiểm, lương bằng 0 chờ HCNS khai thông tin lương. Người đã nghỉ việc trước khi có trong danh sách thì không được thêm.
- **E12** Nhân viên ở phần mềm kế toán chưa từng ghép với hồ sơ gốc → giữ nguyên, không tự ghi nghỉ việc.

*Gộp hồ sơ*

- **E13** Hồ sơ thừa chưa phát sinh dữ liệu gì → bị xoá hẳn. Có dữ liệu thì bị khoá với ghi chú "đã gộp vào …", dữ liệu chuyển sang hồ sơ giữ lại.
- **E14** Bên kế toán chưa gộp được (cùng có trong một bảng lương, hoặc chứng từ thuộc kỳ đã khoá sổ) → lệnh gộp ghi "bị chặn", lần đồng bộ sau thử lại.
- **E15** Cùng họ tên nhưng khác công ty → không tự coi là trùng, chỉ liệt kê riêng để HCNS kiểm tra ngày sinh, căn cước, số tài khoản trước khi đề nghị gộp.

*Tệp*

- **E16** Tệp bị đổi đuôi (ví dụ tệp .exe đổi thành .pdf) → phải bị từ chối. ⚠ Hiện chỉ kiểm tra đuôi tệp.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Nhân viên HCNS | Khai nhân viên mới, sửa hồ sơ, cấp tài khoản, khai nghỉ việc (chờ duyệt) cho người thuộc công ty mình được giao. Khai, sửa, chấm dứt hợp đồng lao động và đính kèm bản ký. Xem khai báo của công ty mình; rút lại khai báo của mình khi đang chờ | `hr` |
| Trưởng phòng HCNS | Làm được mọi việc như nhân viên HCNS cho mọi công ty, có hiệu lực ngay (trừ nhân viên mới). Duyệt hoặc từ chối ở bước Trưởng phòng HCNS. Đề nghị gộp hồ sơ trùng. Gộp một lần danh sách nhân viên từ phần mềm kế toán. Xoá hợp đồng đã có bản ký | `hr_head` |
| KTTH | Duyệt hoặc từ chối ở bước KTTH của nhân viên mới thuộc công ty mình; xem các khai báo đó | `chief_accountant` |
| Giám đốc khối | Duyệt hoặc từ chối ở bước Giám đốc khối của nhân viên mới thuộc công ty mình; xem bản hợp đồng lao động đã ký của công ty trong khối | `director` |
| Chủ tịch | Mọi thao tác, có hiệu lực ngay. Xếp phòng ban, chỉ định cấp trên, chuyển công ty, gộp hồ sơ trùng, duyệt thay ở mọi bước, rà soát quyền công ty sau gộp | `chairman` |
| Nhân viên | Xem bản hợp đồng lao động đã ký của chính mình | – |
| Quản trị hệ thống | Không khai được hồ sơ nhân sự | `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| ├ Phòng ban & cấp trên | Thêm nhân viên mới, sửa hồ sơ, cấp tài khoản, đề nghị gộp hồ sơ trùng; xếp phòng ban, cấp trên (Chủ tịch) |
| ├ Khai báo HCNS chờ duyệt | Duyệt, từ chối; xem, rút lại khai báo của mình |
| └ Bàn làm việc HCNS › tab Hồ sơ nhân sự, Hợp đồng lao động | Khai, sửa, chấm dứt hợp đồng lao động, đính kèm bản đã ký. Chủ tịch, Giám đốc khối, CFO thấy trang này với tên "Điều hành nhân sự" |
| **Công việc & Nghỉ phép** | |
| └ Hồ sơ & hợp đồng của tôi | Xem hồ sơ và hợp đồng đã ký của mình |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người khai hồ sơ | Nhân viên HCNS | Được giao công ty của nhân viên (VHS) | test.hcns |
| Duyệt bước Trưởng phòng HCNS; khai có hiệu lực ngay | Trưởng phòng HCNS | Không cần giao công ty: phụ trách mọi công ty | test.truonghcns |
| Duyệt bước KTTH (nhân viên mới) | KTTH | Được giao công ty của nhân viên mới | test.ktth |
| Duyệt bước Giám đốc khối (nhân viên mới) | Giám đốc khối | Được giao công ty của nhân viên mới | test.giamdoc |
| Chỉ định cấp trên, giao vai trò; duyệt gộp hồ sơ trùng | Chủ tịch | – | test.chutich |
| Nhân viên xem hợp đồng của mình | Nhân viên | Đã có hợp đồng lao động được khai | test.nhanvien2 |

**Kịch bản thử nhanh:**

1. Đăng nhập test.hcns → Nhân sự › Phòng ban & cấp trên → Thêm nhân viên, công ty VHS, cấp tài khoản ngay → khai báo chờ Trưởng phòng HCNS duyệt.
2. Đăng nhập test.truonghcns → Đề nghị › Việc chờ tôi duyệt → Duyệt. Lần lượt đăng nhập test.ktth rồi test.giamdoc và duyệt. Kết quả: hồ sơ có mã nhân viên VHS-…, tài khoản đăng nhập được tạo.
3. Đăng nhập test.chutich → Nhân sự › Phòng ban & cấp trên → xếp nhân viên mới vào phòng Kinh doanh (TEST), cấp trên test.truongbp.
4. Đăng nhập test.hcns → Nhân sự › Bàn làm việc HCNS › tab Hồ sơ nhân sự → mở test.nhanvien2 → Thêm hợp đồng, đính kèm một tệp PDF dưới 10 MB.
5. Đăng nhập test.nhanvien2 → Công việc & Nghỉ phép › Hồ sơ & hợp đồng của tôi → thấy hợp đồng vừa khai và mở được bản đã ký.
6. Thử từ chối: test.hcns sửa chức danh của test.nhanvien ở Phòng ban & cấp trên → test.truonghcns từ chối, ghi lý do → hồ sơ không đổi, test.hcns thấy khai báo "Bị từ chối" ở Đề nghị của tôi đang ở đâu.
