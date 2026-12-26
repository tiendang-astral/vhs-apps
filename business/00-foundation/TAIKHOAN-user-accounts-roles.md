# Tài khoản & phân quyền `TAIKHOAN`

> **Căn cứ:** Mô hình Tài chính – Kế toán TIMORI GROUP (v06); quy định Chủ tịch ngày 16/11/2026 và 20/11/2026; kết luận họp rà soát nghiệp vụ tháng 12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/users.py`, `hrreq.py`, `app/permissions.py`; `Timori-ke-toan-app/sso.mjs` · **Cập nhật:** 25/12/2026

**Mô tả:** Mỗi người dùng có một tài khoản dùng chung cho TIMORI ONE và phần mềm Kế toán. Quản trị hệ thống tạo tài khoản Chủ tịch; Chủ tịch tạo tài khoản HCNS; tài khoản của mọi nhân sự khác sinh ra khi khai báo nhân viên mới của HCNS được duyệt, ở vai trò Nhân viên, chờ Chủ tịch hoặc Giám đốc khối gán vai trò. Chủ tịch sửa, khoá, xoá tài khoản; giao vai trò, công ty phụ trách, quyền nghiệp vụ và quyền ở phần mềm Kế toán. Vai trò và công ty phụ trách quyết định người đó thấy gì và giữ bước duyệt nào ở mọi nghiệp vụ.

---

## 1. Luồng hoạt động

```plantuml
@startuml TAIKHOAN
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 260

|Quản trị hệ thống|
start
switch (Tài khoản cho ai?)
case (Chủ tịch)
  :Tạo tài khoản Chủ tịch;
case (HCNS)
  |Chủ tịch|
  :Tạo tài khoản\nTrưởng phòng HCNS;
case (Nhân viên khác)
  |HCNS|
  :Khai nhân viên mới\n(xem HOSONS);
  |Người duyệt hồ sơ|
  if (Duyệt theo tuyến) then (Từ chối)
    :Không tạo tài khoản;
    stop
  else (Đồng ý)
  endif
  |TIMORI ONE|
  :Tạo tài khoản vai trò Nhân viên,\nChờ gán vai trò;
  :Báo Chủ tịch;
  |Chủ tịch|
  if (Gán vai trò?) then (Gán vai trò, công ty, quyền)
    :Gán vai trò, công ty, quyền\n(Giám đốc khối làm được\ntrong công ty mình);
  else (Giữ là Nhân viên)
    :Xác nhận giữ là Nhân viên;
  endif
endswitch
|Người dùng|
:Đăng nhập, đổi mật khẩu\nnếu được yêu cầu (xem DANGNHAP);
:Đăng nhập phần mềm Kế toán\nbằng cùng tài khoản;
|TIMORI ONE|
:Khoá khi Chủ tịch khoá,\nhoặc qua ngày làm việc cuối;
stop
@enduml
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ gán vai trò (role_pending)" as role_pending
    state "Phải đổi mật khẩu (must_change_pw)" as must_change_pw
    state "Đang hoạt động (active=1)" as active
    state "Đã khoá (active=0)" as locked
    state "Đã gộp (merged_into)" as merged
    [*] --> role_pending: Khai báo nhân viên mới được duyệt
    [*] --> active: Chủ tịch tạo
    [*] --> must_change_pw: Quản trị hệ thống tạo
    role_pending --> active: Gán vai trò, Giữ là Nhân viên
    active --> must_change_pw: Quản trị hệ thống đặt lại mật khẩu
    must_change_pw --> active: Người dùng đổi mật khẩu
    active --> locked: Khoá, qua ngày làm việc cuối
    locked --> active: Chủ tịch mở khoá
    active --> merged: Gộp hồ sơ trùng
    locked --> [*]: Chủ tịch xoá
    merged --> [*]
```

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ gán vai trò | `role_pending` | Nhân viên mới do HCNS khai, đang ở vai trò Nhân viên, chờ Chủ tịch gán vai trò, công ty. Là dấu trên tài khoản đang hoạt động: vẫn đăng nhập, chỉ dùng được Công việc & Nghỉ phép |
| Phải đổi mật khẩu | `must_change_pw` | Mật khẩu do Quản trị hệ thống đặt, hoặc HCNS cấp cho nhân viên mới; đăng nhập chỉ mở được màn hình đổi mật khẩu (xem DANGNHAP-R3). Nhân viên mới HCNS cấp mang cả hai dấu |
| Đang hoạt động | `active=1` | Đăng nhập và dùng được theo vai trò |
| Đã khoá | `active=0` | Không đăng nhập được ở cả hai phần mềm; mọi phiên đang mở bị đăng xuất. Xoá tài khoản đã có chứng từ thì chỉ khoá (R4) |
| Đã gộp | `merged_into` | Tài khoản trùng hồ sơ nhân sự đã gộp vào tài khoản khác; khoá vĩnh viễn, không mở lại |

## 3. Quy tắc nghiệp vụ

- **R1** Tài khoản, mật khẩu, vai trò và công ty phụ trách chỉ quản lý ở TIMORI ONE. Phần mềm Kế toán dùng chung tài khoản (cách đăng nhập: xem DANGNHAP-R8).
  - Tài khoản không còn ở TIMORI ONE thì bị khoá ở phần mềm Kế toán.
  - Quản trị phần mềm Kế toán khoá riêng một người chỉ ở phần mềm Kế toán được; TIMORI ONE không mở lại.
- **R2** Hệ thống luôn còn ít nhất một tài khoản Chủ tịch đang hoạt động. Khoá, đổi vai trò hoặc xoá Chủ tịch duy nhất bị chặn; phải tạo Chủ tịch khác trước.
- **R3** Bắt đổi mật khẩu, quên mật khẩu, thời hạn phiên, bị đăng xuất khi khoá hoặc đặt lại mật khẩu: xem DANGNHAP-R3, R4, R5, R7.
- **R4** Tài khoản đã có chứng từ hoặc hồ sơ nghiệp vụ (thu chi, lương, quỹ, hồ sơ vay, lượt duyệt, đề nghị tạm ứng / thanh toán, hợp đồng, việc, nhiệm vụ…) không bị xoá hẳn mà chỉ bị khoá, để giữ lịch sử.
- **R5** Tài khoản tự khoá từ ngày sau ngày làm việc cuối do HCNS khai trên hồ sơ nhân sự.
  - Cùng lúc, việc của người đó được chuyển và cấp dưới được xếp lại (xem NGHIVIEC).
  - Chủ tịch mở lại sau đó thì không bị tự khoá lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R6** Thiết bị đăng nhập, họ tên, email được dùng để dò dùng chung tài khoản và một người nhiều tài khoản (xem HIEUQUA).
- **R7** Thông tin tài khoản:
  - Tên đăng nhập viết liền không dấu (chữ thường, số, dấu chấm, gạch), 2–59 ký tự, không trùng.
  - Vai trò không phải toàn tập đoàn phải có ít nhất một công ty phụ trách. Giám đốc khối được giao bao nhiêu công ty cũng được (không ràng buộc theo nhóm, xem TOCHUC-R1).
  - Mỗi công ty chỉ một KTTH và một Kế toán trưởng đang hoạt động (TOCHUC-R7).
  - Quyền nghiệp vụ riêng chỉ cho Kế toán viên.
- **R8** Phạm vi của từng nhóm vai trò:

  | | Toàn tập đoàn | Theo công ty được giao | Chỉ một phân hệ |
  |---|---|---|---|
  | Vai trò | Chủ tịch, CFO, KSNB, Ngân quỹ, Quản trị hệ thống, Trưởng phòng HCNS, Kế toán ngân sách | Kế toán viên, KTTH, Kế toán trưởng, Giám đốc khối, nhân viên HCNS | Quản lý hợp đồng, Người phụ trách hợp đồng, Pháp chế (chỉ hợp đồng); Nhân viên (chỉ Công việc & Nghỉ phép) |
  | Giao công ty | Không cần | Bắt buộc | Bắt buộc với vai trò hợp đồng |
  | Quyền mặc định ở phần mềm Kế toán | Chủ tịch, CFO, KSNB, Kế toán ngân sách: chỉ xem. Trưởng phòng HCNS: HCNS. Ngân quỹ, Quản trị hệ thống: không dùng | KTTH, Kế toán trưởng: Kế toán trưởng. Nhân viên HCNS: HCNS. Kế toán viên, Giám đốc khối: không dùng | Không dùng |

  - Quyền ở phần mềm Kế toán chọn riêng được: không dùng, chỉ xem, ghi sổ, Kế toán trưởng, HCNS.
  - Quản trị hệ thống không xem số liệu tài chính. Nhân viên chỉ dùng được Công việc & Nghỉ phép, kho thiết bị, đề nghị tạm ứng / thanh toán và hỗ trợ; mọi chức năng khác, kể cả chức năng thêm sau này, đều bị chặn.
- **R9** Quyền quản lý tài khoản:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Chủ tịch | Tạo, sửa, khoá, mở khoá, xoá mọi tài khoản; giao mọi vai trò; xác nhận giữ vai trò Nhân viên. Không tự đổi vai trò, tự khoá mình; không xoá tài khoản đang dùng | Mọi tài khoản; nhật ký tài khoản |
  | Giám đốc khối | Sửa vai trò, công ty, quyền của người thuộc công ty mình phụ trách; chỉ giao vai trò Nhân viên, Kế toán viên, KTTH, Kế toán trưởng, nhân viên HCNS; chỉ giao công ty mình phụ trách. Không tạo tài khoản; không đổi tên, email, mật khẩu; không khoá, mở khoá, xoá; không tự đổi vai trò, công ty, quyền của mình | Tài khoản thuộc công ty mình và của chính mình |
  | Quản trị hệ thống | Tạo tài khoản Chủ tịch; đặt lại mật khẩu; khoá khi có sự cố; lần cài đặt đầu (chưa có Chủ tịch) tạo được tài khoản bất kỳ. Không đổi vai trò, công ty, quyền, thông tin của bất kỳ tài khoản nào, kể cả Chủ tịch (E2); không mở khoá, xoá | Mọi tài khoản; nhật ký tài khoản |
  | Quản trị phần mềm Kế toán | Khoá riêng một người ở phần mềm Kế toán; giữ tài khoản dự phòng có mật khẩu riêng | Người dùng phần mềm Kế toán |
  | Người dùng khác | – | Không xem danh sách tài khoản |

- **R10** Trình tự tạo tài khoản (xem TOCHUC-R10): Quản trị hệ thống tạo Chủ tịch → Chủ tịch tạo tài khoản Trưởng phòng HCNS → tài khoản mọi nhân sự khác sinh ra từ khai báo nhân viên mới của HCNS. Chủ tịch tạo thẳng chỉ dùng cho tài khoản chức danh tạm, dùng chung, hoặc khi chưa có HCNS.

**Đề xuất**

- **D1** *Chưa đúng* — R4: hiện chỉ xét chứng từ thu chi, lương, quỹ, hồ sơ vay và lượt duyệt chứng từ; tài khoản chỉ mới lập đề nghị tạm ứng, hợp đồng, nhiệm vụ… vẫn bị xoá hẳn. Cần xét mọi hồ sơ nghiệp vụ có người đó là người lập, người duyệt, người nhận.
- **D2** *Chưa đúng* — R5: hiện có thể khoá trễ: chỉ khoá khi có người đăng nhập TIMORI ONE hoặc mở một số màn hình nhân sự; trong lúc chờ, người đó vẫn đăng nhập được phần mềm Kế toán và phiên đang mở vẫn dùng được. Cần khoá đúng 0 giờ ngày sau ngày làm việc cuối, không phụ thuộc có ai đăng nhập.
- **D3** *Chưa đúng* — R7: hiện Giám đốc khối chỉ được giao công ty cùng một nhóm, danh sách tài khoản cảnh báo khi giao công ty hai nhóm, màn hình ghi "Giám đốc nhóm", "Kế toán trưởng nhóm". Cần bỏ ràng buộc và cảnh báo theo nhóm, đổi tên hiển thị (xem TOCHUC-D1).
- **D4** *Chưa đúng* — R10: hiện Chủ tịch tạo thẳng được tài khoản cho bất kỳ ai mà không có hồ sơ nhân sự. Cần nhắc HCNS bổ sung hồ sơ cho tài khoản Chủ tịch tạo thẳng (xem TOCHUC-D4).
- **D5** *Bổ sung* — Chính sách mật khẩu theo cách ERP (ai cấu hình: Chủ tịch; phạm vi: toàn tập đoàn; có hiệu lực từ lần đổi mật khẩu kế tiếp; lưu lịch sử thay đổi): độ dài tối thiểu (mặc định 8, hiện cố định 6), bắt buộc có chữ và số, không trùng 3 mật khẩu gần nhất. Lý do: mật khẩu 6 ký tự dễ dò, nhất là khi TIMORI ONE chưa giới hạn số lần sai (DANGNHAP-R2).
- **D6** *Bổ sung* — Nhân viên mới ở Chờ gán vai trò quá 3 ngày làm việc → nhắc lại Chủ tịch, Giám đốc khối của công ty. Lý do: người đã đi làm nhưng không giữ được bước duyệt nào, việc dồn lên cấp trên.

## 4. Edge case

- **E2** Quản trị hệ thống đổi vai trò một tài khoản sang Chủ tịch, hoặc sửa thông tin, vai trò tài khoản Chủ tịch → bị chặn như mọi thay đổi vai trò khác của Quản trị hệ thống (trừ lần cài đặt đầu chưa có Chủ tịch).

**Đề xuất**

- **D7** *Chưa đúng* — E2: hiện Quản trị hệ thống vẫn đổi được vai trò sang Chủ tịch và sửa được tài khoản Chủ tịch; Chủ tịch chỉ nhận thông báo. Cần chặn.
- **D8** *Bổ sung* — Giám đốc khối mở tài khoản của người được giao nhiều công ty, trong đó có công ty mình không phụ trách → chỉ được thêm, bỏ công ty mình phụ trách; công ty khác giữ nguyên. Lý do: tránh Giám đốc vô tình gỡ người khỏi công ty khác.

## 5. Input & Output

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Tên đăng nhập | Dùng để đăng nhập cả hai phần mềm | Bắt buộc; viết liền không dấu: chữ thường, số, dấu chấm, gạch; 2–59 ký tự; không trùng. Sai hoặc trùng thì phần mềm gợi ý tên khác | nguyen.van.a |
| Họ tên | Tên hiển thị | Bắt buộc | Nguyễn Văn A |
| Vai trò | Quyết định thấy gì, giữ bước duyệt nào | Bắt buộc; một vai trò ở R8 | KTTH |
| Mật khẩu | Mật khẩu ban đầu | Bắt buộc khi tạo; tối thiểu 6 ký tự | – |
| Công ty phụ trách | Phạm vi dữ liệu, bước duyệt | Bắt buộc với vai trò theo công ty; ít nhất một công ty; trùng KTTH, Kế toán trưởng thì phần mềm cho biết người đang phụ trách | VHS, DP |
| Quyền nghiệp vụ | Mở thêm việc cho Kế toán viên | Không bắt buộc; chỉ với Kế toán viên: lập Thu Chi, Thanh toán đối tác, Quỹ TM, Thanh toán lương; kiểm tra bảng lương thay KTTH; lập hồ sơ vay; nhập và đối chiếu sao kê | Lập Thu Chi |
| Quyền ở phần mềm Kế toán | Mức dùng phần mềm Kế toán | Không bắt buộc; mặc định theo vai trò (R8) | Ghi sổ |
| Email, số Zalo | Nhận thông báo, lấy lại mật khẩu (DANGNHAP-R4) | Không bắt buộc; đúng định dạng | a@vhs.vn |
| Nhận thông báo email, Zalo | Bật, tắt từng kênh | Mặc định bật | Bật |
| Dùng Công việc & Nghỉ phép | Có tham gia giao việc, nghỉ phép không | Vai trò Nhân viên luôn dùng; tài khoản chức danh tạm, dùng chung thì bỏ chọn | Có |
| Đang hoạt động | Khoá, mở khoá | Mặc định có | Có |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Xem trước dòng duyệt | Khi Chủ tịch, Giám đốc khối chọn vai trò, công ty | Các bước duyệt người này sẽ giữ, phạm vi công ty, cảnh báo trùng người phụ trách |
| Nhật ký tài khoản | Mỗi lần tạo, sửa, khoá, xoá, đặt lại hoặc tự đổi mật khẩu, đăng xuất mọi thiết bị | Chủ tịch và Quản trị hệ thống xem; hiện 300 dòng gần nhất |
| Thông báo thay đổi | Khi Quản trị hệ thống hoặc Giám đốc khối thay đổi tài khoản; khi ai đó đặt lại mật khẩu của người khác | Mọi Chủ tịch; người bị thay đổi (khi Quản trị hệ thống làm hoặc khi đặt lại mật khẩu) |
| Thông báo nhân viên mới chờ gán vai trò | Khi tài khoản nhân viên mới được tạo | Mọi Chủ tịch |
| Lịch sử phân công KTTH, Kế toán trưởng | Mỗi lần tạo, sửa, xoá tài khoản | Xác định người chịu trách nhiệm khoá sổ, báo cáo tài chính theo giai đoạn |
| Tài khoản ở phần mềm Kế toán | Lần đầu đăng nhập phần mềm Kế toán; cập nhật 5 phút một lần và ngay khi TIMORI ONE báo có thay đổi | Phần mềm Kế toán tạo, cập nhật tài khoản với vai trò, công ty theo TIMORI ONE; không lưu mật khẩu |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Hệ thống** | |
| └ Tài khoản người dùng | Tạo, sửa, khoá, mở khoá, xoá; gán vai trò, công ty, quyền; giữ là Nhân viên; đặt lại mật khẩu; xem nhật ký |
| **Hệ thống (phần mềm Kế toán)** | |
| └ Người dùng & công ty | Cập nhật lại tài khoản; khoá riêng một người |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người tạo tài khoản, giao vai trò, khoá, xoá | Chủ tịch | – | test.chutich |
| Người phân vai trò trong công ty mình | Giám đốc | Được giao công ty của người được phân vai trò | test.giamdoc |
| Người đặt lại mật khẩu, khoá khi có sự cố | Quản trị hệ thống | – | test.it |
| Người khai nhân viên mới | Trưởng phòng HCNS | Được giao VHS; khai báo qua KTTH, Giám đốc khối duyệt (xem HOSONS) | test.truonghcns |
| Người duyệt khai báo nhân viên mới | KTTH, Giám đốc | Được giao VHS | test.ktth, test.giamdoc |
| Người được cấp tài khoản | Vai trò được giao khi test | Tạo mới trong lúc test | Tạo trong kịch bản (ví dụ test.moi1) |
| Người thuộc công ty khác VHS, để thử Giám đốc khối không thấy, không sửa được | Bất kỳ | Được giao một công ty khác VHS | test.ketoan.mpn (công ty MPN) |
| Quản trị phần mềm Kế toán | Quản trị (phần mềm Kế toán) | Tài khoản riêng của phần mềm Kế toán, không qua đăng nhập chung | Chưa có – cần tạo thêm |

**Kịch bản thử nhanh:**

1. Đăng nhập test.chutich → Hệ thống › Tài khoản người dùng → tạo tài khoản test.moi1, vai trò Kế toán viên, công ty VHS, quyền lập Thu Chi & Vay nợ; xem trước người này giữ bước duyệt nào → lưu.
2. Đăng nhập test.moi1 ở TIMORI ONE. Mong đợi: menu có Nghiệp vụ › Thu Chi & Vay nợ. Đăng nhập test.moi1 ở phần mềm Kế toán bằng cùng mật khẩu. Mong đợi: vào được với quyền Kế toán viên.
3. test.giamdoc → Tài khoản người dùng → đổi vai trò test.moi1 sang KTTH. Mong đợi: lưu được. Thử giao vai trò CFO. Mong đợi: bị chặn.
4. test.it → đặt lại mật khẩu của test.moi1. Mong đợi: test.moi1 đăng nhập chỉ mở được màn hình đổi mật khẩu cho tới khi đổi xong.
5. test.chutich khoá test.moi1. Mong đợi: test.moi1 không đăng nhập được TIMORI ONE, và không vào được phần mềm Kế toán sau tối đa 5 phút. Sau đó xoá test.moi1 (chưa có chứng từ nên xoá hẳn).
6. Thử luồng nhân viên mới: test.truonghcns → Nhân sự › Phòng ban & cấp trên → Thêm nhân viên có tài khoản đăng nhập; test.ktth, test.giamdoc duyệt ở Nhân sự › Khai báo HCNS chờ duyệt. Mong đợi: tài khoản mới vai trò Nhân viên, dấu Chờ gán vai trò; test.chutich thấy nó ở Tài khoản người dùng.
