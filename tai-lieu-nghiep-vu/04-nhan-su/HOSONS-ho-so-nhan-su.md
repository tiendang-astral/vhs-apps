# Hồ sơ nhân sự `HOSONS`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 15/11, 16/11, 19/11 và 20/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/hrmaster.py`, `hrreq.py`, `work.py`, `hrdash.py`; `Timori-ke-toan-app/payroll.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Hành chính nhân sự (HCNS) khai báo nhân viên mới, sửa hồ sơ (chức danh, ngày vào làm, thử việc), cấp tài khoản đăng nhập và quản lý hợp đồng lao động trên TIMORI ONE. Khai báo của nhân viên HCNS phải qua Trưởng phòng HCNS duyệt; riêng nhân viên mới còn qua KTTH và Giám đốc khối. TIMORI ONE là nơi gốc của danh sách nhân sự: duyệt xong, phần mềm kế toán tự lấy về để tính lương, không khai nhân viên trực tiếp bên đó nữa. Khi qua ngày làm việc cuối, tài khoản của người nghỉ việc tự bị khoá.

**Yêu cầu kỹ thuật:** Bản hợp đồng lao động đã ký mỗi tệp không quá 10 MB. Danh sách khai báo HCNS hiện 500 khai báo gần nhất. Danh sách gửi phần mềm kế toán gồm cả người đã nghỉ việc trong 400 ngày gần nhất. Chưa có số liệu về khối lượng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["HCNS khai nhân viên mới hoặc sửa hồ sơ"] --> B{"Duyệt theo tuyến"}
    B -- "Từ chối" --> A
    B -- "Duyệt xong" --> C
    subgraph TK["Tài khoản & phân quyền"]
        C["Chủ tịch chỉ định cấp trên, giao vai trò"]
    end
    C --> D["HCNS khai hợp đồng lao động, đính kèm bản đã ký"]
    D --> E(["Kết thúc"])
```

Nhân viên HCNS khai hồ sơ trên TIMORI ONE. Phần mềm kiểm tra dữ liệu ngay lúc khai (lỗi báo như nhập thường) nhưng chưa ghi gì; khai báo được lưu lại chờ duyệt theo tuyến ở bảng dưới. Khi bước cuối duyệt, phần mềm thực hiện đúng nội dung đã khai: tạo hồ sơ, cấp mã nhân viên, tạo tài khoản đăng nhập (nếu có) và báo phần mềm kế toán lấy danh sách mới. Với nhân viên mới, Chủ tịch được báo để chỉ định cấp trên (người duyệt) và giao vai trò ở chức năng Tài khoản & phân quyền. Sau đó HCNS khai hợp đồng lao động và đính kèm bản đã ký. Người duyệt không sửa được nội dung khai: thấy sai thì từ chối, ghi rõ ô cần sửa để HCNS khai lại.

**Tuyến duyệt**

Tuyến duyệt phụ thuộc vào loại khai báo và người khai:

| Khai báo | Người khai | Các bước duyệt | Mã |
|---|---|---|---|
| Nhân viên mới | Nhân viên HCNS | Trưởng phòng HCNS → KTTH → Giám đốc khối | `hrh → ktth → dir` |
| Nhân viên mới | Trưởng phòng HCNS | KTTH → Giám đốc khối | `ktth → dir` |
| Sửa hồ sơ, cấp tài khoản đăng nhập, khai nghỉ việc | Nhân viên HCNS | Trưởng phòng HCNS | `hrh` |
| Sửa hồ sơ, cấp tài khoản đăng nhập, khai nghỉ việc | Trưởng phòng HCNS | Không cần duyệt; có hiệu lực ngay | – |
| Gộp hồ sơ nhân sự trùng | Trưởng phòng HCNS | Chủ tịch | `chair` |
| Mọi khai báo | Chủ tịch | Không cần duyệt; có hiệu lực ngay | – |

- Bước nào chưa có người giữ thì phần mềm bỏ qua và ghi vào lịch sử, để không tắc việc. Nếu cả tuyến không có ai, khai báo có hiệu lực ngay.
- Trưởng phòng HCNS phụ trách mọi công ty. KTTH và Giám đốc khối là người được giao công ty của nhân viên.
- Chủ tịch duyệt hoặc từ chối thay được ở mọi bước khi mở chi tiết khai báo, nhưng khai báo không hiện trong mục chờ duyệt của Chủ tịch nếu chưa tới bước Chủ tịch.
- Đổi mức đóng bảo hiểm của người đã có mức được duyệt đi theo tuyến riêng (xem tài liệu BHXH). Thông tin lương đi theo tuyến của tài liệu BANGLUONG. Khai nghỉ việc và bàn giao xem tài liệu NGHIVIEC.

## 2. Sơ đồ trạng thái

Sơ đồ dưới là vòng đời của một khai báo HCNS.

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

Nhân viên mới do Trưởng phòng HCNS khai bắt đầu thẳng ở bước Chờ KTTH. Ở mọi bước đang chờ, người duyệt có thể từ chối và người khai có thể rút lại. Khai báo bị từ chối hoặc đã rút lại không mở lại được; HCNS khai một khai báo mới.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Trưởng phòng HCNS | Nhân viên HCNS đã khai, chờ Trưởng phòng HCNS duyệt | `pending` · `step=hrh` |
| Chờ KTTH | Nhân viên mới, chờ KTTH của công ty duyệt | `pending` · `step=ktth` |
| Chờ Giám đốc khối | Nhân viên mới, chờ Giám đốc khối của công ty duyệt | `pending` · `step=dir` |
| Chờ Chủ tịch | Đề nghị gộp hồ sơ trùng, chờ Chủ tịch duyệt | `pending` · `step=chair` |
| Đã duyệt | Nội dung khai đã được thực hiện | `approved` |
| Bị từ chối | Người duyệt từ chối, có ghi lý do; không có gì thay đổi | `rejected` |
| Đã rút lại | Người khai rút lại trước khi được duyệt | `cancelled` |

Bản thân hồ sơ nhân sự có ba tình trạng, phần mềm tự xác định theo ngày: **Thử việc** (chưa qua ngày hết thử việc), **Chính thức**, và **Đã nghỉ việc** (đã qua ngày làm việc cuối).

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

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Danh sách nhân sự chỉ khai ở TIMORI ONE. Phần mềm kế toán không cho thêm nhân viên mới và không cho sửa mã, họ tên, tài khoản, chức danh, phòng ban, ngày vào làm, ngày nghỉ việc của người đã có hồ sơ gốc.
- **R2** Khai báo của nhân viên HCNS chưa có hiệu lực cho tới khi được duyệt xong.
- **R3** Người khai không được tự duyệt khai báo của mình.
- **R4** Khi duyệt, phần mềm kiểm tra lại toàn bộ nội dung đã khai rồi mới chuyển bước hoặc thực hiện. Nội dung được thực hiện dưới tên người khai.
- **R5** Từ chối phải ghi lý do.
- **R6** Chỉ Chủ tịch được xếp người vào phòng ban, chỉ định cấp trên trực tiếp và chuyển nhân viên sang công ty khác. HCNS chỉ sửa họ tên, chức danh, ngày vào làm, thử việc, bảo hiểm, nghỉ việc.
- **R7** HCNS chỉ khai cho người thuộc công ty mình được giao. HCNS thuộc phòng ban dùng chung còn phụ trách mọi người của các phòng ban dùng chung.
- **R8** Mỗi hồ sơ có một mã nhân viên duy nhất theo công ty trả lương. Chuyển sang công ty khác thì cấp mã mới của công ty đó.
- **R9** Tài khoản của người nghỉ việc bị khoá từ ngày sau ngày làm việc cuối. Nếu Chủ tịch hoặc Quản trị mở khoá sau ngày đó thì phần mềm không khoá lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R10** Nhân viên mới có tài khoản được tạo với vai trò Nhân viên, chỉ dùng Công việc & Nghỉ phép; muốn có chức năng tài chính thì Chủ tịch giao vai trò.
- **R11** Hợp đồng lao động theo đúng giới hạn ở bảng Theo loại.
- **R12** Hợp đồng đã có bản ký đính kèm chỉ Trưởng phòng HCNS hoặc Chủ tịch được xoá.
- **R13** Chấm dứt hợp đồng lao động phải ghi ngày và lý do. Khi người lao động qua ngày làm việc cuối, phần mềm tự chấm dứt các hợp đồng đang hiệu lực (xem NGHIVIEC).
- **R14** Gộp hồ sơ trùng: không gộp tài khoản Quản trị hệ thống hoặc Chủ tịch; không gộp hai hồ sơ cùng có tài khoản đăng nhập; hồ sơ giữ lại phải là hồ sơ có tài khoản nếu hồ sơ kia có.
- **R15** Mọi thao tác trên khai báo và hồ sơ đều được ghi vào lịch sử.

**Edge case**

*Khi khai và duyệt*

- **E1** Chưa có Trưởng phòng HCNS → khai báo của nhân viên HCNS có hiệu lực ngay, màn hình nhắc Chủ tịch giao người.
- **E2** Tên đăng nhập bị người khác dùng mất trong lúc khai báo đang chờ duyệt → khi bấm duyệt, phần mềm chặn và báo rõ ô sai; người duyệt từ chối để HCNS khai lại (R4).
- **E3** Khai báo nhân viên mới lập trước ngày 17/11/2026 (chưa có ô ngày vào làm, bảo hiểm) → vẫn duyệt được; duyệt xong phần mềm nhắc HCNS bổ sung ở hồ sơ.
- **E4** Nhân viên mới không qua ai duyệt (cả tuyến không có người giữ) → hồ sơ được tạo ngay nhưng phòng ban HCNS đề xuất không được ghi, Chủ tịch xếp sau.
- **E5** Hai người cùng bấm duyệt một khai báo cùng lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện phần mềm chưa khoá trạng thái khi duyệt, nên nội dung có thể bị thực hiện hai lần (ví dụ tạo hai hồ sơ cho cùng một người không có tài khoản).
- **E6** Có hơn 500 khai báo → mục chờ duyệt vẫn phải hiện đủ. ⚠ Hiện phần mềm chỉ lấy 500 khai báo mới nhất rồi mới lọc theo quyền, nên khai báo cũ đang chờ có thể không hiện.
- **E7** Hai hồ sơ cùng công ty được tạo cùng lúc → mã nhân viên phải khác nhau. Phần mềm cấp mã bằng số lớn nhất cộng 1 và cơ sở dữ liệu không cho trùng mã. ⚠ Hiện khi trùng, thao tác thứ hai bị báo lỗi hệ thống thay vì tự cấp số tiếp theo.

*Nghỉ việc, chuyển công ty, đồng bộ với kế toán*

- **E8** Người đã qua ngày làm việc cuối nhưng chưa ai đăng nhập hoặc mở danh mục → tài khoản phải bị khoá đúng ngày. ⚠ Hiện việc khoá chỉ chạy khi có người đăng nhập, mở danh mục nhân sự, hoặc phần mềm kế toán lấy danh sách; không có lịch chạy riêng.
- **E9** Chủ tịch xếp người vào phòng ban của công ty khác → hồ sơ được phân về công ty đó và cấp mã mới (R8). Cách đúng để chuyển công ty là lập điều chuyển (xem DIEUCHUYEN).
- **E10** Hồ sơ bị tắt Công việc & Nghỉ phép hoặc đổi sang Quản trị hệ thống → không còn trong danh sách gửi kế toán, bên kế toán ghi nghỉ việc ngay ngày đó. ⚠ Hiện phần mềm kế toán ghi nghỉ việc dù HCNS chưa khai nghỉ việc.
- **E11** Phần mềm kế toán chưa kết nối hoặc đang lỗi → thao tác ở TIMORI ONE vẫn thành công; bên kế toán tự lấy lại ở lần đồng bộ sau.
- **E12** Người mới được thêm sang phần mềm kế toán khi còn thử việc → ghi là hợp đồng thử việc, chưa đóng bảo hiểm, lương bằng 0 chờ HCNS khai thông tin lương. Người đã nghỉ việc trước khi có trong danh sách thì không được thêm.
- **E13** Nhân viên ở phần mềm kế toán chưa từng ghép với hồ sơ gốc → giữ nguyên, không tự ghi nghỉ việc.

*Gộp hồ sơ*

- **E14** Hai hồ sơ cùng có tên trong một bảng lương → phần mềm chặn gộp và hướng dẫn HCNS xoá dòng thừa trước (R14).
- **E15** Hồ sơ thừa chưa phát sinh dữ liệu gì → bị xoá hẳn; có dữ liệu thì bị khoá với ghi chú "đã gộp vào …", dữ liệu chuyển sang hồ sơ giữ lại.
- **E16** Bên kế toán chưa gộp được (cùng có trong một bảng lương, hoặc chứng từ thuộc kỳ đã khoá sổ) → lệnh gộp ghi "bị chặn", lần đồng bộ sau thử lại.
- **E17** Cùng họ tên nhưng khác công ty → phần mềm không tự coi là trùng, chỉ liệt kê riêng để HCNS kiểm tra ngày sinh, căn cước, số tài khoản trước khi đề nghị gộp.

*Hợp đồng và tệp*

- **E18** Đã hết thử việc nhưng hợp đồng đang hiệu lực vẫn là thử việc → dashboard HCNS báo Lỗi (R11).
- **E19** Tệp bị đổi đuôi (ví dụ tệp .exe đổi thành .pdf) → phải bị từ chối dựa trên nội dung tệp. ⚠ Hiện phần mềm chỉ kiểm tra đuôi tệp.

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

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| HCNS | Hành chính nhân sự | `hr` · `hr_head` |
| Khai báo HCNS | Một thay đổi về nhân sự do nhân viên HCNS khai, đang chờ hoặc đã qua duyệt | `hr_requests` |
| Hồ sơ nhân sự gốc | Hồ sơ ở TIMORI ONE; phần mềm kế toán chỉ lấy về, không khai riêng | `work_profiles` |
| Công ty trả lương | Công ty ký hợp đồng lao động và trả lương cho nhân viên | `home_company_id` |
| Mã nhân viên | Mã theo công ty trả lương, ví dụ VHS-0012 | `emp_code` |
| Hồ sơ không có tài khoản | Hồ sơ của người không dùng phần mềm (công nhân, lái xe…); HCNS hoặc cấp trên làm thay | `no_login` |
| Ngày làm việc cuối | Ngày cuối cùng người nghỉ việc còn làm; từ hôm sau tài khoản bị khoá | `end_date` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| Giám đốc khối | Giám đốc phụ trách công ty; trên màn hình phân quyền hiện là "Giám đốc nhóm" | `director` |
| HĐLĐ | Hợp đồng lao động | `hr_contracts` |
| Phòng ban dùng chung | Phòng ban cấp tập đoàn, không thuộc riêng công ty nào | `company_id = 0` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Phần mềm kế toán | Lấy danh sách nhân sự gốc để thêm, cập nhật và ghi nghỉ việc; nhận lệnh gộp hồ sơ trùng và báo lại kết quả. Cung cấp danh sách nhân viên cũ để gộp một lần khi chuyển sang dùng hồ sơ gốc |
| Tài khoản & phân quyền | Chủ tịch giao vai trò, công ty cho tài khoản nhân viên mới; mở khoá tài khoản |
| Bảng lương | Lấy danh sách nhân viên theo công ty trả lương, ngày vào làm, thử việc, ngày nghỉ việc để lập bảng lương |
| Thang lương & mức đóng BHXH | Cung cấp chức danh, bậc, mức đóng bảo hiểm khi khai nhân viên mới; đổi mức đóng đi theo tuyến riêng |
| Nghỉ việc & bàn giao | Khai ngày làm việc cuối, bàn giao việc, chấm dứt hợp đồng lao động khi qua ngày làm việc cuối |
| Điều chuyển công ty | Chuyển nhân viên sang công ty khác theo ngày hiệu lực, cấp mã mới |
| Nghỉ phép | Dùng ngày vào làm, ngày hết thử việc để tính phép năm |
| Kho thiết bị | Lập sẵn phiếu cấp phát bộ công cụ dụng cụ cho nhân viên mới; báo thiết bị cần thu hồi khi nghỉ việc |
| Dashboard Hành chính nhân sự | Hiện hồ sơ từng người, hợp đồng lao động và các cảnh báo hợp đồng |
