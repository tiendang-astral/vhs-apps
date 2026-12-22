# Tài khoản & phân quyền `TAIKHOAN`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Mô hình Tài chính – Kế toán TIMORI GROUP (v06); quy định Chủ tịch ngày 16/11/2026 và 20/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/users.py`, `app/permissions.py`; `Timori-ke-toan-app/sso.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Mỗi người dùng có một tài khoản dùng chung cho TIMORI ONE và phần mềm kế toán. Chủ tịch tạo, sửa, khóa, xóa tài khoản; giao vai trò, công ty phụ trách, quyền nghiệp vụ và quyền ở phần mềm kế toán. Giám đốc khối phân vai trò cho người thuộc công ty mình phụ trách; Quản trị hệ thống chỉ làm việc kỹ thuật (tạo tài khoản Chủ tịch, đặt lại mật khẩu, khóa khi có sự cố). Nhân viên mới do Hành chính nhân sự khai sẽ có tài khoản vai trò Nhân viên, chờ Chủ tịch gán vai trò. Vai trò và công ty phụ trách quyết định người đó thấy gì và giữ bước duyệt nào ở mọi nghiệp vụ.

**Yêu cầu kỹ thuật:** Phiên đăng nhập TIMORI ONE có hiệu lực 12 giờ (đổi được trong cấu hình). Phần mềm kế toán cập nhật lại tài khoản 5 phút một lần và ngay khi TIMORI ONE báo có thay đổi. Nhật ký tài khoản hiện 300 dòng gần nhất.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph NS["Hồ sơ nhân sự"]
        A["HCNS khai nhân viên mới"]
    end
    A --> B["Tài khoản vai trò Nhân viên, chờ gán vai trò"]
    B --> C["Chủ tịch hoặc Giám đốc khối gán vai trò, công ty, quyền"]
    C --> D["Người dùng đăng nhập TIMORI ONE, đổi mật khẩu nếu được yêu cầu"]
    D --> E["Người dùng đăng nhập phần mềm kế toán bằng cùng tài khoản"]
    E --> F["Chủ tịch khóa khi nghỉ việc, hoặc tự khóa sau ngày làm việc cuối"]
    F --> G(["Kết thúc"])
```

Nhân viên mới thường được Hành chính nhân sự khai ở Hồ sơ nhân sự; phần mềm tạo tài khoản vai trò Nhân viên (chỉ dùng Công việc & Nghỉ phép) và báo Chủ tịch. Chủ tịch hoặc Giám đốc khối gán vai trò, công ty phụ trách và quyền; trước khi lưu có thể xem trước người này sẽ giữ bước duyệt nào, ở công ty nào, trùng với ai. Chủ tịch cũng có thể tạo tài khoản trực tiếp. Người dùng đăng nhập TIMORI ONE; nếu mật khẩu do Quản trị hệ thống đặt thì phải đổi trước. Khi đăng nhập phần mềm kế toán, phần mềm này hỏi TIMORI ONE để kiểm tra mật khẩu và lấy quyền. Khi người dùng nghỉ việc, Chủ tịch khóa tài khoản, hoặc tài khoản tự khóa sau ngày làm việc cuối do HCNS khai.

**Ai được làm gì với tài khoản**

| Người thực hiện | Được làm | Không được làm | Mã |
|---|---|---|---|
| Chủ tịch | Tạo, sửa, khóa, mở khóa, xóa mọi tài khoản; giao mọi vai trò; xác nhận giữ vai trò Nhân viên | Tự đổi vai trò, tự khóa mình; xóa tài khoản đang dùng | `chairman` |
| Giám đốc khối | Sửa vai trò, công ty, quyền của người thuộc công ty mình phụ trách; chỉ giao vai trò Nhân viên, Kế toán viên, KTTH, Kế toán trưởng nhóm, nhân viên HCNS; chỉ giao công ty mình phụ trách | Tạo tài khoản mới; đổi tên, email, mật khẩu; khóa, mở khóa; xóa; tự đổi vai trò, công ty, quyền của mình | `director` |
| Quản trị hệ thống | Tạo tài khoản Chủ tịch; đặt lại mật khẩu; khóa khi có sự cố; lần cài đặt đầu tạo được tài khoản bất kỳ | Đổi vai trò, công ty, quyền, thông tin của tài khoản không phải Chủ tịch (xem E7); mở khóa; xóa | `admin` |
| Người dùng | Tự đổi mật khẩu; đăng xuất mọi thiết bị | – | – |

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ gán vai trò" as role_pending
    state "Phải đổi mật khẩu" as must_change_pw
    state "Đang hoạt động" as active
    state "Đã khóa" as locked
    [*] --> role_pending: HCNS khai nhân viên mới
    [*] --> active: Chủ tịch tạo
    [*] --> must_change_pw: Quản trị hệ thống tạo
    role_pending --> active: Chủ tịch, Giám đốc khối gán vai trò
    active --> must_change_pw: Quản trị hệ thống đặt lại mật khẩu
    must_change_pw --> active: Người dùng đổi mật khẩu
    active --> locked: Khóa, hoặc qua ngày làm việc cuối
    locked --> active: Chủ tịch mở khóa
    locked --> [*]: Chủ tịch xóa
```

"Chờ gán vai trò" và "Phải đổi mật khẩu" là dấu đánh trên tài khoản đang hoạt động: người dùng vẫn đăng nhập được, nhưng tài khoản Chờ gán vai trò chỉ dùng được Công việc & Nghỉ phép, còn tài khoản Phải đổi mật khẩu chỉ mở được màn hình đổi mật khẩu. Chủ tịch có thể bấm "Giữ là Nhân viên" để bỏ dấu Chờ gán vai trò. Tài khoản đã có chứng từ thì khi xóa chỉ bị khóa. Tài khoản bị gộp do trùng hồ sơ nhân sự thì khóa vĩnh viễn, không mở lại được.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ gán vai trò | Nhân viên mới do HCNS khai, đang ở vai trò Nhân viên, chờ Chủ tịch gán vai trò, công ty | `role_pending` |
| Phải đổi mật khẩu | Mật khẩu do Quản trị hệ thống đặt; phải đổi ở lần đăng nhập kế tiếp | `must_change_pw` |
| Đang hoạt động | Đăng nhập và dùng được theo vai trò | `active=1` |
| Đã khóa | Không đăng nhập được ở cả hai phần mềm; mọi phiên đang mở bị đăng xuất | `active=0` |
| Đã gộp | Tài khoản trùng đã gộp vào tài khoản khác; không đăng nhập, không mở lại | `merged_into` |

## 3. Input & Output

**Input** – thông tin nhập khi tạo, sửa tài khoản:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tên đăng nhập | Có | Viết liền không dấu: chữ thường, số, dấu chấm, gạch; 2–59 ký tự; không trùng. Nếu sai hoặc trùng, phần mềm gợi ý tên khác | `username` |
| Họ tên | Có | – | `full_name` |
| Vai trò | Có | Một trong các vai trò ở bảng Theo loại | `role` |
| Mật khẩu | Khi tạo | Tối thiểu 6 ký tự | `password` |
| Công ty phụ trách | Với vai trò không phải toàn tập đoàn | Ít nhất một công ty. Giám đốc khối chỉ được giao công ty của một nhóm. Mỗi công ty chỉ một KTTH và một Kế toán trưởng nhóm đang hoạt động | `company_ids` |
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
| Nhật ký tài khoản | Mỗi lần tạo, sửa, khóa, xóa, đặt lại hoặc tự đổi mật khẩu, đăng xuất mọi thiết bị | Chủ tịch và Quản trị hệ thống xem | `user_log` |
| Thông báo thay đổi | Khi Quản trị hệ thống hoặc Giám đốc khối thay đổi tài khoản; khi ai đó đặt lại mật khẩu của người khác | Mọi Chủ tịch; người bị thay đổi (khi Quản trị hệ thống làm hoặc khi đặt lại mật khẩu) | `_alert()` |
| Thông báo nhân viên mới chờ gán vai trò | Khi HCNS khai nhân viên mới | Mọi Chủ tịch | `mark_role_pending()` |
| Lịch sử phân công KTTH, Kế toán trưởng | Mỗi lần tạo, sửa, xóa tài khoản | Dùng để xác định người chịu trách nhiệm khóa sổ, báo cáo tài chính theo giai đoạn | `resphist` |
| Tài khoản ở phần mềm kế toán | Lần đầu đăng nhập phần mềm kế toán; mỗi lần cập nhật định kỳ | Phần mềm kế toán tạo, cập nhật tài khoản với vai trò và công ty theo TIMORI ONE, không lưu mật khẩu | `apply()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Tài khoản, mật khẩu, vai trò và công ty phụ trách chỉ quản lý ở TIMORI ONE; phần mềm kế toán lấy theo.
- **R2** Hệ thống luôn còn ít nhất một tài khoản Chủ tịch đang hoạt động.
- **R3** Không ai tự đổi vai trò hoặc tự khóa tài khoản đang đăng nhập.
- **R4** Mỗi công ty chỉ có một KTTH và một Kế toán trưởng nhóm đang hoạt động.
- **R5** Giám đốc khối chỉ được giao công ty của một nhóm.
- **R6** Khóa tài khoản hoặc đặt lại mật khẩu của người khác thì mọi thiết bị của người đó bị đăng xuất, kể cả ở phần mềm kế toán.
- **R7** Mật khẩu do Quản trị hệ thống đặt phải được đổi ở lần đăng nhập kế tiếp; chưa đổi thì không vào được phần mềm kế toán.
- **R8** Mật khẩu mới phải khác mật khẩu hiện tại.
- **R9** Tài khoản đã có chứng từ không bị xóa hẳn mà chỉ bị khóa, để giữ lịch sử.
- **R10** Tài khoản tự khóa từ ngày sau ngày làm việc cuối do HCNS khai; nếu Chủ tịch mở lại sau đó thì không bị tự khóa lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R11** Mọi thay đổi tài khoản đều được ghi nhật ký; thay đổi do Quản trị hệ thống làm được báo ngay cho Chủ tịch.
- **R12** Người không được cấp quyền phần mềm kế toán không đăng nhập được phần mềm kế toán.

**Edge case**

*Khi tạo, sửa*

- **E1** Giao một công ty đã có KTTH khác đang hoạt động → phần mềm chặn, cho biết người đang phụ trách (R4).
- **E2** Giám đốc khối được giao công ty của hai nhóm → phần mềm chặn; tài khoản cũ đang như vậy thì danh sách hiện cảnh báo (R5).
- **E3** Khóa hoặc đổi vai trò tài khoản Chủ tịch duy nhất → phần mềm chặn, yêu cầu tạo Chủ tịch khác trước (R2).
- **E4** Mở lại tài khoản đã gộp → phần mềm chặn, chỉ ra tài khoản cần dùng.
- **E5** Giám đốc khối sửa tài khoản ngoài công ty mình hoặc vai trò chỉ Chủ tịch giao → phần mềm chặn.
- **E6** Xóa tài khoản chỉ mới lập đề nghị tạm ứng, hợp đồng, nhiệm vụ… nhưng chưa có chứng từ thu chi → phải khóa thay vì xóa để giữ lịch sử (R9). ⚠ Hiện phần mềm chỉ xét chứng từ thu chi, lương, quỹ, hồ sơ vay và lượt duyệt chứng từ, nên các tài khoản này bị xóa hẳn.
- **E7** Quản trị hệ thống đổi vai trò một tài khoản sang Chủ tịch, hoặc sửa tài khoản Chủ tịch → phải bị chặn như mọi thay đổi vai trò khác của Quản trị hệ thống. ⚠ Hiện giới hạn của Quản trị hệ thống chỉ áp dụng khi cả vai trò cũ và mới đều không phải Chủ tịch, nên Quản trị hệ thống nâng được người khác lên Chủ tịch và sửa mọi thông tin của tài khoản Chủ tịch (Chủ tịch vẫn nhận thông báo).

*Khi đăng nhập*

- **E8** Sai mật khẩu nhiều lần → phải tạm khóa đăng nhập để chống dò mật khẩu. ⚠ Hiện phần mềm không giới hạn số lần đăng nhập sai.
- **E9** Đã qua ngày làm việc cuối → tài khoản bị khóa ngay. ⚠ Hiện việc khóa chỉ chạy khi có người đăng nhập TIMORI ONE hoặc mở một số màn hình nhân sự, không chạy theo lịch; trong lúc chờ, người đó vẫn đăng nhập được phần mềm kế toán và phiên đang mở vẫn dùng được.
- **E10** TIMORI ONE không hoạt động → không đăng nhập phần mềm kế toán bằng tài khoản chung được; dùng tài khoản quản trị dự phòng của phần mềm kế toán.
- **E11** Tài khoản không còn ở TIMORI ONE → lần cập nhật sau, phần mềm kế toán khóa tài khoản đó và đăng xuất các phiên.
- **E12** Quản trị phần mềm kế toán muốn tạm chặn một người chỉ ở phần mềm kế toán → khóa riêng được; lần cập nhật từ TIMORI ONE không mở lại.
- **E13** Mất điện thoại → người dùng bấm đăng xuất mọi thiết bị; mọi phiên cũ hết hiệu lực, thông báo đẩy bị gỡ.

## 5. Phân quyền

Bảng "Ai được làm gì với tài khoản" ở mục 1 là phân quyền chính của nghiệp vụ này. Bổ sung:

| Vai trò | Quyền | Mã |
|---|---|---|
| Chủ tịch, Quản trị hệ thống | Xem nhật ký tài khoản | `chairman` · `admin` |
| Giám đốc khối | Xem danh sách tài khoản thuộc công ty mình và của chính mình | `director` |
| Quản trị phần mềm kế toán | Khóa riêng một người ở phần mềm kế toán; giữ tài khoản dự phòng có mật khẩu riêng | `admin` (kế toán) |
| Người dùng khác | Không xem danh sách tài khoản | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Đăng nhập chung | Dùng một tài khoản TIMORI ONE để vào cả phần mềm kế toán; phần mềm kế toán hỏi TIMORI ONE mỗi lần đăng nhập | SSO |
| Vai trò | Vị trí của người dùng, quyết định họ thấy gì và giữ bước duyệt nào | `role` |
| Công ty phụ trách | Các công ty người dùng được giao; giới hạn số liệu họ thấy và chứng từ họ duyệt | `user_companies` |
| Vai trò toàn tập đoàn | Vai trò xem, duyệt mọi công ty mà không cần giao | `GLOBAL_ROLES` |
| Quyền nghiệp vụ | Quyền lập từng loại chứng từ của Kế toán viên | `permissions` |
| Ngày làm việc cuối | Ngày HCNS khai trên hồ sơ nhân sự; qua ngày này tài khoản tự khóa | `end_date` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| KSNB | Kiểm soát nội bộ | `auditor` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Hồ sơ nhân sự | Tạo tài khoản cho nhân viên mới; cung cấp ngày làm việc cuối để tự khóa; gộp tài khoản trùng |
| Nghỉ việc & bàn giao | Chuyển việc, xếp lại cấp dưới khi tài khoản đến ngày làm việc cuối |
| Phần mềm kế toán | Kiểm tra mật khẩu và lấy vai trò, công ty từ TIMORI ONE; cập nhật định kỳ |
| Mọi nghiệp vụ có duyệt | Dùng vai trò và công ty phụ trách để xác định người lập, người duyệt từng bước |
| Kiểm tra kế toán hằng tuần | Dùng lịch sử phân công KTTH, Kế toán trưởng để gắn người chịu trách nhiệm khóa sổ |
| Đánh giá hiệu quả | Dùng thiết bị đăng nhập để dò dùng chung tài khoản; dùng họ tên, email để dò một người nhiều tài khoản |
| Thông báo email / Zalo | Gửi thông báo thay đổi tài khoản theo email, số Zalo khai ở đây |
