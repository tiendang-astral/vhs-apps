# Kế hoạch rà soát tài liệu nghiệp vụ

> **Phạm vi:** 40 tài liệu trong thư mục này · **Bắt đầu:** 22/12/2026 · **Cập nhật:** 22/12/2026

Các nhóm được rà theo thứ tự phụ thuộc: nhóm cung cấp dữ liệu rà trước, nhóm dùng dữ liệu đó rà sau. Nhờ vậy, khi đến lượt một nhóm, phần nó lấy từ nhóm trước đã được chốt. Vòng đầu tiên bắt buộc là Công việc & Nghỉ phép.

**Cách rà từng tài liệu:**

1. Đăng nhập local bằng tài khoản test ([TAI-KHOAN-TEST.md](TAI-KHOAN-TEST.md)), chạy theo "Kịch bản thử nhanh" ở mục 7 của tài liệu.
2. Claude tóm tắt quy tắc (R) và các chỗ ⚠ của tài liệu.
3. Người rà xác nhận hoặc sửa, ghi theo mã, ví dụ "NGHIPHEP sửa R3".
4. Cập nhật tài liệu và đánh dấu ✓ trong bảng dưới.
5. Chỗ ⚠ cần sửa phần mềm được ghi vào mục "Việc sửa phần mềm" ở cuối file; không sửa code trong lúc rà.

## Thứ tự rà

| Vòng | Nhóm | Tài liệu, theo thứ tự | Vì sao đứng ở đây | Người rà | Xong |
| --- | --- | --- | --- | --- | --- |
| 0 | 00. Nền tảng (đọc trước, chốt cùng vòng 1) | Cơ cấu tổ chức → Đăng nhập → Tài khoản & phân quyền | Mọi nhóm dẫn chiếu tới: ai là cấp trên của ai, ai thuộc công ty nào, ai đăng nhập được gì | Chủ tịch, Trưởng phòng HCNS | ☐ |
| 1 | 05. Công việc & Nghỉ phép | Nghỉ phép → Giao việc → Nhiệm vụ tháng | Ai cũng dùng, dễ kiểm chứng. Nhóm này chốt "ai là cấp trên của ai", điều mọi luồng duyệt sau đều dùng | Trưởng phòng HCNS, một trưởng bộ phận | ☐ |
| 2 | 04. Nhân sự | Hồ sơ nhân sự → BHXH → Bảng lương → Điều chuyển → Nghỉ việc → Kho thiết bị | Ngày nghỉ đã duyệt đi vào bảng lương. Hồ sơ nhân sự là gốc của tài khoản, của lương và của việc nghỉ việc | Trưởng phòng HCNS, kế toán lương | ☐ |
| 3 | 07. Quản trị công ty & hệ thống | Duyệt khai báo → Hồ sơ pháp lý → Tạm ngừng kinh doanh | Công ty và tài khoản ngân hàng là nền của mọi chứng từ | Chủ tịch, Kế toán trưởng | ☐ |
| 4 | 01. Đề nghị | Đề nghị tạm ứng / thanh toán | Cửa vào của dòng tiền ra. Tuyến duyệt dựa trên vòng 1 và vòng 3 | Kế toán trưởng, một Giám đốc khối | ☐ |
| 5 | 02. Tài chính | Chứng từ thu chi → Đối chiếu sao kê → Thấu chi & quỹ âm → Khoản vay → Xuất hoá đơn & thu tiền → Kế hoạch nguồn tháng | Nhận phiếu chi từ vòng 4. Kế hoạch nguồn tháng tổng hợp mọi phần trước nên rà cuối nhóm | CFO, Kế toán trưởng, Ngân quỹ | ☐ |
| 6 | 03. Hợp đồng | Quản lý hợp đồng → Tiến độ → Kỳ sản lượng điện | Thanh toán theo hợp đồng đi qua đề nghị và chứng từ đã chốt ở vòng 4 và 5 | Quản lý hợp đồng, Pháp chế | ☐ |
| 7 | 08. Kế toán | Hệ thống tài khoản → Số dư ban đầu → Chứng từ kế toán → TSCĐ → Kho → Giá thành → Dự phòng → Hợp đồng kế toán → Chốt BCTC | Nhận chứng từ đã ghi sổ từ TIMORI ONE. Thứ tự trong nhóm theo chu trình kế toán: danh mục, đầu kỳ, phát sinh, cuối kỳ, chốt | Kế toán trưởng | ☐ |
| 8 | 09. Hoá đơn & thuế | Quét hoá đơn → Kiểm soát chéo → Đẩy hoá đơn nháp → Tờ khai thuế | Tờ khai lấy số từ sổ sách, hoá đơn và bảng lương | Kế toán trưởng, KTTH | ☐ |
| 9 | 06. Kiểm soát & đánh giá | Kiểm tra kế toán hằng tuần → Đánh giá hiệu quả | Chấm điểm trên số liệu của tất cả các nhóm, nên rà cuối cùng | Chủ tịch, KSNB | ☐ |

## Việc cần quyết định trong lúc rà

| Vòng | Việc | Quyết định |
| --- | --- | --- |
| 1 | Có viết tài liệu riêng cho **Phòng ban & cấp trên** không (mọi tuyến duyệt dựa vào nó) | |
| 1 | **Đánh giá xếp loại cuối năm** có cần bước duyệt riêng, tách khỏi Nhiệm vụ tháng không | |
| 2 | Tách **Kho thiết bị** thành cấp phát và kho & thanh lý | |
| 3 | Viết thêm tài liệu **sửa thông tin đối tác / đề nghị khai báo nhà cung cấp** | |
| 5 | Chuyển **Hồ sơ vay** từ Chứng từ thu chi sang Khoản vay | |
| 5 | Tách **xử lý bổ sung hàng / đầu vào** khỏi Xuất hoá đơn & thu tiền | |
| 5 | Chuyển **cảnh báo hoá đơn rủi ro** từ Kiểm tra kế toán sang Chứng từ thu chi hoặc Kiểm soát chéo | |
| 6 | Tách **đề nghị thanh toán theo hợp đồng, phụ lục, đính chính** khỏi Quản lý hợp đồng | |
| 7 | Tách **nhập danh mục từ Excel** khỏi Hàng tồn kho | |
| 7 | Kế toán trưởng xác nhận: bất động sản đầu tư chờ tăng giá có trích khấu hao không (TSCD E8); "Kế toán trưởng nhóm" có được duyệt BCTC không | |

## Việc sửa phần mềm

Ghi lại các chỗ ⚠ mà người rà xác nhận cần sửa, theo thứ tự phát hiện.

| Tài liệu | Mã | Việc cần sửa | Mức độ |
| --- | --- | --- | --- |
| | | | |

## Nhật ký thay đổi

| Ngày | Tài liệu | Thay đổi | R/E trước → sau |
| --- | --- | --- | --- |
| 22/12/2026 | Template + 38 tài liệu | Chuyển sang mẫu mới theo GIAOVIEC: bỏ Loại tài liệu, Ký hiệu, Yêu cầu kỹ thuật, Thuật ngữ, Chức năng liên quan; mục 6 thành Trang chức năng; đơn con tách mục 2.x; Tài khoản kiểm thử thành mục 7 | – |
| 22/12/2026 | 00-nen-tang (mới) | Lập nhóm nền tảng: TOCHUC (mới), DANGNHAP (mới), TAIKHOAN (chuyển từ 07). 8 tài liệu dẫn chiếu TOCHUC thay vì chép lại định nghĩa cấp trên | – |
| 22/12/2026 | GIAOVIEC | Rút gọn mục 4; mục 2 tách 2.2 Đề nghị gia hạn, 2.3 Đề nghị dừng; bỏ bảng Các trường hợp | 15/18 → 12/11 |
| 22/12/2026 | NGHIPHEP | Vẽ lại sơ đồ trạng thái (tách Chờ trưởng bộ phận / Chờ Giám đốc); rút gọn mục 4; "ghi thay" → "xin nghỉ phép hộ"; R2 dẫn chiếu TOCHUC | 11/15 → 11/5 |
| 22/12/2026 | NVTHANG | Rút gọn mục 4; thêm trang Hiệu suất (mục 6, Output); thêm ⚠ E3 (cấp trên xóa nhiệm vụ đã duyệt không ghi lịch sử), ⚠ E5 (chấm khi bản chưa duyệt) | 11/14 → 11/5 |
| 22/12/2026 | TOCHUC | Rút gọn mục 4 (bảng ai khai báo chuyển về Phân quyền) | 10/7 → 9/2 |
| 22/12/2026 | DANGNHAP | Rút gọn mục 4 (sai mật khẩu gộp thành R2) | 8/7 → 9/2 |
| 22/12/2026 | TAIKHOAN | Rút phần đăng nhập sang DANGNHAP; rút gọn mục 4 | 6/6 → 6/2 (sau khi rút sang DANGNHAP) |
