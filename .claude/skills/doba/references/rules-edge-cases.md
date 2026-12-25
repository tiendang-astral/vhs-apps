# Quy tắc nghiệp vụ (mục 3), Edge case (mục 4), Đề xuất

Cả hai mục không lặp lại luồng ở mục 1, trạng thái ở mục 2.

Các ví dụ (VD) dưới đây chỉ minh hoạ cách viết, số liệu là giả định. Không chép vào tài liệu; quy tắc thật lấy từ code và văn bản căn cứ.

## 3. Quy tắc nghiệp vụ

Chỉ gồm các nhóm ý sau. Không cần đủ, không ghi tên nhóm; dùng làm chỉ dẫn để không bỏ sót:

- Công thức tính toán, cách xác định giá trị.
  - VD: Số ngày phép năm = 12 ngày + 1 ngày cho mỗi đủ 5 năm làm việc.
  - VD: Số tiền thanh toán = tổng các khoản chi − số đã tạm ứng; âm thì người lập phải hoàn lại phần chênh.
- Giới hạn và điều kiện nghiệp vụ.
  - VD: Mỗi lần tạm ứng tối đa 50 triệu đồng; còn khoản tạm ứng chưa quyết toán quá 30 ngày thì không được tạm ứng tiếp.
  - VD: Đơn nghỉ phép phải gửi trước ngày nghỉ ít nhất 1 ngày làm việc, trừ nghỉ ốm.
- Quyền hạn và phạm vi thao tác: ai được làm gì, ở trạng thái nào, xem được gì. Nhiều vai trò thì dùng bảng nhỏ (Vai trò | Được làm | Được xem).
  - VD: Người lập chỉ sửa, xoá được đề nghị khi còn ở Nháp hoặc bị Trả lại.
  - VD: Trưởng phòng xem được việc của nhân viên phòng mình, không xem được việc của phòng khác.
- Điều kiện quyết định kết quả.
  - VD: Đề nghị từ 50 triệu đồng trở lên phải qua Giám đốc duyệt; dưới 50 triệu Trưởng phòng duyệt là xong.
  - VD: Việc được giao coi là trễ hạn khi quá hạn chót mà chưa được người giao xác nhận hoàn thành.
- Quy tắc liên kết, phụ thuộc dữ liệu.
  - VD: Đề nghị thanh toán theo hợp đồng phải chọn hợp đồng đang hiệu lực; tổng đã thanh toán không vượt giá trị hợp đồng.
  - VD: Hoá đơn chỉ được xuất khi chứng từ thu tương ứng đã được duyệt.
- Chính sách nghiệp vụ đặc thù.
  - VD: Chủ tịch được duyệt thay mọi cấp; mỗi lần duyệt thay phải ghi lý do.
  - VD: Kỳ kế toán đã chốt thì không được thêm, sửa chứng từ của kỳ đó.

Cách viết:

- Câu khẳng định, kiểm chứng được. Các ý cùng chủ đề gom thành một R, tách gạch con.
- Tốt: "**R1** Người lập không tự duyệt đề nghị của mình."
- Tốt: "**R2** Đề nghị từ 50 triệu đồng trở lên phải qua Giám đốc duyệt."
- Chưa tốt: "**R2** Đề nghị lớn cần cấp cao duyệt." (không rõ ngưỡng, không rõ ai)
- Từ cần giải thích thì giải thích ngắn ngay trong quy tắc dùng nó.

## 4. Edge case

Chỉ gồm các nhóm ý sau. Không cần đủ; dùng làm chỉ dẫn để rà:

- Dữ liệu thiếu, sai định dạng, vượt giới hạn.
  - VD: Đính kèm tệp 20 MB (giới hạn 15 MB) → không nhận tệp, báo dung lượng tối đa.
  - VD: Tệp đuôi .pdf nhưng thực chất là tệp chạy được → từ chối tệp.
- Giá trị tại ngưỡng tối thiểu, tối đa.
  - VD: Đề nghị đúng 50.000.000 đồng → phải qua Giám đốc (ngưỡng tính "từ 50 triệu trở lên").
  - VD: Xin nghỉ còn đúng 0 ngày phép → chuyển thành nghỉ không lương, không chặn đơn.
- Dữ liệu hoặc thao tác trùng lặp.
  - VD: Bấm Gửi duyệt hai lần liên tiếp → chỉ tạo một lượt duyệt.
  - VD: Nhập hoá đơn đầu vào đã có (cùng mã số thuế, ký hiệu, số) → báo trùng, không lưu.
- Nhiều người thao tác đồng thời.
  - VD: Hai người duyệt cùng mở một đề nghị, một người Đồng ý, người kia Trả lại sau đó → thao tác sau bị từ chối, báo đề nghị đã được xử lý.
- Dữ liệu liên quan không tồn tại hoặc không còn hợp lệ (bị xoá, ngừng dùng, người nghỉ việc...).
  - VD: Người duyệt nghỉ việc khi đề nghị đang chờ → đề nghị chuyển cho người thay thế theo cơ cấu tổ chức.
  - VD: Hợp đồng bị thanh lý khi đề nghị thanh toán theo hợp đồng đó đang chờ duyệt → không duyệt được, trả về người lập.
- Thao tác khi không có quyền, sai trạng thái, hoặc biểu mẫu vừa bị người khác đổi.
  - VD: Người lập sửa đề nghị đã Đã duyệt → không cho sửa.
  - VD: Người duyệt mở đề nghị, trong lúc đó người lập rút lại → khi bấm Đồng ý thì báo đề nghị đã thay đổi, tải lại.
- Phần mềm liên kết lỗi, không phản hồi, mất kết nối giữa chừng.
  - VD: Đẩy hoá đơn sang EasyInvoice không phản hồi → hoá đơn giữ ở Chờ xuất, cho đẩy lại; không tạo hoá đơn thứ hai.
  - VD: Phần mềm Kế toán không hỏi được TIMORI ONE khi đăng nhập → từ chối đăng nhập, không cho vào bằng thông tin cũ.

Cách viết: "**E1** Tình huống → kết quả."

## Đề xuất

Đặt ở cuối mục 3, 4 hoặc 5, chỉ khi có:

```markdown
**Đề xuất**

- **D1** *Chưa đúng* — R3: hiện phần mềm [đang làm gì]; cần [làm gì].
- **D2** *Bổ sung* — [quy tắc hoặc edge case nên có]. Lý do: [rủi ro nếu thiếu].
```

- *Chưa đúng*: trỏ tới R/E bị vi phạm. Quy tắc trong thân mục vẫn ghi điều đúng nghiệp vụ.
- *Bổ sung*: từ các nhóm ý ở trên mà nghiệp vụ chưa trả lời, ưu tiên chỗ có rủi ro tiền, pháp lý, dữ liệu.
- Mỗi đề xuất một dòng, đủ để BA quyết định và engineer làm được.
- Đề xuất được duyệt thì chuyển thành R/E và xoá dòng D.
