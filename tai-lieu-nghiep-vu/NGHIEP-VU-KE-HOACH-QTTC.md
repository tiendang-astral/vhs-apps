# Báo cáo nghiệp vụ TIMORI ONE (Quản trị tài chính) và kế hoạch hệ thống hoá

> **Phạm vi:** app Timori-Quan-tri-tai-chinh · **Căn cứ:** menu phần mềm và phần mô tả đầu các file nghiệp vụ trong code · **Cập nhật:** 21/12/2026

> **Cập nhật 21/12/2026:** đã viết bản nháp toàn bộ 25 nghiệp vụ, kèm 13 nghiệp vụ của phần mềm Kế toán, tổng cộng 38. Danh sách và việc cần quyết định xem ở [tai-lieu-nghiep-vu/README.md](tai-lieu-nghiep-vu/README.md). Phần dưới đây giữ nguyên như kế hoạch ban đầu.

## 1. Tổng quan

TIMORI ONE hiện có **25 nghiệp vụ** cần viết tài liệu theo [NGHIEP-VU-TEMPLATE.md](NGHIEP-VU-TEMPLATE.md). Ở đây, nghiệp vụ là phần có hồ sơ riêng, có người lập, người duyệt và trạng thái thay đổi theo từng bước. Đến nay mới có **1/25** tài liệu: Đề nghị tạm ứng / thanh toán.

Ngoài ra phần mềm có khoảng **15 màn hình tổng hợp và báo cáo**, ví dụ dashboard, sổ quỹ, "Việc chờ tôi duyệt" hay bảng xếp hạng. Các màn hình này chỉ lấy số liệu từ các nghiệp vụ, không có luồng riêng, nên không viết theo template. Chúng được nhắc trong mục "Chức năng liên quan" của nghiệp vụ cung cấp số liệu.

| Nhóm chức năng | Số nghiệp vụ | Đã có tài liệu |
| --- | --- | --- |
| A. Đề nghị | 1 | 1 |
| B. Tài chính – kế toán | 6 | 0 |
| C. Hợp đồng | 3 | 0 |
| D. Nhân sự | 6 | 0 |
| E. Công việc & Nghỉ phép | 3 | 0 |
| F. Kiểm soát & đánh giá | 2 | 0 |
| G. Quản trị công ty & hệ thống | 4 | 0 |
| **Tổng** | **25** | **1** |

## 2. Danh sách nghiệp vụ theo nhóm

### A. Đề nghị

| Mã | Nghiệp vụ | Tóm tắt | Tài liệu |
| --- | --- | --- | --- |
| PAYREQ | Đề nghị tạm ứng / thanh toán | Nhân viên lập đề nghị, duyệt theo tuyến, phần mềm tự lập phiếu chi | Đã có |

### B. Tài chính – kế toán

| Mã | Nghiệp vụ | Tóm tắt |
| --- | --- | --- |
| CHUNGTU | Chứng từ thu chi | Lập, duyệt theo tuyến, chi, ghi sổ, hậu kiểm, mở lại, huỷ. Gộp 5 phân hệ có chung luồng: Thu Chi & Vay nợ, Thanh toán đối tác, Quỹ TM & tạm ứng, Thanh toán lương, Hồ sơ vay. Điểm khác nhau ghi ở phần "Theo loại" |
| SAOKE | Đối chiếu sao kê ngân hàng | Nhập sao kê, tự khớp với sổ, xử lý tay các dòng còn lại |
| QUYAM | Thấu chi & xoá quỹ âm | Chặn ghi sổ khi số dư âm, đề nghị xử lý quỹ âm |
| HOADON | Xuất hoá đơn & thu tiền | Kế hoạch xuất hoá đơn, theo dõi hạn và tiền thu về |
| KHOANVAY | Khoản vay | Sổ khoản vay, dư nợ, lịch trả gốc lãi, cảnh báo đến hạn |
| NGUONTHANG | Kế hoạch nguồn tháng | Các công ty lập nhu cầu tiền tháng sau, cân đối nguồn trước ngày 25 |

### C. Hợp đồng

| Mã | Nghiệp vụ | Tóm tắt |
| --- | --- | --- |
| HOPDONG | Quản lý hợp đồng | Hồ sơ, lựa chọn đối tác theo giá trị, trình ký, thực hiện, thanh toán, thanh lý |
| TIENDO | Tiến độ thực hiện hợp đồng | Kế hoạch gốc, điều chỉnh có duyệt, phạt chậm tiến độ |
| SANLUONG | Kỳ sản lượng hợp đồng điện | Nhập chỉ số do điện lực báo, xác nhận, lập đề nghị xuất hoá đơn. Áp dụng cho hợp đồng mua bán điện và hợp đồng điện áp mái |

### D. Nhân sự

| Mã | Nghiệp vụ | Tóm tắt |
| --- | --- | --- |
| HOSONS | Hồ sơ nhân sự | HCNS khai báo hoặc sửa hồ sơ, Trưởng phòng HCNS duyệt |
| BANGLUONG | Bảng lương | HCNS lập, các cấp duyệt, chuyển sang chi lương |
| BHXH | Thang lương & mức đóng BHXH | Thang bậc toàn Group, mức đóng theo vị trí, ngoại lệ phải ghi lý do |
| DIEUCHUYEN | Điều chuyển công ty | Chuyển nhân sự sang công ty khác trong Group, theo ngày hiệu lực |
| NGHIVIEC | Nghỉ việc & bàn giao | Đơn nghỉ, bàn giao, thu hồi thiết bị, chốt công nợ, Giám đốc duyệt |
| THIETBI | Kho thiết bị | Cấp phát, mượn, thuê thiết bị. Phiếu thuê đồng thời là đề nghị thanh toán |

### E. Công việc & Nghỉ phép

| Mã | Nghiệp vụ | Tóm tắt |
| --- | --- | --- |
| NVTHANG | Nhiệm vụ tháng | Đăng ký, duyệt, ghi kết quả, cấp trên chấm và chốt điểm |
| GIAOVIEC | Giao việc | Cấp trên giao việc có hạn, người nhận báo xong, người giao xác nhận |
| NGHIPHEP | Nghỉ phép | Đơn nghỉ, cấp trên trực tiếp duyệt, tính quỹ phép năm |

### F. Kiểm soát & đánh giá

| Mã | Nghiệp vụ | Tóm tắt |
| --- | --- | --- |
| KTKETOAN | Kiểm tra kế toán hằng tuần | Sáng thứ Sáu tự lấy kết quả kiểm tra từ phần mềm kế toán, có chạy bù |
| HIEUQUA | Đánh giá hiệu quả & dấu hiệu né lỗi | Tính điểm lỗi, chia trách nhiệm, Chủ tịch xác nhận dấu hiệu né lỗi |

### G. Quản trị công ty & hệ thống

| Mã | Nghiệp vụ | Tóm tắt |
| --- | --- | --- |
| KHAIBAO | Duyệt khai báo | Công ty mới, tài khoản ngân hàng hoặc quỹ mới, đổi số tài khoản |
| PHAPLY | Hồ sơ pháp lý công ty | Thông tin đăng ký kinh doanh, hồ sơ gốc, nghĩa vụ hồ sơ |
| TAMNGUNG | Tạm ngừng kinh doanh | Đề nghị tạm ngừng có thời hạn, theo dõi ngày hết hạn |
| TAIKHOAN | Tài khoản & phân quyền | Chủ tịch tạo, sửa, khoá tài khoản; giao vai trò và công ty |

### Màn hình tổng hợp, không viết theo template

- **Theo dõi duyệt:** Việc chờ tôi duyệt, Đề nghị của tôi đang ở đâu, Theo dõi luồng duyệt, Chứng từ chờ tôi xử lý.
- **Báo cáo tài chính:** Dashboard, sổ chi tiết và tổng hợp theo ngày, theo tháng.
- **Báo cáo hợp đồng:** Dashboard hợp đồng theo năm và cách phân bổ giá trị theo năm. Quy tắc phân bổ ghi vào tài liệu HOPDONG.
- **Báo cáo nhân sự:** Điều hành nhân sự, Đánh giá cuối năm, Bảng xếp hạng, Hiệu suất. Các màn hình này lấy số từ NVTHANG.
- **Hệ thống:** Thông báo email / Zalo, Hỗ trợ & hỏi đáp, Hướng dẫn sử dụng, Dữ liệu khai báo, Nhật ký lỗi hệ thống.

## 3. Kế hoạch hệ thống hoá

Thứ tự viết đi theo dòng tiền: nghiệp vụ nào trực tiếp làm tiền ra, tiền vào thì viết trước.

| Đợt | Nghiệp vụ | Số tài liệu | Lý do |
| --- | --- | --- | --- |
| 1 | CHUNGTU, HOPDONG, BANGLUONG, SAOKE | 4 | Luồng chính của tiền ra, tiền vào; nhiều nghiệp vụ khác dựa vào đây |
| 2 | QUYAM, HOADON, KHOANVAY, NGUONTHANG, TIENDO, SANLUONG | 6 | Phần còn lại của tài chính và hợp đồng |
| 3 | HOSONS, BHXH, DIEUCHUYEN, NGHIVIEC, THIETBI | 5 | Nhân sự; liên quan đến lương và công nợ |
| 4 | NVTHANG, GIAOVIEC, NGHIPHEP, KTKETOAN, HIEUQUA, KHAIBAO, PHAPLY, TAMNGUNG, TAIKHOAN | 9 | Công việc, kiểm soát và quản trị |

**Cách làm cho mỗi tài liệu:**

1. Agent đọc code và viết bản nháp theo template, ghi rõ những chỗ phần mềm chưa làm đúng.
2. Người phụ trách nghiệp vụ đọc bản nháp và góp ý theo mã quy tắc, ví dụ "sửa R5".
3. Chốt tài liệu và lưu vào `Timori-Quan-tri-tai-chinh/docs/nghiep-vu/<MÃ>-<ten>.md`.
4. Từ đó, mỗi khi nghiệp vụ thay đổi thì cập nhật tài liệu trước, rồi mới sửa code.

**Cần quyết định trước khi bắt đầu:**

- **Ai duyệt tài liệu ở từng nhóm.** Đề xuất: Kế toán trưởng duyệt nhóm tài chính, Trưởng phòng HCNS duyệt nhóm nhân sự, Quản lý hợp đồng duyệt nhóm hợp đồng.
- **Hồ sơ vay có tách khỏi CHUNGTU không.** Hồ sơ vay do Kế toán ngân sách lập và Chủ tịch duyệt. Nếu tuyến duyệt khác hẳn bốn phân hệ còn lại thì tách thành tài liệu riêng.
