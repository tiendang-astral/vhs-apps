# Tài khoản test dùng chung

> **Chỉ dùng ở máy local** (TIMORI ONE: http://localhost:10082 · Kế toán: http://localhost:10086). Không tạo các tài khoản này trên bản test hay bản thật. · **Tạo lúc:** 22/12/2026

**Mật khẩu chung:** `Test@2026`

Tất cả tài khoản thuộc công ty **VHS** (nhóm GROUP VHS), trừ những vai trò làm việc toàn tập đoàn. Có 3 phòng ban test, mỗi phòng có trưởng phòng; cả ba trưởng phòng báo cáo cho Giám đốc khối. Nhờ vậy các luồng duyệt nhiều cấp chạy được trọn vẹn: nhân viên, rồi trưởng phòng, rồi Giám đốc khối, rồi Chủ tịch.

## Danh sách

| Tài khoản | Vai trò | Phòng ban | Cấp trên trực tiếp | Phần mềm Kế toán | Mã vai trò |
| --- | --- | --- | --- | --- | --- |
| test.chutich | Chủ tịch | – | – | Chỉ xem | `chairman` |
| test.cfo | Giám đốc tài chính (CFO) | – | Chủ tịch | Chỉ xem | `cfo` |
| test.ksnb | Kiểm soát nội bộ | – | Chủ tịch | Chỉ xem | `auditor` |
| test.giamdoc | Giám đốc khối VHS | – | Chủ tịch | Không | `director` |
| test.kttruong | Kế toán trưởng nhóm | Tài chính – Kế toán (trưởng phòng) | test.giamdoc | Kế toán trưởng | `group_chief` |
| test.ktth | KTTH – Phụ trách kế toán | Tài chính – Kế toán | test.kttruong | Kế toán trưởng | `chief_accountant` |
| test.ketoan | Kế toán viên, có đủ 7 quyền lập | Tài chính – Kế toán | test.kttruong | Kế toán viên | `staff` |
| test.nganquy | Ngân quỹ – Thanh toán | Tài chính – Kế toán | test.kttruong | Không | `treasury` |
| test.ktngansach | Kế toán ngân sách – vay vốn | Tài chính – Kế toán | test.kttruong | Chỉ xem | `budget` |
| test.truonghcns | Trưởng phòng HCNS | Hành chính nhân sự (trưởng phòng) | test.giamdoc | HCNS | `hr_head` |
| test.hcns | Nhân viên HCNS, được giao VHS và DP | Hành chính nhân sự | test.truonghcns | HCNS | `hr` |
| test.phapche | Pháp chế | Hành chính nhân sự | test.truonghcns | Không | `legal` |
| test.qlhd | Quản lý hợp đồng | Kinh doanh | test.truongbp | Không | `contract_mgr` |
| test.phutrachhd | Phụ trách hợp đồng | Kinh doanh | test.truongbp | Không | `executor` |
| test.truongbp | Trưởng phòng Kinh doanh (vai trò Nhân viên) | Kinh doanh (trưởng phòng) | test.giamdoc | Không | `employee` |
| test.nhanvien | Nhân viên A | Kinh doanh | test.truongbp | Không | `employee` |
| test.nhanvien2 | Nhân viên B, dùng làm người nhận việc, nhận bàn giao, đồng nghiệp | Kinh doanh | test.truongbp | Không | `employee` |
| test.it | Quản trị hệ thống | – | – | Không | `admin` |

**Tài khoản cho tình huống đặc biệt** (thêm 22/12/2026):

| Tài khoản | Vai trò | Công ty, phòng ban | Cấp trên trực tiếp | Dùng để thử | Mã vai trò |
| --- | --- | --- | --- | --- | --- |
| test.thuviec | Nhân viên đang thử việc, vào làm 15/12/2026, hết thử việc 15/02/2027 | VHS, Kinh doanh | test.truongbp | Xin phép năm khi đang thử việc; vào làm giữa tháng | `employee` |
| test.khongcaptren | Nhân viên chưa có cấp trên | VHS, không thuộc phòng ban nào | (Chủ tịch) | Người chưa khai cấp trên: việc duyệt chuyển lên Chủ tịch | `employee` |
| test.giamdoc.dp | Giám đốc công ty DP | DP | Chủ tịch | Điều chuyển sang công ty khác: bước Giám đốc công ty mới | `director` |
| test.ketoan.dp | Kế toán viên DP, có đủ 7 quyền lập | DP (không có KTTH, Kế toán trưởng nhóm) | – | Công ty thiếu KTTH và Kế toán trưởng nhóm: CFO duyệt thay | `staff` |
| test.ketoan.mpn | Kế toán viên MPN, có đủ 7 quyền lập | MPN (không có Kế toán trưởng nhóm, chưa giao Giám đốc) | – | Tuyến rút gọn; người thuộc công ty khác VHS | `staff` |
| test.ktth.mpn | KTTH MPN | MPN | – | Tuyến rút gọn ở công ty thiếu Kế toán trưởng nhóm | `chief_accountant` |

**Chưa tạo được, vì lý do sau:**
- *Hai Giám đốc cùng một công ty* (NVTHANG E6): giao thêm một Giám đốc cho VHS sẽ đổi tuyến duyệt của mọi kịch bản khác trên VHS. Chỉ tạo khi cần thử riêng tình huống này.
- *Kế toán trưởng nhóm thứ hai cho VHS* (CHOTBCTC): phần mềm chỉ cho mỗi công ty một Kế toán trưởng nhóm.
- *Quản trị riêng của phần mềm Kế toán* (TAIKHOAN): tài khoản này tạo ở trang cài đặt của phần mềm Kế toán, không qua TIMORI ONE.
- *Tài khoản EasyInvoice* (XUATHD): tài khoản này do SoftDreams cấp, không tạo được ở local.

Bảy quyền lập của test.ketoan:
- Thu Chi & Vay nợ
- Thanh toán đối tác
- Quỹ TM & tạm ứng
- Thanh toán lương
- Kiểm tra bảng lương
- Hồ sơ vay
- Đối chiếu sao kê

## Lưu ý khi test

- **Có hai Chủ tịch:** tài khoản `chairman` có sẵn và test.chutich. Việc chuyển lên Chủ tịch sẽ hiện ở cả hai tài khoản.
- **Ngày vào làm của mọi người là 02/01/2025, hết thử việc 01/03/2025.** Vì vậy ai cũng đã có phép năm và không ai đang thử việc. Muốn test trường hợp thử việc thì sửa hồ sơ của test.nhanvien2.
- **Tạo lại hoặc đặt lại mật khẩu**, chạy từ thư mục vhs-app: `docker exec -i timori_qttc_app python - < tai-lieu-nghiep-vu/tao-tai-khoan-test.py`. Chạy lại nhiều lần không sao: tài khoản đã có thì giữ nguyên, chỉ đặt lại mật khẩu.
- **Phần mềm Kế toán:** đăng nhập bằng cùng tài khoản và mật khẩu. Phần mềm tự tạo tài khoản ở lần đăng nhập đầu, theo quyền ghi trong cột "Phần mềm Kế toán".
- **Ngưỡng N và số liệu khác:** bộ tài khoản này chỉ tạo người và phòng ban. Hợp đồng, chứng từ, khoản vay… phải tự tạo trong lúc test.
