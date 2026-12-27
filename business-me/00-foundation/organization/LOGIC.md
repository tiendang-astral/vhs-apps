## 1. Luồng hoạt động

Tạo lần đầu:
1. Quản trị hệ thống tạo tập đoàn kèm tài khoản chủ tịch gắn với tập đoàn
2. Chủ tịch khai công ty, phòng ban, phòng trực thuộc.
3. Chủ tịch có thể tạo tài khoản hành chính nhân sự để khai nhân sự: Giám đốc, phó giám đốc, trưởng phòng, nhân viên hoặc tự khai. Nếu tự khai thì khi xác nhận sẽ cập nhật thẳng, còn hành chính nhân sự khai sẽ do chủ tịch duyệt. Đồng ý thì cập nhật, từ chối thì sẽ trả về cho hành chính nhân sự sửa hoặc hủy bỏ.
4. Sau khi cập nhật cơ cấu nhân sự, sẽ tự tạo các cấp nhân sự theo R2 để phục vụ cho luồng duyệt.

Cập nhật cơ cấu tổ chức:
1. Chủ tịch khai thêm hoặc sửa, xóa công ty.
2. Xác nhận sẽ cập nhật thẳng.

Cập nhật nhân sự:
1. Hành chính nhân sự khai thêm nhân sự.
2. Đi qua luồng: nhân viên khai -> trưởng phòng hành chính nhân sự -> Giám đốc công ty -> Chủ tịch (optional). Đồng ý thì cập nhật, từ chối sẽ hủy yêu cầu.
3. Sau khi cập nhật nhân sự, sẽ cập nhật cấp nhân sự để phục vụ cho luồng duyệt.

## 2. Sơ đồ trạng thái
Công ty: Nháp, Đang Hoạt Động, Ngừng hoạt động
Phòng ban: Nháp, Đang hoạt động, Ngừng hoạt động

## 3. Quy tắc nghiệp vụ

- **R1** Cơ cấu có 4 cấp: Tập đoàn → Công ty → Phòng ban → Nhân sự.
  - Một phòng ban có thể trực thuộc phòng ban khác cùng công ty (phòng con).
  - Một công ty luôn phải có ít nhất 1 giám đốc, một phòng ban luôn phải có ít nhất 1 trưởng phòng, phòng trực thuộc (phòng con) có thể không có trưởng phòng. Nếu 1 công ty và các phòng ban của công ty đó chưa thỏa mãn điều kiện thì không thể đi vào hoạt động (trạng thái Đang hoạt động).
  - Một công ty chỉ có một KTTH và một Kế toán trưởng đang hoạt động.
- **R2** Cấp trên trực tiếp của một người lấy theo thứ tự sau:
  - Người được Chủ tịch chỉ định riêng.
  - Không có thì đối với nhân viên thì là trưởng phòng, đối với trưởng phòng là giám đốc, đối với giám đốc là chủ tịch.
  - Nếu nhân viên ở phòng ban không có trưởng phòng thì lấy trưởng phòng của phòng cấp trên.
  - Người đã nghỉ việc, bị khoá thì bỏ qua, lấy người kế tiếp.
- **R3** Chỉ xoá được phòng ban không còn phòng con và không còn nhân viên. Chỉ xóa được công ty không còn phòng ban và nhân viên.
- **R4** Các vai trò:
  - Vai trò tập đoàn: Chủ tịch, CFO, Kiểm soát nội bộ, Ngân quỹ, Quản trị hệ thống, Trưởng phòng Hành chính nhân sự, Kế toán ngân sách không thuộc công ty.
  - Vai trò công ty: Giám đốc, KTTH, Kế toán trưởng, Kế toán viên, Nhân viên Hành chính nhân sự (HCNS), Nhân viên hợp đồng pháp chế, Nhân viên.
  **R5** Giám đốc chỉ có thể xem và thao tác ở công ty mình, trường phòng chỉ có thể xem và thao tác ở công ty và phòng ban mình.
## 4. Edge case

- **E1** Đổi cấp trên, Cấp trên bị khóa trong lúc có đơn đang chờ:
  - Không cho phép đổi khi mà có đơn đang chờ. Phải yêu cầu người đó duyệt hết trước hoặt gán lại cho người khác cùng cấp để duyệt. Ví dụ trưởng phòng thì gán cho trưởng phòng khác trong công ty, giám đốc thì gán giám đốc khác trong công ty.
- **E2** Trưởng phòng cấp trên được xếp vào phòng con → Không cho phép chọn, lọc ra.