## 1. Luồng hoạt động

Đơn xin nghỉ:
1. Nhân viên lập đơn xin nghỉ hoặc Hành chính nhân sự / cấp trên xin nghỉ phép hộ.
2. Cấp trên trực tiếp duyệt. Nếu là cấp trên xin nghỉ phép hộ thì không cần duyệt.
3. Nếu nghỉ nhiều hơn 2 ngày, giám đốc sẽ duyệt.
4. Bộ phận hành chính nhân sự nhận thông tin ngày nghỉ ở bảng chấm công.
5. Nhân viên muốn thay đổi / hủy đơn xin nghỉ đã duyệt, có thể gửi đơn cập nhật gắn với đơn xin nghỉ và quy trình duyệt tương tự như trên, qua trưởng phòng, giám đốc nếu lớn hơn 2 ngày, hành chính nhân sự. Chưa duyệt thì có thể cập nhật / hủy 1 bước.

Đơn đi muộn, về sớm:
1. Nhân viên lập đơn xin đi muộn về sớm hoặc Hành chính nhân sự / cấp trên xin nghỉ phép hộ.
2. Cấp trên trực tiếp duyệt. Nếu là cấp trên xin đi muộn, về sớm hộ thì không cần duyệt.
3. Bộ phận hành chính nhân sự nhận thông tin ở bảng chấm công.
5. Nhân viên muốn thay đổi đơn xin đi muộn/ về sớm, có thể gửi đơn cập nhật gắn với đơn xin đi muộn/ về sớm và quy trình duyệt tương tự như trên, qua trưởng phòng, hành chính nhân sự.

## 2. Sơ đồ trạng thái

Đơn xin nghỉ:Đang chờ duyệt (cấp trên riêng, giám đốc riêng), Đã duyệt, Từ chối, Đã hủy.
Đơn cập nhật nghỉ: Đang chờ duyệt (cấp trên riêng, giám đốc riêng), Đã duyệt, Từ chối, Đã Hủy
Đơn xin đi muộn, về sớm: Đang chờ duyệt, Đã duyệt, Từ chối, Đã Hủy
Đơn cập nhật đi muộn, về sớm: Đang chờ duyệt, Đã duyệt, Từ chối, Đã Hủy

## 3. Quy tắc nghiệp vụ

- **R1** Người nghỉ không tự duyệt, tự xác nhận hay tự từ chối đơn của mình.
- **R2** Người duyệt:cấp trên theo cơ cấu tổ chức. Người xin hộ: trưởng phòng, giám đốc, nhân viên hành chính nhân sự công ty đó. Cấp dưới không xin hộ và duyệt cho cấp trên được. (ngoại trừ nhân viên hành chính nhân sự có thể làm cho mọi người trong công ty). 
- **R3** Đợt nghỉ trên n ngày (n cài đặt được) phải qua trưởng bộ phận xác nhận và Giám đốc duyệt. Phần mềm phải nhận diện đợt nghỉ dù nghỉ trong một đơn hay chia thành nhiều đơn:
  - Đợt nghỉ = đơn đang gửi cộng các đơn chờ duyệt, đã duyệt nằm liền trước, liền sau (chỉ cách nhau ngày nghỉ hằng tuần). Đi muộn / về sớm không tính.
  - Một đơn dài trên n ngày → báo ngay khi gửi: người gửi và trưởng bộ phận thấy đơn cần Giám đốc duyệt.
  - Nhiều đơn nối liền (VD n đơn 1 ngày liên tiếp) → nhận diện là một đợt; mọi đơn của đợt còn đang chờ đều phải qua Giám đốc.
- **R4** Đối với mọi nhân viên, Đơn phải gửi trước hoặc đúng ngày nghỉ. Chỉ có hành chính nhân sự mới tạo đơn nghỉ cho ngày quá khứ được (không tạo được cho chính mình).
- **R5** Xin nghỉ phép hộ: lập đơn đứng tên nhân viên khi nhân viên không có tài khoản hoặc báo nghỉ bằng lời.
  - Cấp trên trực tiếp, Giám đốc, Chủ tịch xin hộ thì coi như đã qua bước của mình: đơn ngắn duyệt ngay; đợt trên 2 ngày do trưởng phòng xin hộ chuyển thẳng tới Giám đốc.
  - HCNS xin hộ thì đơn đi đủ tuyến như nhân viên tự gửi.
- **R6** Một người không có hai đơn chờ duyệt hoặc đã duyệt trùng ngày, trừ một đơn buổi sáng và một đơn buổi chiều cùng ngày.
- **R7** Phép năm tính theo năm dương lịch: mỗi tháng làm chính thức được 1 ngày, tối đa 12 ngày/năm.
  - Ngày làm chính thức là ngày sau khi hết thử việc; không thử việc thì là ngày vào làm. Tháng được tính nghỉ phép là tháng ngay sau hết thử việc hoặc tháng làm việc đầu tiên nếu không có thử việc.
  - Hết năm, số phép còn lại không chuyển sang năm sau nhưng vẫn lưu ở dữ liệu năm đó: xem lại năm cũ vẫn thấy đã có, đã nghỉ, còn lại.
  - Mỗi sang tháng thì cộng 1 ngày nghỉ phép.
  - Người nghỉ việc: không cộng phép từ sau ngày nghỉ việc.
  - Có cài đặt tăng dần ngày nghỉ phép năm tối đa (số năm liên tiếp x, số ngày nghỉ tăng y): Cứ làm thêm x năm liên tục thì sang năm sau sẽ tự cộng thêm y ngày nghỉ phép nữa khác với nghỉ phép tháng (Ví dụ: x=1, y=1 làm 2026, sang 2027 cộng 2 gồm 1 ngày của tháng, 1 ngày của năm, các tháng sau bình thường. Sang 2028 cộng 3 ngày gồm 1 ngày của tháng, các tháng sau bình thường). Thay đổi chỉ áp dụng cho từ năm sau.
- **R8** Phép còn dùng được = phép đã có − đã nghỉ − đang chờ duyệt. Cho phép chọn nghỉ phép, nghỉ không lương, ... khi gửi đơn xin nghỉ.
- **R9** Cấp trên (trưởng phòng, giám đốc) từ chối đơn phải ghi lý do.
- **R10** Bảng chấm công: HCNS bấm lấy ngày nghỉ ở bảng lương.
  - Chỉ đơn đã duyệt được điền: Phép năm NP, Nghỉ bù NB, Không lương KL, Nghỉ chế độ CĐ; nửa ngày 1/2P hoặc 1/2K.
  - Đơn còn chờ duyệt → để chờ, báo HCNS.
  - Nghỉ không có đơn, hoặc đơn bị từ chối mà vẫn nghỉ → nghỉ không lương, nhãn "Nghỉ không được đồng ý".

- **R13** Đơn nghỉ cho phép đính kèm tệ.
- **R14** Đơn nghỉ thuộc nghỉ dài ngày, công tác thì luôn đi qua trưởng phòng, giám đốc duyệt.

## 4. Edge case

- **E1** Khoảng nghỉ chỉ toàn ngày nghỉ hằng tuần → bị chặn, kể cả đơn nửa ngày.
- **E2** Đơn trùng ngày lễ, Tết → ngày lễ không trừ vào số ngày nghỉ.
- **E3** Đơn kéo qua năm mới (30/12 đến 02/01) → mỗi ngày trừ vào phép của năm chứa ngày đó.
- **E4** Cấp trên không duyệt, đơn chờ lâu hoặc tới ngày nghỉ vẫn chưa duyệt → đơn treo ở Chờ duyệt. Phần mềm không tự duyệt, không tự chuyển người khác; người nghỉ phải liên hệ trực tiếp (gọi điện) cấp trên. Bảng chấm công để chờ (R11).
- **E5** Nhân viên nghỉ mà quên gửi đơn → phải chịu nghỉ không lương (R11). Chỉ hành chính nhân sự tạo đơn xin nghỉ hộ được.