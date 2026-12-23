# Kiểm tra kế toán hằng tuần `KTKETOAN`

> **Căn cứ:** mã nguồn `Timori-Quan-tri-tai-chinh/app/services/accreview.py`, `accweek.py`, `accstatus.py`, `invrisk.py`; `Timori-ke-toan-app/review.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Mỗi sáng thứ Sáu, TIMORI ONE tự lấy từ phần mềm kế toán kết quả kiểm tra công việc kế toán của từng công ty: các nhiệm vụ theo lịch ngày, tuần, tháng, quý, năm đã xong hay quá hạn; lỗi và cảnh báo số liệu; hoạt động của từng kế toán trong tuần; hóa đơn đầu vào và người bán có mã số thuế bất thường. Kết quả được chấm điểm 0–100, lưu lại để so sánh giữa các tuần. Cùng trang có thống kê công việc kế toán theo tuần, dải ba đèn tình trạng sổ sách, và phiếu thông báo lỗi để gửi người phụ trách khắc phục. Ngoài ra, khi duyệt một khoản thanh toán đối tác, phần mềm cảnh báo ngay nếu hóa đơn hoặc người bán có rủi ro.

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

## 2. Sơ đồ trạng thái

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

**Ghi chú**

- Sơ đồ là tình trạng của lần kiểm tra theo lịch gần nhất, tính lại mỗi khi mở trang từ lịch sử các lần chạy.
- Qua hết ngày thứ Sáu mà vẫn chưa có kết quả thì phải chạy bù bằng tay (R2).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chưa có kết quả | Đã qua giờ kiểm tra nhưng chưa có lần chạy nào; trang ghi rõ lý do (lịch tắt, máy chủ không chạy vào giờ đó) | `missed` | `slot_status()` (chưa có lần chạy) |
| Lỗi | Đã chạy nhưng phần mềm kế toán không trả lời hoặc báo lỗi; trang hiện nội dung lỗi | `failed` | `run()` lỗi |
| Đã có kết quả | Có ít nhất một lần chạy thành công cho ngày đó | `ok` | `run()` (lịch `_tick()`, chạy tay, chạy bù) |

## 3. Input & Output

**Các phần trên trang Kiểm tra kế toán** – mỗi phần có nguồn số liệu và lịch riêng:

| Phần | Nội dung | Lịch | Mã |
|---|---|---|---|
| Kiểm tra định kỳ | Nhiệm vụ theo lịch, lỗi và cảnh báo số liệu, hoạt động trong tuần, điểm từng công ty | Sáng thứ Sáu, hoặc chạy tay, chạy bù | `accreview` |
| Thống kê công việc tuần | Theo từng kế toán: chứng từ nhập, chứng từ ghi sổ, tồn chưa ghi sổ, sai sót hạch toán, sai sót nghiệp vụ; chứng từ KTTH (kế toán phụ trách công ty) lập thay, tức tự lập hoặc nhận xử lý thay khi kế toán viên vắng | Tuần đã qua chốt sáng thứ Hai; tuần hiện tại xem trực tiếp | `accweek` · `proxy_week()` |
| Dải ba đèn | Sổ kế toán, Kiểm tra định kỳ, Sổ quỹ TIMORI ONE – xanh, vàng, đỏ | Tính mỗi lần mở trang | `accstatus` |
| Hóa đơn đầu vào theo cổng thuế | Hóa đơn đầu vào, người bán không hoạt động tại địa chỉ đã đăng ký hoặc ngừng hoạt động | Theo lần kiểm tra định kỳ | `einvoice` |
| Phiếu thông báo lỗi | PDF theo công ty, kèm hạn khắc phục và ghi chú | Khi tải | `issuepdf` |

**Input** – thông tin người dùng chọn khi chạy kiểm tra bằng tay:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày kiểm tra | Không | Mặc định hôm nay; chọn được một ngày bất kỳ. Không được ở tương lai, không trước năm 2020. Khi bấm Chạy bù, phần mềm tự lấy ngày thứ Sáu bị bỏ lỡ | `as_of` |
| Chạy bù | Không | Đánh dấu lần chạy là chạy bù cho ngày thứ Sáu gần nhất mà lịch tự động đã bỏ lỡ | `catch_up` |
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
| Kết quả kiểm tra từng công ty | Mỗi lần chạy | Lưu trên TIMORI ONE; trang hiện lần thành công gần nhất hoặc lần được chọn trong lịch sử 26 lần gần nhất | `acc_reviews` |
| Điểm công ty | Mỗi lần chạy | 100 trừ tối đa 40 điểm cho lỗi (8 điểm một lỗi), tối đa 20 điểm cho cảnh báo (2 điểm một cảnh báo), tối đa 40 điểm cho việc quá hạn (10 điểm một việc). Công ty chưa có chứng từ hoặc đang tạm ngừng kinh doanh không chấm | `score` |
| Bản chốt thống kê tuần | Từ 6:00 sáng thứ Hai cho tuần vừa qua, hoặc khi có người xem một tuần cũ chưa chốt | Lưu trên TIMORI ONE, dùng để vẽ xu hướng 8 tuần | `acc_weeks` · `snapshot()` |
| Dải ba đèn | Khi mở trang | Đèn Sổ kế toán đỏ khi còn sai sót hoặc có chứng từ nháp quá 7 ngày, vàng khi còn chứng từ chưa ghi sổ; đèn Kiểm tra định kỳ đỏ khi điểm bình quân dưới 60 hoặc có việc quá hạn, vàng khi dưới 80; đèn Sổ quỹ đỏ khi sổ quỹ lệch sổ cái, vàng khi còn dòng sao kê ngân hàng chưa khớp hoặc tài khoản chênh sao kê | `lights` |
| Phiếu thông báo lỗi | Khi tải | PDF một công ty hoặc tệp nén mọi công ty có lỗi, chung phiếu với lỗi của Theo dõi luồng duyệt và Khoản vay; người tải gửi người phụ trách | `issues_pdf` |
| Thẻ "Lỗi cần sửa" | Khi kế toán mở màn hình Tổng quan ở phần mềm kế toán | Tính trực tiếp trên sổ hiện tại cho các công ty người đó được giao, kế toán sửa xong xem lại ngay; giữ lại 3 phút | `todo()` |
| Cảnh báo hóa đơn, người bán khi duyệt chi | Khi mở hoặc duyệt một phiếu Thanh toán đối tác đang chờ; trong hộp "Việc chờ tôi duyệt" | Hiện trên màn hình chứng từ và bên cạnh chứng từ trong hộp duyệt; kết quả được giữ lại 5 phút | `invoice_risk` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Phần mềm kế toán tính toàn bộ nhiệm vụ, lỗi, điểm, thống kê tuần và cảnh báo hóa đơn. TIMORI ONE chỉ lấy về, lưu và hiển thị.
- **R2** Lịch tự động chạy lúc 7:00 sáng thứ Sáu (giờ Việt Nam, đổi được), chỉ vào đúng thứ Sáu.
  - Mỗi thứ Sáu chỉ cần một lần thành công. Hôm đó đã có lần chạy tay hoặc chạy bù thành công thì lịch không chạy nữa.
  - Qua hết thứ Sáu mà chưa có kết quả thì phải chạy bù bằng tay.
- **R3** Mỗi lần chạy (tự động, chạy tay, chạy bù) đều được lưu kèm lý do và người chạy, kể cả lần lỗi. Phần mềm kế toán không trả lời trong 3 phút hoặc báo lỗi thì lần chạy là lỗi; lịch tự động thử lại sau 30 phút.
- **R4** Tại một thời điểm chỉ có một lần kiểm tra được chạy. Người bấm sau được báo "Đang có một lần kiểm tra chạy – chờ vài phút".
- **R5** Mỗi người chỉ thấy số liệu của các công ty trong phạm vi mình, kể cả trong lịch sử các lần kiểm tra. Phần được xem theo từng vai trò ghi ở mục Phân quyền.
- **R6** Sai sót gồm hai loại: sai sót hạch toán (lỗi ghi sổ như sai tài khoản, sai số dư, phát hiện qua "Kiểm tra số liệu") và sai sót nghiệp vụ (lỗi về chứng từ gốc, hóa đơn, hợp đồng, bảo hiểm, thuế…).
  - Chứng từ bị trả lại trong luồng duyệt TIMORI ONE không tính là sai sót của kế toán.
  - Chứng từ đã ghi sổ mà phải bỏ ghi sổ hoặc hủy để sửa lại được tính một lần sai sót nghiệp vụ cho người lập.
- **R7** Sai sót trên chứng từ đã ghi sổ được gắn người chịu trách nhiệm theo khâu: chưa khóa sổ thì kế toán viên; tháng đã khóa sổ thì thêm người khóa sổ; kỳ đã chốt báo cáo tài chính thì thêm người lập và người duyệt báo cáo.
- **R8** Tuần đã qua được chốt một lần và giữ nguyên số liệu đã chốt; tuần hiện tại luôn xem trực tiếp.
- **R9** Công ty tạm ngừng kinh doanh trọn tháng, quý hoặc năm thì nhiệm vụ nộp tờ khai của kỳ đó là "Không áp dụng"; ngừng không trọn kỳ vẫn phải nộp.
- **R10** Cảnh báo đỏ là cảnh báo mức "Lỗi" về hóa đơn hoặc người bán (ví dụ người bán không hoạt động tại địa chỉ đã đăng ký, hóa đơn đã hủy, chi vượt giá trị hợp đồng).
  - Duyệt phiếu Thanh toán đối tác có cảnh báo đỏ thì phải ghi lý do vẫn chi (ít nhất 10 ký tự) hoặc trả lại. Thiếu lý do thì không duyệt được, phần mềm liệt kê các cảnh báo đỏ.
  - Lý do được ghi vào nhật ký chứng từ.
  - Bước Ngân quỹ xác nhận đã chi không bị chặn bởi cảnh báo hóa đơn.

**Edge case**

- **E1** Máy chủ tắt hoặc khởi động lại đúng sáng thứ Sáu → trang báo "Chưa có kết quả" kèm lý do và nút Chạy bù cho đúng ngày đó.
- **E2** Phần mềm kế toán chưa kết nối → không chạy được, trang ghi rõ chưa kết nối; thống kê tuần vẫn hiện phần chứng từ KTTH lập thay.
- **E3** Chạy tay cho một ngày trong quá khứ → phải phản ánh sổ sách tại ngày đó. ⚠ Hiện chứng từ nháp, đồng bộ TIMORI ONE, đã khóa sổ hay chưa lấy theo tình trạng hiện tại, nên kết quả không đúng với ngày đó.
- **E4** Một tuần cũ chưa được chốt (máy chủ tắt cả sáng thứ Hai và các ngày sau) → phần mềm chốt khi có người xem. ⚠ Hiện bản chốt muộn lấy số liệu lúc chốt, nên chứng từ nháp, sai sót đã sửa sau tuần đó làm số liệu khác với cuối tuần thật.
- **E5** Phần mềm kế toán không trả lời trong 12 giây khi duyệt chi → không chặn việc duyệt, màn hình ghi "chưa kiểm tra được".
- **E6** Hộp "Việc chờ tôi duyệt" có rất nhiều phiếu Thanh toán đối tác → mọi phiếu phải có mức cảnh báo. ⚠ Hiện mỗi lần mở hộp chỉ kiểm tối đa 60 phiếu chưa có kết quả; phiếu còn lại chờ lần mở sau.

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

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Tổng quan** | |
| ├ Kiểm tra kế toán › tab Kiểm tra định kỳ (thứ Sáu) | Xem điểm, việc quá hạn, lỗi; chạy kiểm tra, chạy bù, tải phiếu thông báo lỗi. Giám đốc thấy tab này với tên "Hóa đơn cổng thuế · người bán rủi ro" |
| ├ Kiểm tra kế toán › tab Công việc theo tuần | Xem thống kê công việc từng kế toán |
| └ Kiểm tra kế toán › tab Sổ quỹ TIMORI ONE | Xem đối chiếu sổ quỹ với sổ cái, dải ba đèn |
| **Tổng quan (phần mềm Kế toán)** | |
| └ Tổng quan Group › thẻ Lỗi cần sửa | Xem lỗi, kiểm tra lại |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người chạy kiểm tra, chạy bù, tải phiếu lỗi | Chủ tịch, CFO, Kiểm soát nội bộ | – | test.chutich · test.cfo · test.ksnb |
| Kế toán trưởng nhóm (xem mọi công ty) | Kế toán trưởng nhóm | – | test.kttruong |
| KTTH (xem công ty mình) | KTTH – Phụ trách kế toán | Được giao công ty VHS | test.ktth |
| Kế toán viên (xem công ty mình) | Nhân viên kế toán | Được giao VHS; có quyền Kế toán viên (ghi sổ) ở phần mềm Kế toán | test.ketoan |
| Giám đốc (chỉ xem hóa đơn cổng thuế, thống kê tuần) | Giám đốc khối (màn hình phân quyền ghi "Giám đốc nhóm") | Được giao VHS | test.giamdoc |
| Kế toán sửa lỗi ở phần mềm Kế toán | Kế toán viên hoặc Kế toán trưởng ở phần mềm Kế toán | Được giao VHS ở phần mềm Kế toán | test.ketoan · test.ktth |
| Người duyệt phiếu Thanh toán đối tác có cảnh báo đỏ | Người duyệt chi theo tuyến (KTTH, Kế toán trưởng nhóm, CFO…) | Đến lượt mình trên phiếu | test.ktth |
| Người không được xem (thử chặn) | Ngân quỹ, Quản trị hệ thống | – | test.nganquy · test.it |

**Kịch bản thử nhanh:**

1. **Chuẩn bị:** phần mềm Kế toán local ([localhost:10086](http://localhost:10086)) đang chạy và đã kết nối với TIMORI ONE; công ty VHS có chứng từ ở phần mềm Kế toán (công ty chưa có chứng từ thì không được chấm điểm).
2. Đăng nhập test.ksnb → Tổng quan › Kiểm tra kế toán › tab Kiểm tra định kỳ (thứ Sáu) → chạy kiểm tra cho hôm nay; nếu trang báo thứ Sáu gần nhất "Chưa có kết quả" thì bấm Chạy bù. Mong đợi: có điểm, việc quá hạn, lỗi của từng công ty; lần chạy được lưu kèm người chạy.
3. test.ksnb tải phiếu thông báo lỗi PDF của VHS. Mong đợi: phiếu có danh sách lỗi, hạn khắc phục và ghi chú.
4. Đăng nhập test.ketoan ở phần mềm Kế toán → Tổng quan › Tổng quan Group → thẻ "Lỗi cần sửa" → mở chứng từ lỗi, sửa, bấm "Kiểm tra lại". Mong đợi: lỗi đã sửa biến mất khỏi thẻ.
5. Thử phạm vi xem: test.ktth thấy kết quả của VHS nhưng không có nút chạy, không tải được phiếu lỗi; test.giamdoc chỉ thấy tab "Hóa đơn cổng thuế · người bán rủi ro" và "Công việc theo tuần"; test.nganquy không có mục Kiểm tra kế toán trên menu.
6. test.kttruong → tab Công việc theo tuần → xem tuần hiện tại và tuần trước. Mong đợi: tuần trước là số liệu đã chốt, tuần hiện tại là số liệu trực tiếp.
