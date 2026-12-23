# Tài khoản & phân quyền `TAIKHOAN`

> **Căn cứ:** Mô hình Tài chính – Kế toán TIMORI GROUP (v06); quy định Chủ tịch ngày 16/11/2026 và 20/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/users.py`, `app/permissions.py`; `Timori-ke-toan-app/sso.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Mỗi người dùng có một tài khoản dùng chung cho TIMORI ONE và phần mềm kế toán. Chủ tịch tạo, sửa, khóa, xóa tài khoản; giao vai trò, công ty phụ trách, quyền nghiệp vụ và quyền ở phần mềm kế toán. Giám đốc khối phân vai trò cho người thuộc công ty mình phụ trách; Quản trị hệ thống chỉ làm việc kỹ thuật (tạo tài khoản Chủ tịch, đặt lại mật khẩu, khóa khi có sự cố). Nhân viên mới do Hành chính nhân sự khai sẽ có tài khoản vai trò Nhân viên, chờ Chủ tịch gán vai trò. Vai trò và công ty phụ trách quyết định người đó thấy gì và giữ bước duyệt nào ở mọi nghiệp vụ.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph NS["TIMORI ONE · nghiệp vụ Hồ sơ nhân sự"]
        A["HCNS khai nhân viên mới ở trang Nhân sự › Phòng ban & cấp trên"] --> A2["Duyệt theo tuyến ở trang Nhân sự › Khai báo HCNS chờ duyệt"]
    end
    A2 --> B["Phần mềm tự tạo tài khoản vai trò Nhân viên, chờ gán vai trò"]
    B --> C{"Chủ tịch hoặc Giám đốc khối, ở trang Hệ thống › Tài khoản người dùng"}
    C -- "Gán vai trò, công ty, quyền" --> D
    C -- "Giữ là Nhân viên" --> D
    Z["Chủ tịch tạo tài khoản ở trang Hệ thống › Tài khoản người dùng"] --> D["Người dùng đăng nhập TIMORI ONE, đổi mật khẩu nếu được yêu cầu"]
    D --> E["Người dùng đăng nhập phần mềm Kế toán bằng cùng tài khoản"]
    E --> F["Chủ tịch khóa tài khoản, hoặc phần mềm tự khóa sau ngày làm việc cuối"]
    F --> G(["Kết thúc"])
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ gán vai trò" as role_pending
    state "Phải đổi mật khẩu" as must_change_pw
    state "Đang hoạt động" as active
    state "Đã khóa" as locked
    [*] --> role_pending: Khai báo nhân viên mới được duyệt
    [*] --> active: Chủ tịch tạo
    [*] --> must_change_pw: Quản trị hệ thống tạo
    role_pending --> active: Chủ tịch, Giám đốc khối gán vai trò
    active --> must_change_pw: Quản trị hệ thống đặt lại mật khẩu
    must_change_pw --> active: Người dùng đổi mật khẩu
    active --> locked: Khóa, hoặc qua ngày làm việc cuối
    locked --> active: Chủ tịch mở khóa
    locked --> [*]: Chủ tịch xóa
```

**Ghi chú**

- Chờ gán vai trò và Phải đổi mật khẩu là dấu trên tài khoản đang hoạt động; người dùng vẫn đăng nhập được. Chờ gán vai trò chỉ dùng được Công việc & Nghỉ phép; Phải đổi mật khẩu chỉ mở được màn hình đổi mật khẩu (xem DANGNHAP-R3).
- Nhân viên mới HCNS cấp tài khoản đăng nhập mang cả hai dấu.
- Chủ tịch bấm "Giữ là Nhân viên" → bỏ dấu Chờ gán vai trò.
- Xóa tài khoản đã có chứng từ → chỉ khóa (R4).
- Tài khoản trùng hồ sơ nhân sự bị gộp vào tài khoản khác → Đã gộp, khóa vĩnh viễn.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ gán vai trò | Nhân viên mới do HCNS khai, đang ở vai trò Nhân viên, chờ Chủ tịch gán vai trò, công ty | `role_pending` | `mark_role_pending()` (khi HCNS khai nhân viên mới hoặc cấp tài khoản cho hồ sơ nhân sự) |
| Phải đổi mật khẩu | Mật khẩu do Quản trị hệ thống đặt, hoặc HCNS cấp cho nhân viên mới; phải đổi ở lần đăng nhập kế tiếp | `must_change_pw` | `create_user` · `update_user` (Quản trị hệ thống đặt mật khẩu) · `grant_login()` |
| Đang hoạt động | Đăng nhập và dùng được theo vai trò | `active=1` | `create_user` · `update_user` (gán vai trò, mở khóa) · `keep_role` · `change_password` |
| Đã khóa | Không đăng nhập được ở cả hai phần mềm; mọi phiên đang mở bị đăng xuất | `active=0` | `update_user` (khóa) · `delete_user` (đã có chứng từ) · tự khóa sau ngày làm việc cuối (`sweep()`) |
| Đã gộp | Tài khoản trùng đã gộp vào tài khoản khác; không đăng nhập, không mở lại | `merged_into` | `merge_people()` |

## 3. Input & Output

**Input** – thông tin nhập khi tạo, sửa tài khoản:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tên đăng nhập | Có | Viết liền không dấu: chữ thường, số, dấu chấm, gạch; 2–59 ký tự; không trùng. Nếu sai hoặc trùng, phần mềm gợi ý tên khác | `username` |
| Họ tên | Có | – | `full_name` |
| Vai trò | Có | Một trong các vai trò ở bảng Theo loại | `role` |
| Mật khẩu | Khi tạo | Tối thiểu 6 ký tự | `password` |
| Công ty phụ trách | Với vai trò không phải toàn tập đoàn | Ít nhất một công ty. Giám đốc khối chỉ được giao công ty của một nhóm. Mỗi công ty chỉ một KTTH và một Kế toán trưởng nhóm đang hoạt động; trùng thì phần mềm cho biết người đang phụ trách | `company_ids` |
| Quyền nghiệp vụ | Không | Chỉ với Kế toán viên: lập Thu Chi, Thanh toán đối tác, Quỹ TM, Thanh toán lương; kiểm tra bảng lương thay KTTH; lập hồ sơ vay; nhập và đối chiếu sao kê | `permissions` |
| Quyền ở phần mềm kế toán | Không | Mặc định theo vai trò; chọn riêng: không dùng, chỉ xem, ghi sổ, Kế toán trưởng, HCNS | `acc_access` |
| Email, số Zalo | Không | Đúng định dạng; dùng để nhận thông báo | `email` · `zalo_phone` |
| Nhận thông báo email, Zalo | Không | Mặc định bật | `notify_email` · `notify_zalo` |
| Dùng Công việc & Nghỉ phép | Không | Vai trò Nhân viên luôn dùng; tài khoản chức danh tạm, dùng chung thì bỏ chọn | `work_off` |
| Đang hoạt động | Không | Mặc định có | `active` |

**Theo loại** – phạm vi của từng nhóm vai trò:

| | Toàn tập đoàn | Theo công ty được giao | Chỉ một phân hệ |
|---|---|---|---|
| Vai trò | Chủ tịch, CFO, KSNB, Ngân quỹ, Quản trị hệ thống, Trưởng phòng HCNS, Kế toán ngân sách | Kế toán viên, KTTH, Kế toán trưởng nhóm, Giám đốc khối, nhân viên HCNS | Quản lý hợp đồng, Người phụ trách hợp đồng, Pháp chế (chỉ hợp đồng); Nhân viên (chỉ Công việc & Nghỉ phép) |
| Mã vai trò | `chairman` · `cfo` · `auditor` · `treasury` · `admin` · `hr_head` · `budget` | `staff` · `chief_accountant` · `group_chief` · `director` · `hr` | `contract_mgr` · `executor` · `legal` · `employee` |
| Giao công ty | Không cần | Bắt buộc | Bắt buộc với vai trò hợp đồng |
| Quyền mặc định ở phần mềm kế toán | Chủ tịch, CFO, KSNB, Kế toán ngân sách: chỉ xem. Trưởng phòng HCNS: HCNS. Ngân quỹ, Quản trị hệ thống: không dùng | KTTH, Kế toán trưởng nhóm: Kế toán trưởng. Nhân viên HCNS: HCNS. Kế toán viên, Giám đốc khối: không dùng | Không dùng |

Quản trị hệ thống không xem số liệu tài chính. Nhân viên chỉ gọi được các chức năng của Công việc & Nghỉ phép, kho thiết bị, đề nghị tạm ứng / thanh toán và hỗ trợ; mọi chức năng khác, kể cả chức năng thêm sau này, đều bị chặn.

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Xem trước dòng duyệt | Khi Chủ tịch, Giám đốc khối chọn vai trò, công ty | Các bước duyệt người này sẽ giữ, phạm vi công ty, cảnh báo trùng người phụ trách | `route_preview()` |
| Nhật ký tài khoản | Mỗi lần tạo, sửa, khóa, xóa, đặt lại hoặc tự đổi mật khẩu, đăng xuất mọi thiết bị | Chủ tịch và Quản trị hệ thống xem; hiện 300 dòng gần nhất | `user_log` |
| Thông báo thay đổi | Khi Quản trị hệ thống hoặc Giám đốc khối thay đổi tài khoản; khi ai đó đặt lại mật khẩu của người khác | Mọi Chủ tịch; người bị thay đổi (khi Quản trị hệ thống làm hoặc khi đặt lại mật khẩu) | `_alert()` |
| Thông báo nhân viên mới chờ gán vai trò | Khi HCNS khai nhân viên mới | Mọi Chủ tịch | `mark_role_pending()` |
| Lịch sử phân công KTTH, Kế toán trưởng | Mỗi lần tạo, sửa, xóa tài khoản | Dùng để xác định người chịu trách nhiệm khóa sổ, báo cáo tài chính theo giai đoạn | `resphist` |
| Tài khoản ở phần mềm kế toán | Lần đầu đăng nhập phần mềm kế toán; cập nhật 5 phút một lần và ngay khi TIMORI ONE báo có thay đổi | Phần mềm kế toán tạo, cập nhật tài khoản với vai trò và công ty theo TIMORI ONE, không lưu mật khẩu | `apply()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Tài khoản, mật khẩu, vai trò và công ty phụ trách chỉ quản lý ở TIMORI ONE. Phần mềm kế toán dùng chung tài khoản (cách đăng nhập: xem DANGNHAP-R8).
  - Tài khoản không còn ở TIMORI ONE thì bị khóa ở phần mềm kế toán.
  - Quản trị phần mềm kế toán khóa riêng một người chỉ ở phần mềm kế toán được; TIMORI ONE không mở lại.
- **R2** Hệ thống luôn còn ít nhất một tài khoản Chủ tịch đang hoạt động. Khóa, đổi vai trò hoặc xóa Chủ tịch duy nhất bị chặn; phải tạo Chủ tịch khác trước.
- **R3** Bắt đổi mật khẩu, quên mật khẩu, thời hạn phiên, bị đăng xuất khi khóa hoặc đặt lại mật khẩu: xem DANGNHAP-R3, R4, R5, R7.
- **R4** Tài khoản đã có chứng từ không bị xóa hẳn mà chỉ bị khóa, để giữ lịch sử. ⚠ Hiện chỉ xét chứng từ thu chi, lương, quỹ, hồ sơ vay và lượt duyệt chứng từ; tài khoản chỉ mới lập đề nghị tạm ứng, hợp đồng, nhiệm vụ… vẫn bị xóa hẳn.
- **R5** Tài khoản tự khóa từ ngày sau ngày làm việc cuối do HCNS khai trên hồ sơ nhân sự.
  - Cùng lúc, việc của người đó được chuyển và cấp dưới được xếp lại (xem NGHIVIEC).
  - ⚠ Hiện có thể khóa trễ: chỉ khóa khi có người đăng nhập TIMORI ONE hoặc mở một số màn hình nhân sự. Trong lúc chờ, người đó vẫn đăng nhập được phần mềm kế toán và phiên đang mở vẫn dùng được.
  - Chủ tịch mở lại sau đó thì không bị tự khóa lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R6** Thiết bị đăng nhập, họ tên, email được dùng để dò dùng chung tài khoản và một người nhiều tài khoản (xem HIEUQUA).

**Edge case**

- **E1** Giám đốc khối cũ đang được giao công ty của hai nhóm → danh sách tài khoản hiện cảnh báo.
- **E2** Quản trị hệ thống đổi vai trò một tài khoản sang Chủ tịch, hoặc sửa tài khoản Chủ tịch → phải bị chặn như mọi thay đổi vai trò khác của Quản trị hệ thống. ⚠ Hiện vẫn làm được; Chủ tịch chỉ nhận thông báo.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Chủ tịch | Tạo, sửa, khóa, mở khóa, xóa mọi tài khoản; giao mọi vai trò; xác nhận giữ vai trò Nhân viên; xem nhật ký tài khoản. Không tự đổi vai trò, tự khóa mình; không xóa tài khoản đang dùng | `chairman` |
| Giám đốc khối | Sửa vai trò, công ty, quyền của người thuộc công ty mình phụ trách; chỉ giao vai trò Nhân viên, Kế toán viên, KTTH, Kế toán trưởng nhóm, nhân viên HCNS; chỉ giao công ty mình phụ trách; xem danh sách tài khoản thuộc công ty mình và của chính mình. Không tạo tài khoản mới; không đổi tên, email, mật khẩu; không khóa, mở khóa, xóa; không tự đổi vai trò, công ty, quyền của mình | `director` |
| Quản trị hệ thống | Tạo tài khoản Chủ tịch; đặt lại mật khẩu; khóa khi có sự cố; lần cài đặt đầu tạo được tài khoản bất kỳ; xem nhật ký tài khoản. Không đổi vai trò, công ty, quyền, thông tin của tài khoản không phải Chủ tịch (xem E2); không mở khóa, xóa | `admin` |
| Quản trị phần mềm kế toán | Khóa riêng một người ở phần mềm kế toán; giữ tài khoản dự phòng có mật khẩu riêng | `admin` (kế toán) |
| Người dùng khác | Không xem danh sách tài khoản | – |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Hệ thống** | |
| └ Tài khoản người dùng | Tạo, sửa, khóa, mở khóa, xóa; gán vai trò, công ty, quyền; giữ là Nhân viên; đặt lại mật khẩu; xem nhật ký |
| **Hệ thống (phần mềm Kế toán)** | |
| └ Người dùng & công ty | Cập nhật lại tài khoản; khóa riêng một người |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người tạo tài khoản, giao vai trò, khóa, xóa | Chủ tịch | – | test.chutich |
| Người phân vai trò trong công ty mình | Giám đốc | Được giao công ty của người được phân vai trò | test.giamdoc |
| Người đặt lại mật khẩu, khóa khi có sự cố | Quản trị hệ thống | – | test.it |
| Người khai nhân viên mới | Trưởng phòng HCNS | Được giao VHS; khai báo qua KTTH, Giám đốc khối duyệt (xem tài liệu Hồ sơ nhân sự) | test.truonghcns |
| Người duyệt khai báo nhân viên mới | KTTH, Giám đốc | Được giao VHS | test.ktth, test.giamdoc |
| Người được cấp tài khoản | Vai trò được giao khi test | Tạo mới trong lúc test | Tạo trong kịch bản (ví dụ test.moi1) |
| Người thuộc công ty khác VHS, để thử Giám đốc khối không thấy, không sửa được | Bất kỳ | Được giao một công ty khác VHS | test.ketoan.mpn (công ty MPN) |
| Quản trị phần mềm Kế toán | Quản trị (phần mềm Kế toán) | Tài khoản riêng của phần mềm Kế toán, không qua đăng nhập chung | Chưa có – cần tạo thêm |

**Kịch bản thử nhanh:**

1. Đăng nhập test.chutich → Hệ thống › Tài khoản người dùng → tạo tài khoản test.moi1, vai trò Kế toán viên, công ty VHS, quyền lập Thu Chi & Vay nợ; xem trước người này giữ bước duyệt nào → lưu.
2. Đăng nhập test.moi1 ở TIMORI ONE. Mong đợi: menu có Nghiệp vụ › Thu Chi & Vay nợ. Đăng nhập test.moi1 ở phần mềm Kế toán bằng cùng mật khẩu. Mong đợi: vào được với quyền Kế toán viên.
3. test.giamdoc → Tài khoản người dùng → đổi vai trò test.moi1 sang KTTH. Mong đợi: lưu được. Thử giao vai trò CFO. Mong đợi: bị chặn.
4. test.it → đặt lại mật khẩu của test.moi1. Mong đợi: test.moi1 đăng nhập chỉ mở được màn hình đổi mật khẩu cho tới khi đổi xong.
5. test.chutich khóa test.moi1. Mong đợi: test.moi1 không đăng nhập được TIMORI ONE, và không vào được phần mềm Kế toán sau tối đa 5 phút. Sau đó xóa test.moi1 (chưa có chứng từ nên xóa hẳn).
6. Thử luồng nhân viên mới: test.truonghcns → Nhân sự › Phòng ban & cấp trên → Thêm nhân viên có tài khoản đăng nhập; test.ktth, test.giamdoc duyệt ở Nhân sự › Khai báo HCNS chờ duyệt. Mong đợi: tài khoản mới vai trò Nhân viên, dấu Chờ gán vai trò; test.chutich thấy nó ở Tài khoản người dùng.
