# Kiểm tra kế toán hằng tuần `KTKETOAN`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** mã nguồn `Timori-Quan-tri-tai-chinh/app/services/accreview.py`, `accweek.py`, `accstatus.py`, `invrisk.py`; `Timori-ke-toan-app/review.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Mỗi sáng thứ Sáu, TIMORI ONE tự lấy từ phần mềm kế toán kết quả kiểm tra công việc kế toán của từng công ty: các nhiệm vụ theo lịch ngày, tuần, tháng, quý, năm đã xong hay quá hạn; lỗi và cảnh báo số liệu; hoạt động của từng kế toán trong tuần; hóa đơn đầu vào và người bán có mã số thuế bất thường. Kết quả được chấm điểm 0–100, lưu lại để so sánh giữa các tuần. Cùng trang có thống kê công việc kế toán theo tuần, dải ba đèn tình trạng sổ sách, và phiếu thông báo lỗi để gửi người phụ trách khắc phục. Ngoài ra, khi duyệt một khoản thanh toán đối tác, phần mềm cảnh báo ngay nếu hóa đơn hoặc người bán có rủi ro.

**Yêu cầu kỹ thuật:** Lịch mặc định 7:00 sáng thứ Sáu (giờ Việt Nam), đổi được trong cấu hình. Mỗi lần lấy kết quả chờ phần mềm kế toán tối đa 3 phút. Trang lưu và hiện 26 lần kiểm tra gần nhất; thống kê tuần hiện 8 tuần gần nhất. Cảnh báo hóa đơn khi duyệt chờ tối đa 12 giây và được giữ lại 5 phút.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph KT["Phần mềm kế toán"]
        A["Kế toán lập, ghi sổ chứng từ, nộp tờ khai, khóa sổ"]
    end
    A --> B["Chủ tịch, CFO, KSNB xem kết quả kiểm tra thứ Sáu"]
    B -- "Lịch bị bỏ lỡ" --> D["Chủ tịch, CFO, KSNB bấm Chạy bù"]
    D --> B
    B --> E["Chủ tịch, CFO, KSNB tải phiếu thông báo lỗi, gửi người phụ trách"]
    subgraph KT2["Phần mềm kế toán"]
        G["Kế toán sửa, bấm Kiểm tra lại"]
    end
    E --> G
    G --> H(["Kết thúc, chờ lần kiểm tra tuần sau"])
```

Kế toán làm việc hằng ngày ở phần mềm kế toán. Sáng thứ Sáu, TIMORI ONE tự lấy kết quả kiểm tra; nếu phần mềm kế toán không trả lời thì 30 phút sau thử lại. Chủ tịch, CFO, KSNB mở trang Kiểm tra kế toán để xem điểm, việc quá hạn, lỗi của từng công ty. Nếu lần thứ Sáu gần nhất chưa có kết quả (máy chủ tắt, mất điện, lịch bị tắt), trang báo rõ và có nút "Chạy bù" cho đúng ngày đó; ngoài ra có thể chọn chạy cho một ngày bất kỳ. Từ kết quả, Chủ tịch, CFO, KSNB tải phiếu thông báo lỗi dạng PDF cho một công ty hoặc tệp nén cho mọi công ty có lỗi, gửi người phụ trách. Kế toán sửa xong có thể xem ngay kết quả trên thẻ "Lỗi cần sửa" ở phần mềm kế toán, không phải chờ thứ Sáu tuần sau.

**Các phần trên trang Kiểm tra kế toán**

Trang gồm năm phần, mỗi phần có nguồn số liệu và lịch riêng:

| Phần | Nội dung | Lịch | Mã |
|---|---|---|---|
| Kiểm tra định kỳ | Nhiệm vụ theo lịch, lỗi và cảnh báo số liệu, hoạt động trong tuần, điểm từng công ty | Sáng thứ Sáu, hoặc chạy tay, chạy bù | `accreview` |
| Thống kê công việc tuần | Theo từng kế toán: chứng từ nhập, chứng từ ghi sổ, tồn chưa ghi sổ, sai sót hạch toán, sai sót nghiệp vụ; chứng từ KTTH lập thay | Tuần đã qua chốt sáng thứ Hai; tuần hiện tại xem trực tiếp | `accweek` |
| Dải ba đèn | Sổ kế toán, Kiểm tra định kỳ, Sổ quỹ TIMORI ONE – xanh, vàng, đỏ | Tính mỗi lần mở trang | `accstatus` |
| Hóa đơn đầu vào theo cổng thuế | Hóa đơn đầu vào, người bán không hoạt động tại địa chỉ đã đăng ký hoặc ngừng hoạt động | Theo lần kiểm tra định kỳ | `einvoice` |
| Phiếu thông báo lỗi | PDF theo công ty, kèm hạn khắc phục và ghi chú | Khi tải | `issuepdf` |

## 2. Sơ đồ trạng thái

Sơ đồ thể hiện tình trạng của lần kiểm tra theo lịch gần nhất, phần mềm tính lại mỗi khi mở trang từ lịch sử các lần chạy.

```mermaid
stateDiagram-v2
    state "Chưa có kết quả" as missed
    state "Lỗi" as failed
    state "Đã có kết quả" as ok
    [*] --> missed: Đến giờ kiểm tra
    missed --> ok: Lịch tự chạy hoặc chạy bù thành công
    missed --> failed: Phần mềm kế toán báo lỗi
    failed --> failed: Thử lại sau 30 phút, vẫn lỗi
    failed --> ok: Thử lại hoặc chạy bù thành công
    ok --> [*]
```

Mỗi lần chạy (tự động, chạy tay, chạy bù) đều được lưu kèm lý do và người chạy, kể cả lần lỗi. Lịch tự động chỉ chạy vào đúng thứ Sáu; nếu qua hết ngày thứ Sáu mà vẫn chưa có kết quả thì phải chạy bù bằng tay.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chưa có kết quả | Đã qua giờ kiểm tra nhưng chưa có lần chạy nào; trang ghi rõ lý do (lịch tắt, máy chủ không chạy vào giờ đó) | `missed` |
| Lỗi | Đã chạy nhưng phần mềm kế toán không trả lời hoặc báo lỗi; trang hiện nội dung lỗi | `failed` |
| Đã có kết quả | Có ít nhất một lần chạy thành công cho ngày đó | `ok` |

## 3. Input & Output

**Input** – thông tin người dùng chọn khi chạy kiểm tra bằng tay:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày kiểm tra | Không | Mặc định hôm nay. Không được ở tương lai, không trước năm 2020. Khi bấm Chạy bù, phần mềm tự lấy ngày thứ Sáu bị bỏ lỡ | `as_of` |
| Chạy bù | Không | Đánh dấu lần chạy là chạy bù cho ngày thứ Sáu gần nhất | `catch_up` |
| Tuần xem thống kê | Không | Mặc định tuần hiện tại; phần mềm lùi về thứ Hai của tuần đã chọn; không chọn tuần chưa tới | `week` |
| Hạn khắc phục, ghi chú trên phiếu lỗi | Không | Ghi chú tối đa 500 ký tự | `deadline` · `note` |

**Nhiệm vụ được chấm** – phần mềm kế toán tự đánh giá từng nhiệm vụ của mỗi công ty theo kỳ trước (tháng trước, quý trước, năm trước):

| Lịch | Nhiệm vụ | Quá hạn khi | Mã |
|---|---|---|---|
| Hằng ngày | Ghi sổ chứng từ phát sinh | Có chứng từ nháp quá 2 ngày | `D1` |
| Hằng ngày | Hạch toán chứng từ đã duyệt từ TIMORI ONE | Có chứng từ đã duyệt quá 3 ngày chưa ghi sổ | `D2` |
| Hằng ngày | Tồn quỹ tiền mặt, tiền gửi không âm | Có tài khoản tiền bị âm | `D3` |
| Hằng ngày | Xuất kho trong phạm vi tồn | Có lỗi âm kho từ đầu năm | `D4` |
| Hằng tuần | Đồng bộ và xử lý chênh lệch với TIMORI ONE | Còn chứng từ bị sửa, mở lại, hủy bên TIMORI ONE chưa xử lý, hoặc quá 7 ngày chưa đồng bộ | `W1` |
| Hằng tuần | Không để chứng từ nháp quá 7 ngày | Có chứng từ nháp quá 7 ngày | `W2` |
| Hằng tuần | Ghi nhận đủ, đúng hóa đơn mua vào, bán ra | Có lỗi hoặc cảnh báo về hóa đơn, mã số thuế | `W3` |
| Hằng tháng | Khấu hao tài sản, phân bổ công cụ dụng cụ; lương và bảo hiểm; tính giá xuất kho; kết chuyển, khóa sổ; tờ khai thuế giá trị gia tăng tháng | Chưa làm khi đã qua hạn (ngày 5, 10, 15, 20 tháng sau tùy việc) | `M1`–`M5` |
| Hằng quý | Tờ khai thuế giá trị gia tăng quý; tờ khai thuế thu nhập cá nhân quý; tạm nộp thuế thu nhập doanh nghiệp; kiểm kê kho | Chưa làm khi đã qua hạn | `Q1`–`Q4` |
| Hằng năm | Trích lập dự phòng; khóa sổ năm; quyết toán thuế thu nhập doanh nghiệp, thu nhập cá nhân; báo cáo tài chính năm | Chưa làm sau 31/3 | `Y1`–`Y5` |

Nhiệm vụ không phát sinh (chưa có tài sản, không có kho, không có lương) được ghi "Không áp dụng". Một số nhiệm vụ không tự kiểm được (tạm nộp thuế thu nhập doanh nghiệp, dự phòng, báo cáo tài chính năm) được ghi "Cần xác nhận".

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Kết quả kiểm tra từng công ty | Mỗi lần chạy | Lưu trên TIMORI ONE; trang hiện lần thành công gần nhất hoặc lần được chọn trong lịch sử | `acc_reviews` |
| Điểm công ty | Mỗi lần chạy | 100 trừ tối đa 40 điểm cho lỗi (8 điểm một lỗi), tối đa 20 điểm cho cảnh báo (2 điểm một cảnh báo), tối đa 40 điểm cho việc quá hạn (10 điểm một việc). Công ty chưa có chứng từ hoặc đang tạm ngừng kinh doanh không chấm | `score` |
| Bản chốt thống kê tuần | Từ 6:00 sáng thứ Hai cho tuần vừa qua, hoặc khi có người xem một tuần cũ chưa chốt | Lưu trên TIMORI ONE, dùng để vẽ xu hướng 8 tuần | `acc_weeks` |
| Dải ba đèn | Khi mở trang | Đèn Sổ kế toán đỏ khi còn sai sót hoặc có chứng từ nháp quá 7 ngày; đèn Kiểm tra định kỳ đỏ khi điểm bình quân dưới 60 hoặc có việc quá hạn, vàng khi dưới 80; đèn Sổ quỹ đỏ khi sổ quỹ lệch sổ cái | `lights` |
| Phiếu thông báo lỗi | Khi tải | PDF một công ty hoặc tệp nén mọi công ty có lỗi; người tải gửi người phụ trách | `issues_pdf` |
| Thẻ "Lỗi cần sửa" | Khi kế toán mở màn hình Tổng quan ở phần mềm kế toán | Tính trực tiếp trên sổ hiện tại cho các công ty người đó được giao; giữ lại 3 phút | `todo()` |
| Cảnh báo hóa đơn, người bán khi duyệt chi | Khi mở hoặc duyệt một phiếu Thanh toán đối tác đang chờ; trong hộp "Việc chờ tôi duyệt" | Hiện trên màn hình chứng từ và bên cạnh chứng từ trong hộp duyệt | `invoice_risk` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Tại một thời điểm chỉ có một lần kiểm tra được chạy.
- **R2** Lịch tự động chỉ chạy một lần thành công cho mỗi thứ Sáu; nếu hôm đó đã có lần chạy tay hoặc chạy bù thành công thì lịch không chạy nữa.
- **R3** Lần chạy bị lỗi cũng được lưu, kèm nội dung lỗi; lịch tự động thử lại sau 30 phút.
- **R4** Không chạy kiểm tra cho ngày trong tương lai.
- **R5** Chỉ Chủ tịch, CFO, KSNB được chạy kiểm tra và tải phiếu thông báo lỗi.
- **R6** Mỗi người chỉ thấy số liệu của các công ty trong phạm vi mình; KTTH và kế toán viên không thấy điểm, số lỗi của công ty ngoài phạm vi, kể cả trong lịch sử.
- **R7** Chứng từ bị trả lại trong luồng duyệt TIMORI ONE không tính là sai sót của kế toán.
- **R8** Chứng từ đã ghi sổ mà phải bỏ ghi sổ hoặc hủy để sửa lại được tính một lần sai sót nghiệp vụ cho người lập.
- **R9** Sai sót trên chứng từ đã ghi sổ được gắn người chịu trách nhiệm theo khâu: chưa khóa sổ thì kế toán viên; tháng đã khóa sổ thì thêm người khóa sổ; kỳ đã chốt báo cáo tài chính thì thêm người lập và người duyệt báo cáo.
- **R10** Tuần đã qua được chốt một lần và giữ nguyên số liệu đã chốt; tuần hiện tại luôn xem trực tiếp.
- **R11** Công ty tạm ngừng kinh doanh trọn tháng, quý hoặc năm thì nhiệm vụ nộp tờ khai của kỳ đó là "Không áp dụng"; ngừng không trọn kỳ vẫn phải nộp.
- **R12** Khi duyệt phiếu Thanh toán đối tác có cảnh báo đỏ về hóa đơn hoặc người bán, người duyệt phải ghi lý do vẫn chi (ít nhất 10 ký tự) hoặc trả lại; lý do được ghi vào nhật ký chứng từ.
- **R13** Bước Ngân quỹ xác nhận đã chi không bị chặn bởi cảnh báo hóa đơn.

**Edge case**

*Lịch và chạy tay*

- **E1** Máy chủ tắt hoặc khởi động lại đúng sáng thứ Sáu → trang báo "Chưa có kết quả" kèm lý do và nút Chạy bù cho đúng ngày đó.
- **E2** Hai người cùng bấm chạy một lúc → người bấm sau được báo "Đang có một lần kiểm tra chạy – chờ vài phút" (R1).
- **E3** Phần mềm kế toán chưa kết nối → không chạy được, trang ghi rõ chưa kết nối; thống kê tuần vẫn hiện phần chứng từ KTTH lập thay.
- **E4** Chạy tay cho một ngày trong quá khứ → phải phản ánh sổ sách tại ngày đó. ⚠ Hiện một số mục (chứng từ nháp, đồng bộ TIMORI ONE, đã khóa sổ hay chưa) lấy theo tình trạng hiện tại, nên chạy lại cho ngày cũ không cho đúng kết quả của ngày đó.
- **E5** Một tuần cũ chưa được chốt (máy chủ tắt cả sáng thứ Hai và các ngày sau) → phần mềm chốt khi có người xem. ⚠ Hiện bản chốt muộn lấy số liệu tại lúc chốt, nên chứng từ nháp, sai sót đã sửa sau tuần đó làm số liệu khác với cuối tuần thật.

*Phạm vi xem*

- **E6** Giám đốc nhóm mở trang → chỉ thấy phần hóa đơn đầu vào theo cổng thuế của các công ty mình phụ trách, không thấy điểm, lỗi, nhiệm vụ (R6).
- **E7** Kế toán viên, KTTH mở trang → thấy đủ nội dung nhưng chỉ của công ty mình phụ trách; không chạy kiểm tra, không tải phiếu lỗi (R5, R6).

*Cảnh báo hóa đơn khi duyệt chi*

- **E8** Phần mềm kế toán không trả lời khi duyệt → không chặn việc duyệt, màn hình ghi "chưa kiểm tra được".
- **E9** Cảnh báo đỏ mà người duyệt không ghi lý do hoặc ghi dưới 10 ký tự → phần mềm chặn, liệt kê các cảnh báo đỏ (R12).
- **E10** Hộp "Việc chờ tôi duyệt" có rất nhiều phiếu Thanh toán đối tác → mọi phiếu phải có mức cảnh báo. ⚠ Hiện mỗi lần mở hộp chỉ hỏi tối đa 60 phiếu chưa có kết quả; phiếu còn lại chưa hiện mức cảnh báo cho đến lần mở sau.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Chủ tịch, CFO, KSNB | Xem đủ mọi phần của mọi công ty; chạy kiểm tra, chạy bù; tải phiếu thông báo lỗi | `chairman` · `cfo` · `auditor` |
| Kế toán trưởng nhóm | Xem kết quả kiểm tra và thống kê tuần của mọi công ty; không chạy kiểm tra, không tải phiếu lỗi, không xem hóa đơn đầu vào theo cổng thuế | `group_chief` |
| KTTH | Xem kết quả kiểm tra và thống kê tuần của công ty mình phụ trách | `chief_accountant` |
| Kế toán viên có quyền ghi sổ ở phần mềm kế toán | Giống KTTH | `staff` |
| Giám đốc nhóm | Xem thống kê tuần và phần hóa đơn đầu vào theo cổng thuế của công ty mình phụ trách | `director` |
| Người duyệt phiếu Thanh toán đối tác | Thấy cảnh báo hóa đơn, người bán; phải ghi lý do khi duyệt phiếu có cảnh báo đỏ | – |
| Quản trị hệ thống | Không xem | `admin` |

Đèn Sổ quỹ TIMORI ONE chỉ hiện cho Chủ tịch, CFO, KSNB.

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Chạy bù | Chạy kiểm tra bằng tay cho đúng ngày thứ Sáu mà lịch tự động đã bỏ lỡ | `catch_up` |
| Chốt tuần | Lưu lại số liệu của một tuần đã qua để xem lịch sử và so sánh | `snapshot()` |
| Sai sót hạch toán | Lỗi ghi sổ (sai tài khoản, sai số dư…) phát hiện qua "Kiểm tra số liệu" | `ht` |
| Sai sót nghiệp vụ | Lỗi về chứng từ gốc, hóa đơn, hợp đồng, bảo hiểm, thuế… hoặc phải bỏ ghi sổ, hủy để sửa | `nv` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| Lập thay | KTTH tự lập chứng từ hoặc nhận xử lý thay khi kế toán viên vắng | `proxy_week()` |
| Cảnh báo đỏ | Cảnh báo mức "Lỗi" về hóa đơn hoặc người bán, ví dụ người bán không hoạt động tại địa chỉ đã đăng ký, hóa đơn đã hủy, chi vượt giá trị hợp đồng | `level='Lỗi'` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Phần mềm kế toán | Tính toàn bộ nhiệm vụ, lỗi, điểm, thống kê tuần và cảnh báo hóa đơn; TIMORI ONE chỉ lấy về, lưu và hiển thị |
| Chứng từ thu chi | Nguồn của chứng từ đã duyệt chờ hạch toán và chứng từ KTTH lập thay; nơi hiện cảnh báo hóa đơn khi duyệt Thanh toán đối tác |
| Đối chiếu sao kê ngân hàng | Cung cấp số dòng sao kê chưa khớp cho đèn Sổ quỹ TIMORI ONE |
| Tạm ngừng kinh doanh | Công ty đang tạm ngừng không chấm điểm; kỳ ngừng trọn không phải nộp tờ khai |
| Đánh giá hiệu quả | Dùng các lần bỏ ghi sổ, hủy sau ghi sổ ở phần mềm kế toán để tính điểm lỗi cho người lập |
| Theo dõi luồng duyệt, Khoản vay | Cùng xuất chung phiếu thông báo lỗi theo công ty |
