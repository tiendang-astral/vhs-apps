## 1. Luồng hoạt động

1. Cấp trên hoặc nhân viên tự tạo đầu việc.
2. Nhân viên bấm nhận việc nếu là cấp trên giao. Nếu tự tạo thì không cần. Nhân viên có thể từ chối kèm lí do.
3. Thực hiện, cập nhật tiến độ, trao đổi, đính kèm tệp.
4. Nhân viên có thể xin gia hạn, đề nghị dừng, đề nghị hủy và báo xong. (Đề nghị dừng khi mà đầu việc này nhân viên thực hiện tới 1 mức độ nào đó và cần người khác xử lý công đoạn sau thì sẽ dừng, đề nghị hủy là khi cần hủy đầu việc này)
5. Cấp trên (người giao) duyệt:
 - Xin gia hạn cấp trên đồng ý thì cập nhật hạn mới, từ chối thì giữ hạn cũ
 - Đề nghị dừng cấp trên đồng ý thì cập nhật trạng thái việc kèm đánh giá, và chọn người tiếp tục thực hiện. Không đồng ý thì vẫn như cũ. Việc đó sẽ được chuyển sang người tiếp tục thực hiện với trạng thái Đã giao.
 - Báo xong cấp trên đồng ý thì cập nhật trạng thái việc kèm đánh giá. Không đồng ý thì cập nhật sang trạng thái bị trả lại và kèm đánh giá.
 - Đề nghị hủy không cần cấp trên duyệt, chỉ cần ghi lí do.
 6. NGười giao có thể xác nhận hoàn thành kèm đánh giá.

## 2. Sơ đồ trạng thái

Trạng thái việc: Đã giao (Sau khi cấp trên tạo), Từ chối nhận, Đang thực hiện, Đã dừng, Đã hủy, Bị trả lại, Báo xong, Hoàn thành, Quá hạn.
Đề nghị gia hạn: Đã gửi, Đồng ý, Từ chối
Đề nghị dừng: Đã gửi, Đồng ý, Từ chối.

## 3. Quy tắc nghiệp vụ

- **R1** Chỉ giao việc và chọn người phối hợp trong phạm vi sau. Ai cũng tự tạo được việc cho mình.

  | Người giao | Giao việc cho | Chọn phối hợp |
  |---|---|---|
  | Chủ tịch | Mọi người | Mọi người |
  | Giám đốc | Nhân viên công ty mình phụ trách | Nhân viên công ty mình phụ trách |
  | Trưởng phòng | Nhân viên phòng ban mình phụ trách | Nhân viên phòng ban mình phụ trách |
  | Nhân viên | Nhân viên trong phòng ban | Nhân viên trong phòng ban |

- **R2** Việc được giao sau 24h chưa được nhận hoặc từ chối nhận sẽ tự chuyển sang Đang thực hiện.
- **R3** Người nhận có thể tạo việc con từ việc chính và giao cho người khác trong phạm vi. Việc con có các thao tác như việc chính: báo xong, hủy, dừng, gia hạn. Việc con không thể có việc con. Việc con không thể gia hạn sau ngày hết hạn việc cha.
- **R4** Tiến độ:
  - Người nhận ghi tiến độ từ 0 đến 99%; báo xong thì thành 100%.
  - Việc cha không thể báo xong khi tất cả việc con chưa hoàn thành, không tính việc con đã dừng hoặc hủy.
- **R5** Mỗi việc chỉ có 1 đề nghị gia hạn hoặc 1 đề nghị dừng hoặc 1 đề nghị báo xong tại 1 thời điểm. Gia hạn phải là ngày sau hạn cũ và sau hôm nay.
- **R6** Mọi việc phải có hạn hoàn thành, không trước hôm nay. Khi sửa không được thay đổi hạn hoàn thành.
- **R7** Mỗi lần thay đổi, ghi lại lịch sử ai đổi, lúc nào.


## 4. Edge case

- **E1** Người nhận không làm → Quá hạn, việc chuyển về trạng thái quá hạn
- **E2** Người nhận nghỉ việc → mọi việc đang làm của họ chuyển cho cấp trên của người đó; giữ tiến độ và mọi thứ.
- **E3** Người giao nghỉ việc → việc họ đã giao chuyển cho cấp trên trực tiếp của họ theo dõi tiếp.
- **E4** Quá 2 ngày làm việc mà việc không được cập nhật (trạng thái, tiến độ, trao đổi, tệp, đề nghị gia hạn, dừng, báo xong, trạng thái ở việc con nếu có) → việc đứng yên, nhắc người nhận và báo người giao.
- **E5** Việc ưu tiên Cao còn 1 ngày tới hạn mà tiến độ dưới 50% → báo người giao có nguy cơ trễ.
- **E6** Người giao xác nhận đúng lúc người nhận báo xong lại → chỉ xác nhận 1 thao tác, người còn lại sẽ phản hồi yêu cầu thử lại và refresh.