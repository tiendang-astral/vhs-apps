## 1. Luồng hoạt động
1. Nhân viên lập kế hoạch tháng và gửi (các đầu việc mục A). Sau khi gửi có thể bổ sung việc vào kế hoạch tháng.
2. Cấp trên duyệt, bổ sung thêm các đầu việc nếu có (các đầu việc mục B). Quá trình gửi và duyệt diễn ra trong n ngày.
3. Nhân viên thực hiện theo kế hoạch, cập nhật tiến độ. Các đầu việc phát sinh từ assignment sẽ được cập nhật vào mục C kế hoạch tháng
4. Cuối tháng, cấp trên chấm điểm các đầu việc trong kế hoạch tháng gồm A và B. C đã có cơ chế chấm điểm riêng.
5. Nhân viên xem điểm và có thể khiếu nại. Cấp trên nhận yêu cầu khiếu nại và thực hiện chấm lại. Nếu có kết quả mới sẽ cập nhật điểm.


## 2. Sơ đồ trạng thái
Kế hoạch tháng: Nháp, Chờ duyệt, Đang thực hiện, Đã đánh giá, Đánh giá lại.
Đăng ký bổ sung: Chờ duyệt, Đồng ý, Từ chối.

## 3. Quy tắc nghiệp vụ

- **R1** Chỉ cấp trên trực tiếp được duyệt, trả lại, chấp nhận bổ sung, chấm, chốt và mở lại bản của một người.
  - Chủ tịch và Giám đốc không chấm người cách mình từ hai cấp trở lên.
  - Không ai tự duyệt, tự chấm bản của mình, trừ Chủ tịch: bản của Chủ tịch gửi là có hiệu lực, Chủ tịch tự chấm và chốt.
  - Giám đốc, vai trò của tập đoàn có cấp trên là Chủ tịch.
- **R2** Bản phải có ít nhất một nhiệm vụ mới gửi được. Người đăng ký chỉ sửa kế hoạch khi bản ở Nháp; sau khi duyệt chỉ ghi tiến độ, tự đánh giá, đánh giá bổ sung (chỉ trong thời gian duyệt n ngày).
- **R3** Chỉ chốt đánh giá được khi mọi nhiệm vụ được tính đã được cấp trên chấm và không còn đăng ký bổ sung Chờ chấp nhận.
- **R4** Kết quả tháng là bình quân kết quả cấp trên chấm, tính theo sức nặng từng nhiệm vụ.
  - Sức nặng = hệ số ưu tiên × hệ số độ phức tạp. Mặc định: Cao 3, Trung bình 2, Thấp 1; Phức tạp 1,5, Bình thường 1, Đơn giản 0,75. Lấy ô cấp trên; ô cấp trên trống thì lấy ô cá nhân. Các hệ số là tham số cấu hình (D2).
  - Có trọng số hạng mục (ô cấp trên) thì chia theo hạng mục trước, rồi theo sức nặng trong từng hạng mục.
  - Chỉ tính nhiệm vụ nhóm A, B, C và đăng ký bổ sung Đã chấp nhận; bổ sung Chờ chấp nhận, Không chấp nhận không tính.
  - Cấp trên chấm bằng cách chọn một trong năm mức; mỗi mức có một giá trị đại diện để tính bình quân. Kết quả tháng xếp mức theo cùng bảng:

  | Mức | Khoảng kết quả | Giá trị đại diện |
  |---|---|---|
  | Hoàn thành | Từ 100% | 100% |
  | Hoàn thành nhưng cần cố gắng hơn | 90% đến dưới 100% | 95% |
  | Chưa hoàn thành, cần nỗ lực hơn | 70% đến dưới 90% | 80% |
  | Chưa đạt, cần cải thiện rõ rệt | 50% đến dưới 70% | 60% |
  | Không đạt | Dưới 50% | 25% |

- **R7** Khống chế kết quả tháng (một nhiệm vụ Không đạt là nhiệm vụ cấp trên chấm dưới 50%):
  - Có nhiệm vụ ưu tiên Cao bị Không đạt → kết quả tháng tối đa 90%, tức cao nhất nằm trong khoảng 70% đến dưới 90%. Kết quả tính ra thấp hơn thì giữ nguyên.
  - Nhiệm vụ Không đạt chiếm từ một nửa tổng sức nặng trở lên → kết quả tháng tối đa 50% (Không đạt).
  - Trên bản ghi rõ quy tắc khống chế nào đã áp dụng.
- **R8** Có cơ chế bật tắt mốc hạn của bộ giá trị (Đăng ký, Duyệt, Hạn chấm, Hạn chốt đánh giá). Tắt thì không có giá trị nào, bật thì có các giá trị ví dụ như bên dưới 

  | Mốc | Hạn | Khi trễ |
  |---|---|---|
  | Đăng ký | Hết ngày n của tháng (không tính). Người vào làm trong tháng: tính từ tháng sau | Trừ 5% kết quả tháng của người đăng ký. Ngày cuối cùng nhắc người chưa gửi; ngày n + 1 báo cấp trên danh sách người chưa đăng ký |
  | Duyệt | Hết ngày m | Trừ 5% kết quả tháng đó của cấp trên |
  | Ngày chấm | Ngày n trong tháng | Nhắc người chưa tự đánh giá đủ, nhắc cấp trên số bản chờ chấm |
  | Chốt | Ngày x trong tháng hoặc ngày y tháng sau | Trừ 5% kết quả tháng đó của cấp trên |

  - Người đăng ký chỉ bị trừ khi gửi lần đầu sau hạn.
  - Chủ tịch không bị trừ.
- **R10** Tháng không đăng ký (chưa gửi bản lần nào) được tính 0 điểm.
- **R12** Bản nhiệm vụ gồm ba nhóm:

  | | Nhóm A – Nhân viên tự khai báo | Nhóm B – Cấp trên bổ sung | Nhóm C – Phát sinh trong tháng |
  |---|---|---|---|
  | Ai thêm | Người đăng ký, khi bản ở Nháp; cấp trên sửa được đến trước khi chốt | Chỉ cấp trên, trước khi duyệt; khóa sau khi duyệt | Phần mềm tự thêm từ assignment; không ai thêm tay |
  | Thêm sau khi duyệt | Có, là đăng ký bổ sung (R13) | Không | Tự thêm khi có việc mới được giao |
  | Sang tháng sau | Nhiệm vụ nhiều tháng chưa đạt 100% tự chuyển sang tháng sau | Vào mục A tháng sau| Vào mục A tháng sau |

- **R13** Đăng ký bổ sung:
  - Là nhiệm vụ nhóm A, mang nhãn "Bổ sung"; chỉ người đăng ký thêm, khi bản ở Đang thực hiện.
  - Chấp nhận phải chọn ưu tiên và độ phức tạp (R3). Không chấp nhận phải ghi lý do.

- **R15** Cảnh báo và tổng hợp:
  - Kết quả tháng Không đạt (dưới 50%) hai tháng liền → khi chốt, cảnh báo nguy cơ bị cho nghỉ việc gửi người đó, cấp trên trực tiếp, người chốt và Trưởng phòng HCNS.
  - Đánh giá cuối năm cần từ 6 tháng có kết quả; từ 3 tháng Không đạt thì mức cả năm không vượt Chưa đạt, cần cải thiện rõ rệt. Giám đốc và Chủ tịch ghi thêm xếp loại cuối năm.
  - Bảng xếp hạng công khai theo năm (cần từ 6 tháng có kết quả) và theo quý (cần từ 2 tháng), toàn tập đoàn và trong từng công ty; không xếp Chủ tịch.


## 4. Edge case

- **E1** Nhân viên và cấp trên cùng mở, cùng lưu một bản → phần mềm tự xử lý: mỗi người chỉ ghi phần của mình, không làm mất nhiệm vụ người kia vừa thêm (kể cả đăng ký bổ sung); người bấm lưu sau được báo "bản vừa được thay đổi" và thấy phần mới trước khi lưu tiếp.
- **E2** Cấp trên xóa nhiệm vụ của bản đã duyệt (kể cả bổ sung đã chấp nhận) → đối chiếu với bản lúc duyệt lần đầu (mốc đầu): xóa phải ghi lý do; lịch sử và màn chấm hiện rõ nhiệm vụ nào bị xóa so với mốc đầu.
- **E3** Đổi cấp trên giữa tháng → xác định chặt theo cơ cấu tổ chức tại lúc thao tác (TOCHUC-E1): bản đang chờ chuyển sang cấp trên mới và cấp trên mới được báo; cấp trên cũ không duyệt, chấm được nữa; khoản trừ chậm duyệt, chậm chốt tính cho người là cấp trên lúc quá hạn.
- **E6** Nghỉ việc giữa tháng → Vẫn chấm theo hạn bình thường nếu có.