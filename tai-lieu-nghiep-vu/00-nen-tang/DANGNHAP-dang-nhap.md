# Đăng nhập & phiên làm việc `DANGNHAP`

> **Căn cứ:** quy định Chủ tịch ngày 20/12/2026 và 21/12/2026 (bản chạy thử); mã nguồn `Timori-Quan-tri-tai-chinh/app/api/routes.py` (phần đăng nhập), `app/http.py`, `app/security.py`, `app/services/users.py`, `app/services/integration.py`, `web/js/app.js`; `Timori-ke-toan-app/server.mjs`, `sso.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Người dùng đăng nhập TIMORI ONE bằng tên đăng nhập và mật khẩu, rồi dùng chính tài khoản đó để vào phần mềm Kế toán. Không có tự đăng ký: tài khoản do Chủ tịch, Quản trị hệ thống tạo hoặc HCNS cấp cho nhân viên mới (xem TAIKHOAN). Tài liệu này nói cách đăng nhập, đổi mật khẩu, quên mật khẩu, thời hạn phiên, đăng xuất và các trường hợp bị từ chối hoặc bị đăng xuất.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người dùng nhập tên đăng nhập, mật khẩu"] --> B{"TIMORI ONE kiểm tra"}
    B -- "Sai, bị khóa" --> A
    B -- "Phải đổi mật khẩu" --> C["Người dùng đổi mật khẩu"]
    C --> D
    B -- "Đúng" --> D["Làm việc theo vai trò"]
    D --> E["Đăng xuất, hoặc hết thời hạn phiên"]
    E --> F(["Kết thúc"])
    D -.-> G
    subgraph KT["Phần mềm Kế toán"]
        G["Đăng nhập bằng cùng tài khoản"] --> H{"Hỏi TIMORI ONE"}
        H -- "Sai, chưa đổi mật khẩu, chưa được cấp quyền" --> X(["Bị từ chối"])
        H -- "Đúng" --> I["Làm việc theo quyền kế toán"]
    end
```

## 2. Sơ đồ trạng thái

### 2.1. Phiên đăng nhập

```mermaid
stateDiagram-v2
    state "Đang hiệu lực" as live
    state "Hết hạn" as expired
    state "Bị thu hồi" as revoked
    state "Đã đăng xuất" as out
    [*] --> live: Đăng nhập
    live --> expired: Hết thời hạn phiên
    live --> revoked: Đăng xuất mọi thiết bị, đặt lại mật khẩu, khóa
    live --> out: Đăng xuất
    expired --> [*]
    revoked --> [*]
    out --> [*]
```

**Ghi chú**

- Mỗi máy đăng nhập là một phiên riêng.
- TIMORI ONE không lưu từng phiên. Phiên hết hiệu lực khi hết hạn, hoặc khi tài khoản được đánh dấu "thu hồi mọi phiên cũ".
- Dấu Phải đổi mật khẩu thuộc tài khoản, không thuộc phiên (xem TAIKHOAN mục 2).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Đang hiệu lực | Dùng được phần mềm trên máy đó | TIMORI ONE: thẻ đăng nhập còn hạn, khớp `token_ver` · Kế toán: dòng `sessions` | `login` · `make_token()` · Kế toán `/api/login` |
| Hết hạn | Quá thời hạn phiên, phải đăng nhập lại | `exp` · `sessions.expires` | Tự hết theo `TOKEN_HOURS` |
| Bị thu hồi | Mọi phiên cũ của tài khoản hết hiệu lực ngay | `token_ver` tăng · xóa `sessions` | `logout_all` · `update_user` (đặt lại mật khẩu, khóa) · `sweep()` · `grant_login()` · Kế toán `killSessions` |
| Đã đăng xuất | Người dùng bấm Đăng xuất | TIMORI ONE xóa thẻ trên máy `soquy.token` · Kế toán xóa `sessions` | `logout()` · Kế toán `/api/logout` |

## 3. Input & Output

**Input** – thông tin người dùng nhập vào:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tên đăng nhập | Có | Không phân biệt chữ hoa, chữ thường; bỏ khoảng trắng đầu và cuối | `username` |
| Mật khẩu | Có | – | `password` |
| Mật khẩu hiện tại (khi đổi) | Có | Phải đúng | `old_password` |
| Mật khẩu mới | Có | Tối thiểu 6 ký tự; khác mật khẩu hiện tại | `new_password` |
| Nhập lại mật khẩu mới | Có | Trùng mật khẩu mới | – |
| Mật khẩu tài khoản quản trị dự phòng (phần mềm Kế toán) | Khi cài đặt | Tối thiểu 12 ký tự; tên 3–40 ký tự; chỉ tạo tại máy chủ hoặc có khóa thiết lập | `/api/setup` |

**Theo loại** – điểm khác nhau giữa hai phần mềm:

| | TIMORI ONE | Phần mềm Kế toán |
|---|---|---|
| Mã | `/api/auth/login` | `/api/login` |
| Kiểm tra mật khẩu | Tự kiểm tra | Hỏi TIMORI ONE; riêng tài khoản quản trị dự phòng tự kiểm tra |
| Thời hạn phiên | 12 giờ | 8 giờ |
| Giới hạn sai mật khẩu | Không có (xem R2) | Sai 10 lần trong 15 phút thì chờ 15 phút (xem R2) |
| Đăng xuất | Chỉ máy đang dùng | Mọi máy đang vào phần mềm Kế toán |
| Đăng xuất mọi thiết bị | Có | Không có nút riêng |
| Đổi mật khẩu | Có | Chỉ tài khoản quản trị dự phòng |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Phiên đăng nhập | Mỗi lần đăng nhập đúng | Lưu trên máy người dùng | `token` · `tkt_session` |
| Ghi nhận thiết bị, địa chỉ mạng | Mỗi lần đăng nhập TIMORI ONE | Dùng để dò dùng chung tài khoản (xem HIEUQUA) | `record_login()` |
| Gỡ thông báo đẩy | Khi đăng xuất mọi thiết bị, khi tài khoản bị khóa | Các máy đã đăng ký nhận thông báo | `push_subs` |
| Báo phần mềm Kế toán | Khi đổi mật khẩu, đặt lại mật khẩu, khóa tài khoản | Phần mềm Kế toán cập nhật tài khoản, đăng xuất phiên cũ | `users_notify_soon()` |

Nhật ký tự đổi mật khẩu, đăng xuất mọi thiết bị: xem TAIKHOAN mục 3.

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Chỉ tài khoản đang hoạt động, đã được cấp đăng nhập mới vào được. Tài khoản bị khóa, đã gộp, hoặc hồ sơ nhân sự chưa cấp tài khoản → báo "Sai tên đăng nhập hoặc mật khẩu", không nói rõ lý do.
- **R2** Sai mật khẩu nhiều lần thì tạm khóa đăng nhập, để chống dò mật khẩu. Chỉ người nhập sai phải chờ.
  - TIMORI ONE: ⚠ Hiện không giới hạn số lần sai.
  - Phần mềm Kế toán: ⚠ Hiện tính chung mọi người: 10 lần sai liền nhau của bất kỳ ai làm mọi người không đăng nhập được trong 15 phút; một lần đăng nhập đúng của bất kỳ ai lại tính từ đầu.
- **R3** Tài khoản mang dấu Phải đổi mật khẩu:
  - Dấu này có khi Quản trị hệ thống đặt mật khẩu (tạo mới, đặt lại) hoặc HCNS cấp tài khoản cho nhân viên mới. Chủ tịch đặt thì không bắt đổi.
  - Đăng nhập xong chỉ mở được màn hình Đổi mật khẩu. Đổi xong mới dùng được phần mềm. Có thể đăng xuất ngay tại màn hình này.
  - Màn hình này phải nói đúng người đã cấp mật khẩu. ⚠ Hiện luôn ghi "mật khẩu do Quản trị hệ thống đặt", ở cả phần mềm Kế toán.
  - Chưa đổi thì không vào được phần mềm Kế toán.
- **R4** Quên mật khẩu: không có chức năng tự lấy lại. Người dùng nhờ Quản trị hệ thống hoặc Chủ tịch đặt lại. Giám đốc khối không đặt lại được.
- **R5** Thời hạn phiên tính từ lúc đăng nhập, không kéo dài khi đang dùng.
- **R6** Một tài khoản đăng nhập cùng lúc được trên nhiều máy, không giới hạn số máy.
- **R7** Mọi phiên cũ bị thu hồi khi:
  - Người dùng bấm Đăng xuất mọi thiết bị (VD mất điện thoại). Máy đang dùng vẫn giữ đăng nhập. ⚠ Hiện phiên ở phần mềm Kế toán vẫn dùng được tới hết 8 giờ.
  - Người dùng tự đổi mật khẩu (VD nghi bị lộ). ⚠ Hiện chỉ phần mềm Kế toán đăng xuất; TIMORI ONE trên các máy khác vẫn dùng được tới hết 12 giờ.
  - Người khác đặt lại mật khẩu, khóa tài khoản; tài khoản tự khóa sau ngày làm việc cuối; HCNS cấp tài khoản cho hồ sơ nhân sự.
  - Riêng phần mềm Kế toán, thêm: đổi quyền kế toán ở TIMORI ONE; tài khoản không còn ở TIMORI ONE; quản trị phần mềm Kế toán khóa riêng. Có hiệu lực chậm nhất sau 5 phút.
  - Đổi vai trò, công ty ở TIMORI ONE không đăng xuất; vai trò mới có hiệu lực ngay từ thao tác kế tiếp.
- **R8** Phần mềm Kế toán dùng cùng tên đăng nhập và mật khẩu TIMORI ONE. Chỉ người có quyền ở phần mềm Kế toán (mặc định theo vai trò hoặc chọn riêng, xem TAIKHOAN bảng Theo loại) mới vào được. Người khác bị từ chối, kèm lời nhắn nhờ mở quyền ở TIMORI ONE.
- **R9** Bản chạy thử:
  - Chỉ vai trò được chỉ định đăng nhập được, mặc định là Chủ tịch. Người khác được báo dùng bản chính thức.
  - Dữ liệu chưa được ẩn danh thì không ai đăng nhập được.
  - Chủ tịch được "xem với tư cách" người khác để thử luồng nhiều vai trò. Khi đó không đổi mật khẩu, không đăng xuất thiết bị của người kia, không bị bắt đổi mật khẩu. Bản chính thức không có chức năng này.
  - Bản chạy thử không nối phần mềm Kế toán.

**Edge case**

- **E1** TIMORI ONE không hoạt động → không đăng nhập phần mềm Kế toán bằng tài khoản chung được; dùng tài khoản quản trị dự phòng của phần mềm Kế toán.
- **E2** Phiên hết hạn hoặc bị thu hồi khi đang nhập dở → về màn hình đăng nhập; phần đang nhập chưa lưu bị mất.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người dùng có tài khoản | Đăng nhập TIMORI ONE; đổi mật khẩu; đăng xuất; đăng xuất mọi thiết bị | – |
| Người có quyền ở phần mềm Kế toán | Đăng nhập phần mềm Kế toán bằng cùng tài khoản | `acc_role()` |
| Quản trị hệ thống | Đặt lại mật khẩu; người được đặt lại phải đổi ở lần đăng nhập kế tiếp | `admin` |
| Chủ tịch | Đặt lại mật khẩu, không bắt đổi. Ở bản chạy thử: đăng nhập, xem với tư cách người khác | `chairman` |
| Quản trị phần mềm Kế toán | Đăng nhập bằng tài khoản dự phòng có mật khẩu riêng | `admin` (kế toán) |
| Hồ sơ nhân sự chưa cấp tài khoản, tài khoản bị khóa, đã gộp | Không đăng nhập được | `no_login` · `active=0` · `merged_into` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **TIMORI ONE** | |
| ├ Đăng nhập | Đăng nhập |
| ├ Đổi mật khẩu (bắt buộc) | Đổi mật khẩu, Đăng xuất |
| └ Menu tài khoản (góc trên bên phải) | Đổi mật khẩu, Đăng xuất mọi thiết bị, Đăng xuất |
| **Phần mềm Kế toán** | |
| ├ Đăng nhập | Đăng nhập |
| └ Thanh trên cùng | Đăng xuất; Đổi mật khẩu (chỉ tài khoản dự phòng) |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Chạy ở máy local: TIMORI ONE http://localhost:10082, phần mềm Kế toán http://localhost:10086.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người đăng nhập thường | Nhân viên | Không có quyền ở phần mềm Kế toán | test.nhanvien |
| Người bị đặt lại mật khẩu | Nhân viên | – | test.nhanvien2 |
| Người đặt lại mật khẩu | Quản trị hệ thống | – | test.it |
| Người vào phần mềm Kế toán | Kế toán viên | Có quyền Kế toán viên ở phần mềm Kế toán | test.ketoan |

**Kịch bản thử nhanh:**

1. TIMORI ONE: đăng nhập test.nhanvien với mật khẩu sai. Mong đợi: báo sai tên đăng nhập hoặc mật khẩu. Đăng nhập lại bằng `Test@2026`. Mong đợi: vào được, menu chỉ có nhóm Công việc & Nghỉ phép và đề nghị.
2. test.it → Hệ thống › Tài khoản người dùng → đặt lại mật khẩu test.nhanvien2. Đăng nhập test.nhanvien2 bằng mật khẩu mới. Mong đợi: chỉ mở màn hình Đổi mật khẩu (R3). Thử đặt mật khẩu mới trùng mật khẩu hiện tại. Mong đợi: bị chặn. Đặt mật khẩu khác. Mong đợi: vào được.
3. Phần mềm Kế toán: đăng nhập test.ketoan bằng `Test@2026`. Mong đợi: vào được với quyền Kế toán viên (R8).
4. Phần mềm Kế toán: đăng nhập test.nhanvien. Mong đợi: bị từ chối, báo chưa được cấp quyền dùng phần mềm Kế toán.
5. Đăng nhập test.ketoan ở TIMORI ONE trên hai trình duyệt. Ở trình duyệt thứ nhất bấm Đăng xuất mọi thiết bị. Mong đợi: trình duyệt thứ hai về màn hình đăng nhập ở thao tác kế tiếp (R7). Phiên phần mềm Kế toán ở bước 3 vẫn dùng được (R7).

Thử xong, chạy lại lệnh tạo tài khoản test trong [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md) để đưa mật khẩu test.nhanvien2 về `Test@2026`.
