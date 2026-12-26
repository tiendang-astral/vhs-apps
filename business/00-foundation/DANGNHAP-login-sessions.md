# Đăng nhập & phiên làm việc `DANGNHAP`

> **Căn cứ:** Quy định Chủ tịch ngày 20/12/2026 và 21/12/2026 (bản chạy thử); kết luận họp rà soát nghiệp vụ tháng 12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/api/routes.py` (phần đăng nhập), `app/http.py`, `app/security.py`, `app/services/users.py`, `app/services/integration.py`; `Timori-ke-toan-app/server.mjs`, `sso.mjs` · **Cập nhật:** 25/12/2026

**Mô tả:** Người dùng đăng nhập TIMORI ONE bằng tên đăng nhập và mật khẩu, rồi dùng chính tài khoản đó để vào phần mềm Kế toán. Không có tự đăng ký: tài khoản do Chủ tịch, Quản trị hệ thống tạo hoặc sinh ra từ khai báo nhân viên mới của HCNS (xem TAIKHOAN). Tài liệu này nói cách đăng nhập, đổi mật khẩu, tự lấy lại mật khẩu khi quên, thời hạn phiên, đăng nhập nhiều máy, đăng xuất và các trường hợp bị từ chối hoặc bị đăng xuất.

---

## 1. Luồng hoạt động

```plantuml
@startuml DANGNHAP
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 300

|Người dùng|
start
repeat
  if (Nhớ mật khẩu?) then (Quên)
    :Bấm Quên mật khẩu,\nnhập tên đăng nhập;
    |TIMORI ONE|
    :Gửi mã qua email hoặc Zalo\nđã khai;
    |Người dùng|
    :Nhập mã, đặt mật khẩu mới;
    |TIMORI ONE|
    :Thu hồi mọi phiên cũ;
    |Người dùng|
  else (Nhớ)
  endif
  :Nhập tên đăng nhập, mật khẩu;
  |TIMORI ONE|
  :Kiểm tra tài khoản, mật khẩu;
repeat while (Kết quả) is (Sai, bị khoá) not (Đúng)
if (Phải đổi mật khẩu?) then (Có)
  |Người dùng|
  :Đổi mật khẩu;
else (Không)
endif
|Người dùng|
:Làm việc theo vai trò\n(một hoặc nhiều máy);
if (Dùng phần mềm Kế toán?) then (Có)
  |Phần mềm Kế toán|
  :Đăng nhập bằng cùng tài khoản;
  |TIMORI ONE|
  if (Đủ điều kiện?) then (Không)
    |Phần mềm Kế toán|
    :Bị từ chối;
    stop
  else (Có)
    |Phần mềm Kế toán|
    :Làm việc theo quyền kế toán;
  endif
else (Không)
endif
|Người dùng|
:Đăng xuất, hoặc hết thời hạn phiên;
stop
@enduml
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Đang hiệu lực (token)" as live
    state "Hết hạn (exp)" as expired
    state "Bị thu hồi (token_ver)" as revoked
    state "Đã đăng xuất (logout)" as out
    [*] --> live: Đăng nhập
    live --> expired: Hết thời hạn phiên
    live --> revoked: Đăng xuất mọi thiết bị, đặt lại mật khẩu, khoá
    live --> out: Đăng xuất
    expired --> [*]
    revoked --> [*]
    out --> [*]
```

Mỗi máy đăng nhập là một phiên riêng. TIMORI ONE không lưu từng phiên: phiên hết hiệu lực khi hết hạn, hoặc khi tài khoản được đánh dấu thu hồi mọi phiên cũ. Phần mềm Kế toán lưu từng phiên. Dấu Phải đổi mật khẩu thuộc tài khoản, không thuộc phiên (xem TAIKHOAN mục 2).

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Đang hiệu lực | TIMORI ONE: `token` còn hạn, khớp `token_ver` · Kế toán: dòng `sessions`, `tkt_session` | Dùng được phần mềm trên máy đó |
| Hết hạn | `exp` · `sessions.expires` | Quá thời hạn phiên (`TOKEN_HOURS`), phải đăng nhập lại |
| Bị thu hồi | `token_ver` tăng · xoá `sessions` | Mọi phiên cũ của tài khoản hết hiệu lực ngay (`logout_all`, `update_user`, `sweep()`, `grant_login()`, Kế toán `killSessions`) |
| Đã đăng xuất | `logout()` · Kế toán `/api/logout` | Người dùng bấm Đăng xuất |

## 3. Quy tắc nghiệp vụ

- **R1** Người dùng đăng nhập được khi đủ cả bốn điều kiện:
  - Tên đăng nhập có trong hệ thống. Không phân biệt chữ hoa, chữ thường; bỏ khoảng trắng đầu và cuối.
  - Tài khoản đang hoạt động: không bị khoá, không bị gộp. Người đã qua ngày làm việc cuối bị khoá trước khi xét (TAIKHOAN-R5).
  - Tài khoản đã được cấp đăng nhập. Hồ sơ nhân sự HCNS khai không kèm tài khoản thì không đăng nhập được.
  - Mật khẩu đúng.
  - Thiếu bất kỳ điều kiện nào → cùng một thông báo "Sai tên đăng nhập hoặc mật khẩu", không nói rõ lý do.
- **R2** Sai mật khẩu nhiều lần thì tạm khoá đăng nhập để chống dò mật khẩu. Tính riêng theo từng tên đăng nhập; chỉ người nhập sai phải chờ.
  - Phần mềm Kế toán: sai 10 lần trong 15 phút thì chờ 15 phút; đăng nhập đúng thì tính lại từ đầu.
  - TIMORI ONE: áp cùng ngưỡng như phần mềm Kế toán.
- **R3** Tài khoản mang dấu Phải đổi mật khẩu:
  - Dấu này có khi Quản trị hệ thống đặt mật khẩu (tạo mới, đặt lại) hoặc HCNS cấp tài khoản cho nhân viên mới. Chủ tịch đặt thì không bắt đổi.
  - Đăng nhập xong chỉ mở được màn hình Đổi mật khẩu. Đổi xong mới dùng được phần mềm. Có thể đăng xuất ngay tại màn hình này.
  - Màn hình này nói đúng người đã cấp mật khẩu (Quản trị hệ thống hoặc HCNS).
  - Chưa đổi thì không vào được phần mềm Kế toán.
- **R4** Quên mật khẩu: người dùng tự lấy lại ở màn hình đăng nhập.
  - Nhập tên đăng nhập → phần mềm gửi mã 6 chữ số tới email hoặc số Zalo đã khai và đang bật nhận thông báo (TAIKHOAN mục 5).
  - Thông báo trên màn hình giống nhau dù tên đăng nhập có hay không, có kênh nhận hay không, để không lộ tài khoản.
  - Mã dùng một lần, hết hạn sau 10 phút. Nhập sai 5 lần thì mã hết hiệu lực. Mỗi tài khoản xin mã tối đa 3 lần trong 1 giờ.
  - Mật khẩu mới theo chính sách mật khẩu (TAIKHOAN-D5; hiện tối thiểu 6 ký tự, khác mật khẩu hiện tại). Không bắt đổi lại sau đó.
  - Đặt lại xong: mọi phiên cũ ở cả hai phần mềm bị thu hồi; người dùng nhận thông báo "mật khẩu vừa được đặt lại" qua kênh còn lại; nhật ký tài khoản ghi lại.
  - Tài khoản bị khoá, bị gộp, chưa cấp đăng nhập, hoặc chưa khai email, Zalo → không lấy lại được; nhờ Quản trị hệ thống hoặc Chủ tịch đặt lại. Giám đốc khối không đặt lại được.
- **R5** Thời hạn phiên tính từ lúc đăng nhập, không kéo dài khi đang dùng: TIMORI ONE 12 giờ, phần mềm Kế toán 8 giờ.
- **R6** Một tài khoản đăng nhập cùng lúc được trên nhiều máy (máy tính, điện thoại), không giới hạn số máy; mỗi máy một phiên riêng. Đăng nhập máy mới không làm đăng xuất máy cũ.
- **R7** Mọi phiên cũ bị thu hồi khi:
  - Người dùng bấm Đăng xuất mọi thiết bị (VD mất điện thoại). Máy đang dùng vẫn giữ đăng nhập. Áp cho cả hai phần mềm.
  - Người dùng tự đổi mật khẩu (VD nghi bị lộ). Máy đang dùng vẫn giữ đăng nhập. Áp cho cả hai phần mềm.
  - Người khác đặt lại mật khẩu, khoá tài khoản; tài khoản tự khoá sau ngày làm việc cuối; HCNS cấp tài khoản cho hồ sơ nhân sự; người dùng tự lấy lại mật khẩu (R4).
  - Riêng phần mềm Kế toán, thêm: đổi quyền kế toán ở TIMORI ONE; tài khoản không còn ở TIMORI ONE; quản trị phần mềm Kế toán khoá riêng. Có hiệu lực chậm nhất sau 5 phút.
  - Đổi vai trò, công ty ở TIMORI ONE không đăng xuất; vai trò mới có hiệu lực ngay từ thao tác kế tiếp.
- **R8** Phần mềm Kế toán dùng cùng tên đăng nhập và mật khẩu TIMORI ONE.
  - Chỉ người có quyền ở phần mềm Kế toán (mặc định theo vai trò hoặc chọn riêng, xem TAIKHOAN-R8) mới vào được. Người khác bị từ chối, kèm lời nhắn nhờ mở quyền ở TIMORI ONE.
  - Phần mềm Kế toán hỏi TIMORI ONE để kiểm tra mật khẩu; riêng tài khoản quản trị dự phòng của phần mềm Kế toán tự kiểm tra.
  - Đăng xuất ở phần mềm Kế toán đăng xuất mọi máy đang vào phần mềm Kế toán. Đổi mật khẩu ở phần mềm Kế toán chỉ cho tài khoản quản trị dự phòng.
- **R9** Bản chạy thử:
  - Chỉ vai trò được chỉ định đăng nhập được, mặc định là Chủ tịch. Người khác được báo dùng bản chính thức.
  - Dữ liệu chưa được ẩn danh thì không ai đăng nhập được.
  - Chủ tịch được "xem với tư cách" người khác để thử luồng nhiều vai trò. Khi đó không đổi mật khẩu, không đăng xuất thiết bị của người kia, không bị bắt đổi mật khẩu. Bản chính thức không có chức năng này.
  - Bản chạy thử không nối phần mềm Kế toán.
- **R10** Quyền:

  | Vai trò | Được làm |
  |---|---|
  | Người dùng có tài khoản | Đăng nhập TIMORI ONE; đổi mật khẩu; tự lấy lại mật khẩu; đăng xuất; đăng xuất mọi thiết bị |
  | Người có quyền ở phần mềm Kế toán | Đăng nhập phần mềm Kế toán bằng cùng tài khoản |
  | Quản trị hệ thống | Đặt lại mật khẩu; người được đặt lại phải đổi ở lần đăng nhập kế tiếp |
  | Chủ tịch | Đặt lại mật khẩu, không bắt đổi. Ở bản chạy thử: đăng nhập, xem với tư cách người khác |
  | Quản trị phần mềm Kế toán | Đăng nhập bằng tài khoản dự phòng có mật khẩu riêng |
  | Hồ sơ nhân sự chưa cấp tài khoản, tài khoản bị khoá, đã gộp | Không đăng nhập được |

**Đề xuất**

- **D1** *Chưa đúng* — R2: TIMORI ONE hiện không giới hạn số lần sai mật khẩu; cần áp ngưỡng như phần mềm Kế toán.
- **D2** *Chưa đúng* — R2: phần mềm Kế toán hiện đếm lần sai theo địa chỉ mạng, không theo tên đăng nhập; khi mọi người vào qua cùng một địa chỉ (văn phòng, máy chủ trung gian) thì 10 lần sai của bất kỳ ai làm mọi người không đăng nhập được 15 phút, và một lần đúng của bất kỳ ai lại tính từ đầu. Cần đếm theo tên đăng nhập.
- **D3** *Chưa đúng* — R3: màn hình bắt đổi mật khẩu hiện luôn ghi "mật khẩu do Quản trị hệ thống đặt", ở cả phần mềm Kế toán; cần ghi đúng người cấp.
- **D4** *Chưa đúng* — R4: hiện không có chức năng tự lấy lại mật khẩu; người dùng phải nhờ Quản trị hệ thống hoặc Chủ tịch. Cần làm theo R4 (cách Odoo, SAP, Microsoft làm: mã một lần qua kênh đã xác thực, hết hạn ngắn, giới hạn số lần, thu hồi phiên cũ).
- **D5** *Chưa đúng* — R7: đăng xuất mọi thiết bị hiện chỉ áp cho TIMORI ONE; phiên ở phần mềm Kế toán vẫn dùng được tới hết 8 giờ. Tự đổi mật khẩu hiện chỉ làm phần mềm Kế toán đăng xuất; TIMORI ONE trên các máy khác vẫn dùng được tới hết 12 giờ. Cần thu hồi ở cả hai phần mềm.
- **D6** *Bổ sung* — Tham số đăng nhập cấu hình theo cách ERP: Chủ tịch cấu hình, phạm vi toàn tập đoàn, có hiệu lực từ lần đăng nhập kế tiếp, lưu lịch sử thay đổi.

  | Tham số | Mặc định |
  |---|---|
  | Thời hạn phiên TIMORI ONE | 12 giờ |
  | Thời hạn phiên phần mềm Kế toán | 8 giờ |
  | Số lần sai mật khẩu trước khi tạm khoá / thời gian chờ | 10 lần trong 15 phút / 15 phút |
  | Mã lấy lại mật khẩu: hiệu lực / số lần nhập sai / số lần xin mã | 10 phút / 5 lần / 3 lần mỗi giờ |
  | Kênh gửi mã | Email và Zalo |

  Lý do: các giá trị này hiện cố định trong phần mềm hoặc do người quản trị máy chủ đặt, lãnh đạo không chủ động đổi được chính sách.
- **D7** *Bổ sung* — Danh sách máy đang đăng nhập: người dùng xem các máy đang đăng nhập (loại máy, trình duyệt, lần đăng nhập gần nhất) và đăng xuất từng máy. Lý do: R6 cho nhiều máy cùng lúc, hiện chỉ có cách đăng xuất tất cả.
- **D8** *Bổ sung* — Báo người dùng khi tài khoản đăng nhập từ máy mới chưa từng dùng. Lý do: phát hiện sớm lộ mật khẩu khi không giới hạn số máy.

## 4. Edge case

- **E1** TIMORI ONE không hoạt động → không đăng nhập phần mềm Kế toán bằng tài khoản chung được; dùng tài khoản quản trị dự phòng của phần mềm Kế toán.
- **E2** Phiên hết hạn hoặc bị thu hồi khi đang nhập dở → về màn hình đăng nhập; phần đang nhập chưa lưu bị mất.

**Đề xuất**

- **D9** *Bổ sung* — Xin mã lấy lại mật khẩu hai lần liền nhau → chỉ mã mới nhất dùng được, mã cũ hết hiệu lực. Lý do: tránh nhiều mã cùng còn hạn.
- **D10** *Bổ sung* — Phiên sắp hết hạn (còn 10 phút) khi người dùng đang nhập dở → báo trước để lưu. Lý do: E2 làm mất dữ liệu đang nhập.

## 5. Input & Output

### 5.1. Đăng nhập

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Tên đăng nhập | Tài khoản dùng chung hai phần mềm | Bắt buộc; không phân biệt chữ hoa, chữ thường; bỏ khoảng trắng đầu và cuối | test.nhanvien |
| Mật khẩu | Mật khẩu hiện tại | Bắt buộc | – |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Phiên đăng nhập | Mỗi lần đăng nhập đúng | Lưu trên máy người dùng |
| Ghi nhận thiết bị, địa chỉ mạng | Mỗi lần đăng nhập TIMORI ONE | Dùng để dò dùng chung tài khoản (xem HIEUQUA) |
| Gỡ thông báo đẩy | Khi đăng xuất mọi thiết bị, khi tài khoản bị khoá | Các máy đã đăng ký nhận thông báo |

### 5.2. Đổi mật khẩu

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Mật khẩu hiện tại | Xác nhận đúng người | Bắt buộc; phải đúng | – |
| Mật khẩu mới | Mật khẩu thay thế | Bắt buộc; tối thiểu 6 ký tự; khác mật khẩu hiện tại | – |
| Nhập lại mật khẩu mới | Tránh gõ nhầm | Bắt buộc; trùng mật khẩu mới | – |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Bỏ dấu Phải đổi mật khẩu | Đổi thành công | Tài khoản |
| Báo phần mềm Kế toán | Khi đổi mật khẩu, đặt lại mật khẩu, khoá tài khoản | Phần mềm Kế toán cập nhật tài khoản, đăng xuất phiên cũ |
| Nhật ký tài khoản | Tự đổi mật khẩu, đăng xuất mọi thiết bị | Xem TAIKHOAN mục 5 |

### 5.3. Quên mật khẩu (theo R4)

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Tên đăng nhập | Tài khoản cần lấy lại | Bắt buộc | test.nhanvien |
| Mã xác nhận | Mã nhận qua email, Zalo | Bắt buộc; 6 chữ số; còn hạn; sai tối đa 5 lần | 482913 |
| Mật khẩu mới, nhập lại | Mật khẩu thay thế | Như 5.2 | – |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Mã xác nhận | Người dùng xin mã | Email hoặc Zalo đã khai của người dùng |
| Thông báo mật khẩu vừa đặt lại | Đặt lại thành công | Người dùng, qua kênh còn lại |
| Thu hồi mọi phiên cũ | Đặt lại thành công | Cả hai phần mềm |
| Nhật ký tài khoản | Xin mã, đặt lại thành công, nhập sai quá số lần | Chủ tịch, Quản trị hệ thống xem |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **TIMORI ONE** | |
| ├ Đăng nhập | Đăng nhập; Quên mật khẩu |
| ├ Đổi mật khẩu (bắt buộc) | Đổi mật khẩu, Đăng xuất |
| └ Menu tài khoản (góc trên bên phải) | Đổi mật khẩu, Đăng xuất mọi thiết bị, Đăng xuất |
| **Phần mềm Kế toán** | |
| ├ Đăng nhập | Đăng nhập |
| └ Thanh trên cùng | Đăng xuất; Đổi mật khẩu (chỉ tài khoản dự phòng) |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md). Chạy ở máy local: TIMORI ONE http://localhost:10082, phần mềm Kế toán http://localhost:10086.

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
5. Đăng nhập test.ketoan ở TIMORI ONE trên hai trình duyệt. Mong đợi: cả hai cùng dùng được (R6). Ở trình duyệt thứ nhất bấm Đăng xuất mọi thiết bị. Mong đợi: trình duyệt thứ hai về màn hình đăng nhập ở thao tác kế tiếp (R7). Phiên phần mềm Kế toán ở bước 3 hiện vẫn dùng được (D5).

Thử xong, chạy lại lệnh tạo tài khoản test trong [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md) để đưa mật khẩu test.nhanvien2 về `Test@2026`.
