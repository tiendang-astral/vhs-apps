## 1. Luồng hoạt động

Tạo tài khoản:
1. Chủ tịch tạo nhân viên mới hoặc hành chính nhân sự khai nhân viên mới.
2. Đi qua tuyến duyệt, đồng ý thì tự động tạo tài khoản kèm mật khẩu ngẫn nhiên. Từ chối sẽ hủy yêu cầu (Tham chiếu cập nhật nhân sự của organziation)

Đăng nhập & Đăng xuất: 
1. Đăng nhập bằng username, password.
2. Đăng nhập thành công có 2 trường hợp: lần đầu đăng nhập thì yêu cầu đổi mật khẩu, các lần sau thì truy cập hệ thống bình thường.
3. Đăng xuất cho phép chọn đăng xuất hoặc đăng xuất mọi thiết bị.

Đề xuất Quên mật khẩu, Đổi mật khẩu.

## 2. Sơ đồ trạng thái
Tài khoản: đang chờ duyệt, đang hoạt động, vô hiệu hóa (bị tài khoản khác khóa), khóa (cơ chế bảo mật), phải đổi mật khẩu.

Trạng thái việc: Đang làm việc, Nghỉ việc, Thử việc, Đang nghỉ dài ngày.

## 3. Quy tắc nghiệp vụ

- **R1** Người dùng đăng nhập được khi đủ cả bốn điều kiện:
  - Tài khoản, mật khẩu hợp lệ.
  - Tài khoản đang hoạt động: không bị khoá.
  - Tài khoản chưa nghỉ việc.
- **R2** Có rate limit cho đăng nhập, sai mật khẩu nhiều lần có cơ chế chờ.
- **R3** Tài khoản đăng nhập lần đầu thì phải đổi mật khẩu.
- **R4** Một tài khoản đăng nhập cùng lúc được trên nhiều máy (máy tính, điện thoại), không giới hạn số máy; mỗi máy một phiên riêng. Đăng nhập máy mới không làm đăng xuất máy cũ.
- **R5** Mọi phiên cũ bị thu hồi khi:
  - Người dùng bấm Đăng xuất mọi thiết bị.
  - Người dùng tự đổi mật khẩu.
  - Người khác đặt lại mật khẩu, khoá tài khoản; tài khoản trạng thái nghỉ việc;
  - Đổi công ty hoặc phòng ban, cần đăng xuất để tránh đọc dữ liệu bị cô lập.
- **R6** Tài khoản có chứng từ không xóa được.
- **R7** Tài khoản chuyển sang nghỉ việc sau ngày làm việc cuối cùng.
- **R8** Các vai trò của tài khoản:
  - Vai trò tập đoàn: Chủ tịch, CFO, Kiểm soát nội bộ, Ngân quỹ, Quản trị hệ thống, Trưởng phòng Hành chính nhân sự, Kế toán ngân sách không thuộc công ty.
  - Vai trò công ty: Giám đốc, KTTH, Kế toán trưởng, Kế toán viên, Nhân viên Hành chính nhân sự (HCNS), Nhân viên hợp đồng pháp chế, Nhân viên.