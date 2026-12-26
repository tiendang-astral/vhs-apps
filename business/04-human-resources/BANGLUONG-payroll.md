# Bảng lương `BANGLUONG`

> **Căn cứ:** Quy định Chủ tịch ngày 20/11/2026 và các bổ sung đến 20/12/2026; ghi chú họp chuẩn hoá nghiệp vụ tháng 12/2026 (cơ cấu Tập đoàn → Công ty → Phòng ban → Nhân sự, nghỉ phép); Bộ luật Lao động 2019, Luật BHXH 41/2024/QH15, Luật BHYT, Luật Việc làm, Luật Công đoàn 2024, Luật Thuế TNCN (theo ghi chú trong mã nguồn); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/paysheet.py`, `paycalc.py`, `accpayroll.py`, `hrreq.py`, `workflow.py`, `app/modules/payroll.py`; `Timori-ke-toan-app/payroll.mjs` · **Cập nhật:** 25/12/2026

**Mô tả:** Mỗi tháng, HCNS lập bảng lương cho từng công ty: chấm công, lấy ngày nghỉ đã duyệt và tạm ứng lương đã chi. Phần mềm tự tính bảo hiểm, thuế TNCN và thực lĩnh của từng người. Kế toán viên của công ty kiểm tra xong thì bảng lương thành một chứng từ Thanh toán lương và đi duyệt chi theo tuyến. Duyệt xong, bảng lương tự gửi sang phần mềm Kế toán để ghi sổ chi phí lương, rồi Ngân quỹ chi lương cho từng người. Thông tin lương của từng nhân viên (lương, phụ cấp, người phụ thuộc, tài khoản nhận lương…) cũng được khai và duyệt trong nghiệp vụ này.

---

## 1. Luồng hoạt động

```plantuml
@startuml BANGLUONG
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 300
skinparam swimlaneTitleFontSize 14

|Nhân viên HCNS|
start
repeat
  :Lập hoặc sửa bảng lương,\nchấm công, lấy ngày nghỉ\nvà tạm ứng lương;
  :Gửi kế toán viên kiểm tra;
  |Kế toán viên|
  :Kiểm tra bảng lương;
  if (Quyết định) then (Trả lại)
    :Bảng lương bị trả lại;
  else (Kiểm tra xong)
    :Tạo chứng từ\nThanh toán lương;
    |Người duyệt chi|
    :Duyệt theo tuyến\nKTTH → Kế toán trưởng\n→ CFO → Giám đốc;
    if (Trên 200 triệu?) then (Có)
      :KSNB và Chủ tịch\nduyệt thêm;
    else (Không)
    endif
    if (Quyết định) then (Từ chối)
      :Chứng từ bị từ chối;
    else (Đồng ý)
      |Phần mềm Kế toán|
      :Ghi sổ chi phí lương;
      |Ngân quỹ|
      :Chi lương cho từng người;
    endif
  endif
  |Nhân viên HCNS|
repeat while (Bị trả lại hoặc từ chối?) is (Có) not (Không)
:Bảng lương đã chi;
stop
@enduml
```

- Người duyệt chi từ chối ở bất kỳ bước nào (kể cả Ngân quỹ ở bước chi) thì bảng lương về Bị trả lại, HCNS sửa rồi gửi lại. Chi tiết từng bước duyệt chi ở CHUNGTU.
- Thông tin lương của từng nhân viên được khai trước, đi tuyến riêng (mục 2.2, R19).

## 2. Sơ đồ trạng thái

### 2.1. Bảng lương

```mermaid
stateDiagram-v2
    state "HCNS đang lập (draft)" as draft
    state "Chờ kế toán viên kiểm tra (check)" as check
    state "Đang duyệt chi (approving)" as approving
    state "Đã duyệt – chờ chi (approved)" as approved
    state "Đã chi lương (paid)" as paid
    state "Bị trả lại – HCNS sửa (rejected)" as rejected
    [*] --> draft: Lập
    draft --> check: Gửi kiểm tra
    check --> rejected: Trả lại
    check --> approving: Kiểm tra xong
    approving --> approved: Duyệt tới bước Ngân quỹ
    approving --> rejected: Từ chối
    approved --> paid: Chi lương
    approved --> rejected: Từ chối ở bước chi
    rejected --> check: Gửi lại
    draft --> [*]: Xoá
    paid --> [*]
```

- Chỉ bảng lương nháp chưa gửi lần nào mới xoá được.
- Mỗi lần kế toán viên kiểm tra xong là một chứng từ Thanh toán lương mới.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| HCNS đang lập | `draft` | HCNS đang chấm công, nhập số liệu |
| Chờ kế toán viên kiểm tra | `check` | HCNS đã gửi, chờ kế toán viên của công ty kiểm tra |
| Đang duyệt chi | `approving` | Chứng từ Thanh toán lương đang đi tuyến duyệt chi |
| Đã duyệt – chờ chi | `approved` | Đã duyệt xong, chờ Ngân quỹ chi; bảng lương đã gửi sang phần mềm Kế toán ghi sổ |
| Đã chi lương | `paid` | Ngân quỹ đã chi và ghi sổ chứng từ |
| Bị trả lại – HCNS sửa | `rejected` | Kế toán viên trả lại hoặc người duyệt chi từ chối; HCNS sửa và gửi lại |

### 2.2. Thông tin lương nhân viên

```mermaid
stateDiagram-v2
    state "Chờ Trưởng phòng HCNS (pending · hrh)" as hrh
    state "Chờ KTTH (pending · ktth)" as ktth
    state "Chờ Giám đốc (pending · dir)" as dir
    state "Đã duyệt (approved)" as approved
    state "Bị từ chối (rejected)" as rejected
    state "Đã rút lại (cancelled)" as cancelled
    [*] --> hrh: Nhân viên HCNS khai
    [*] --> ktth: Trưởng phòng HCNS khai
    hrh --> ktth: Duyệt
    ktth --> dir: Duyệt
    dir --> approved: Duyệt
    hrh --> rejected: Từ chối
    hrh --> cancelled: Rút lại
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

- Ở mọi bước đang chờ, người duyệt từ chối được và người khai rút lại được. Sơ đồ chỉ vẽ ở bước đầu.
- Bước chưa có người giữ thì bỏ qua; qua hết các bước thì thông tin lương có hiệu lực.
- Chủ tịch sửa thẳng thông tin lương, có hiệu lực ngay, không qua trạng thái nào.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ Trưởng phòng HCNS | `pending` · `hrh` | Nhân viên HCNS đã khai, chờ Trưởng phòng HCNS duyệt |
| Chờ KTTH | `pending` · `ktth` | Chờ KTTH của công ty duyệt |
| Chờ Giám đốc | `pending` · `dir` | Chờ Giám đốc của công ty duyệt |
| Đã duyệt | `approved` | Thông tin lương mới có hiệu lực |
| Bị từ chối | `rejected` | Người duyệt từ chối; thông tin cũ giữ nguyên |
| Đã rút lại | `cancelled` | Người khai rút lại trước khi được duyệt |

## 3. Quy tắc nghiệp vụ

*Lập bảng lương*

- **R1** Bảng lương tự gồm mọi người có hồ sơ nhân sự thuộc công ty và đang làm việc trong tháng, chấm sẵn công các ngày làm việc. Người không tính lương tại công ty kỳ này (ví dụ lương tính ở công ty khác) thì HCNS đánh dấu "Không tính lương kỳ này" kèm lý do. Người đó không bị chặn, nhưng kế toán viên và người duyệt vẫn thấy cảnh báo.
- **R2** Mỗi công ty mỗi tháng chỉ có một bảng lương. Chỉ sửa được khi bảng ở HCNS đang lập hoặc Bị trả lại. Hai người cùng sửa thì người lưu sau bị chặn và phải tải lại.
- **R3** Tham số tính lương (lương tối thiểu vùng, mức giảm trừ, biểu thuế…) có ngày hiệu lực. Lúc lập, bảng lương chốt bộ tham số có hiệu lực vào ngày cuối kỳ lương.
- **R4** Ngày nghỉ lấy theo đơn nghỉ đã duyệt (xem NGHIPHEP):
  - Nghỉ phép năm → nghỉ có lương. Nghỉ không lương → không lương. Nghỉ chế độ → ghi "Nghỉ chế độ", HCNS sửa thành đúng loại BHXH trả (ốm, con ốm, thai sản, tai nạn lao động) hoặc việc riêng có lương.
  - Nghỉ có giấy khám bệnh và nghỉ bù → tính nghỉ không lương ở công ty, theo quyết định họp.
  - Chấm nghỉ có lương mà không có đơn đã duyệt → tính nghỉ không lương.
  - Đơn đang chờ duyệt → giữ nguyên, chờ kết quả, báo HCNS biết.
  - Đơn bị từ chối mà vẫn nghỉ → tính không lương, ghi "Nghỉ không được đồng ý".
- **R5** Tạm ứng lương đã chi trong tháng (từ Đề nghị tạm ứng lương) được trừ vào thực lĩnh. Lấy lại nhiều lần vẫn ra đúng một khoản trừ.
- **R6** Trừ tạm ứng công tác không vượt dư tạm ứng của người đó tại công ty. Dư tạm ứng là số tạm ứng công tác đã ghi sổ còn nợ công ty, trừ phần đang nằm trên bảng lương khác chưa chi xong.
- **R7** Lương đóng BH trên bảng phải khớp mức đóng đã duyệt ở hồ sơ nhân sự theo đúng tháng. Người đang thử việc phải để hợp đồng thử việc (xem BHXH).
- **R8** Bảng lương còn Lỗi thì không gửi được. Lỗi gồm:
  - Người đang làm việc chưa có trong bảng.
  - Người nghỉ việc còn giữ thiết bị chưa bàn giao (xem THIETBI).
  - Lệch khai báo bảo hiểm đã duyệt.
  - Chưa có thông tin lương.
  - Lương đóng BH thấp hơn lương tối thiểu vùng; lương thử việc dưới 85%.
  - Khấu trừ khác chưa ghi lý do; trừ tạm ứng vượt dư; thực lĩnh âm.
  - Không ai trong bảng có thực lĩnh.

*Kiểm tra và duyệt chi*

- **R9** Người gửi không tự kiểm tra bảng lương của mình. Kế toán viên trả lại phải ghi lý do.
- **R10** Tuyến duyệt chi:
  - Tổng thực lĩnh đến 200 triệu đồng: Kế toán viên kiểm tra → KTTH → Kế toán trưởng → CFO → Giám đốc → Ngân quỹ chi.
  - Trên 200 triệu đồng: Kế toán viên kiểm tra → KTTH → Kế toán trưởng → CFO → KSNB → Giám đốc → Chủ tịch → Ngân quỹ chi.
  - Ngưỡng 200 triệu là ngưỡng riêng cho lương. Công ty chưa có Kế toán trưởng thì bỏ bước đó; chưa có Giám đốc thì Chủ tịch duyệt thay.

*Thông tin lương nhân viên*

- **R11** Thông tin lương HCNS khai chỉ có hiệu lực khi duyệt xong:
  - Bảng lương đang lập vẫn dùng số cũ. Người đang có thay đổi chờ duyệt thì bảng lương cảnh báo "đang dùng số cũ".
  - Duyệt sau khi đã lập bảng → dòng trên bảng giữ số cũ. HCNS sửa tay trên dòng, hoặc xoá dòng rồi bấm "Thêm nhân viên còn thiếu" để lấy số mới.
- **R12** Mỗi tài khoản nhận lương và mỗi MST / CCCD chỉ thuộc một nhân viên. Tài khoản nhận lương không được trùng tài khoản của đối tác, trừ khi đối tác đó chính là nhân viên này.
- **R13** Cam kết 08 (mẫu 08/CK-TNCN) là cam kết của người chỉ có thu nhập ở một nơi và dưới mức chịu thuế, để không bị khấu trừ 10%. Cam kết chỉ có giá trị trong năm cam kết. Sang năm mới phải có bản mới hoặc bỏ chọn.

*Ghi sổ và phạm vi*

- **R14** Phần mềm Kế toán chỉ nhận bảng lương đã duyệt ở TIMORI ONE, ghi một chứng từ hạch toán vào ngày cuối kỳ lương. Phần mềm Kế toán không cho lập bảng lương, không cho sửa thông tin lương nữa.

  | Nội dung | Nợ | Có |
  |---|---|---|
  | Tổng thu nhập từng người | Tài khoản chi phí lương của nhân viên (mặc định 6421) | 334 |
  | Bảo hiểm người lao động trừ | 334 | 3383, 3384, 3386 |
  | Thuế TNCN khấu trừ | 334 | 3335 |
  | Đoàn phí | 334 | 3388 |
  | Trừ tạm ứng công tác | 334 | 141 |
  | Khấu trừ khác | 334 | 1388 |
  | Bảo hiểm doanh nghiệp đóng, kinh phí công đoàn | Tài khoản chi phí lương | 3383, 3384, 3386, 3382 |

  Khi Ngân quỹ chi, chứng từ chi ghi trả lương từng người (Nợ 334, Có 111 hoặc 112) theo CHUNGTU.
- **R15** Chủ tịch luôn tính đủ công, không chấm công.
- **R16** Nộp bảo hiểm, thuế TNCN cho Nhà nước không lập ở đây mà ở Thanh toán đối tác.

*Cách tính*

- **R17** Phần mềm tính cho từng dòng như sau:

  | Khoản | Cách tính |
  |---|---|
  | Tỷ lệ công | Ngày công chia công chuẩn, tối đa 3 lần. Ngày công gồm ngày làm, nghỉ có lương, lễ tết. Đi làm ngày lễ được cộng thêm 300% |
  | Lương | Lương cơ bản × tỷ lệ công × % hưởng lương |
  | Năng suất, ăn trưa, điện thoại | Mức tháng × tỷ lệ công × % hưởng lương; năng suất nhân thêm % KPI |
  | Phụ cấp cố định | Mức tháng × tỷ lệ công, tối đa bằng mức tháng (làm thêm không cộng) |
  | Tổng thu nhập | Các khoản trên cộng thưởng |
  | Bảo hiểm người lao động trừ | BHXH 8%, BHYT 1,5% trên lương đóng BH, tối đa 20 lần mức tham chiếu; BHTN 1%, tối đa 20 lần lương tối thiểu vùng. Không đóng tháng nghỉ không lương hoặc hưởng BHXH từ 14 ngày |
  | Bảo hiểm doanh nghiệp đóng | BHXH 17%, tai nạn lao động theo tỷ lệ trên bảng, BHYT 3%, BHTN 1%; kinh phí công đoàn 2% khi HCNS chọn trích |
  | Đoàn phí | Đoàn viên: 0,5% lương đóng BH, tối đa 10% mức tham chiếu |
  | Thu nhập chịu thuế | Tổng thu nhập trừ phần không chịu thuế (ăn trưa trong mức miễn, điện thoại, phụ cấp không chịu thuế) |
  | Thuế TNCN | Người không cư trú: 20%. HĐLĐ: luỹ tiến 5 bậc trên thu nhập chịu thuế trừ giảm trừ bản thân 15,5 triệu, mỗi người phụ thuộc 6,2 triệu và bảo hiểm người lao động. Loại khác: 10% khi thu nhập từ 2 triệu (từ 01/7/2026 là 5 triệu), trừ người có cam kết 08 |
  | Thực lĩnh | Tổng thu nhập trừ bảo hiểm người lao động, đoàn phí, thuế, trừ tạm ứng công tác, khấu trừ khác, tạm ứng lương đã chi |

  Tham số đang dùng: miễn thuế tiền ăn trưa 730.000 đồng, từ 01/7/2026 là 1.200.000 đồng. Mức tham chiếu (thay lương cơ sở, làm trần đóng BHXH, BHYT) từ 01/7/2026 là 2.530.000 đồng. Lương tối thiểu vùng 2026 là 5.310.000 / 4.730.000 / 4.140.000 / 3.700.000 đồng. Biểu luỹ tiến: đến 10 triệu 5%, đến 30 triệu 10%, đến 60 triệu 20%, đến 100 triệu 30%, trên 100 triệu 35%.
- **R18** Khác nhau theo loại hợp đồng:

  | | HĐLĐ từ 3 tháng hoặc không thời hạn | Thử việc | HĐLĐ từ 1 đến dưới 3 tháng | Dưới 1 tháng, khoán việc, cộng tác viên |
  |---|---|---|---|---|
  | Đóng bảo hiểm bắt buộc | Có | Không | Có | Không |
  | Thuế TNCN (người cư trú) | Luỹ tiến sau giảm trừ | Khấu trừ 10% | Khấu trừ 10% | Khấu trừ 10% |
  | % hưởng lương | 100% | 85% đến 100%; tháng hết thử việc tính bình quân theo ngày | 100% | 100% |
  | Khi hết thử việc | – | Từ tháng hết thử việc tự tính là HĐLĐ, đóng bảo hiểm theo mức đã duyệt | – | – |

*Tuyến duyệt thông tin lương và quyền*

- **R19** Tuyến duyệt thông tin lương:
  - Nhân viên HCNS khai: Trưởng phòng HCNS → KTTH → Giám đốc.
  - Trưởng phòng HCNS khai: KTTH → Giám đốc.
  - Chủ tịch khai: không cần duyệt, có hiệu lực ngay. Thông tin lương của Chủ tịch do Trưởng phòng HCNS khai, có hiệu lực ngay.
- **R20** Quyền theo vai trò:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Nhân viên HCNS | Lập, sửa, gửi, xoá bảng lương nháp của công ty mình được giao; khai thông tin lương (chờ duyệt); đính kèm bản cam kết 08 | Bảng lương, thông tin lương công ty mình |
  | Trưởng phòng HCNS | Như Nhân viên HCNS, cho mọi công ty; lập thay phải ghi lý do khi công ty có Nhân viên HCNS khác; duyệt bước Trưởng phòng HCNS; khai thông tin lương của Chủ tịch; lấy thông tin lương từ phần mềm Kế toán | Mọi bảng lương |
  | Kế toán viên, KTTH | Kiểm tra bảng lương của công ty mình: trả lại hoặc kiểm tra xong. KTTH còn duyệt bước KTTH của thông tin lương | Bảng lương công ty mình |
  | Giám đốc | Duyệt bước Giám đốc của thông tin lương và của chứng từ Thanh toán lương | Bảng lương công ty mình |
  | Kế toán trưởng | Duyệt bước Kế toán trưởng của chứng từ Thanh toán lương | Bảng lương công ty mình |
  | Chủ tịch | Sửa thẳng thông tin lương; chọn công ty nhận lương của mình; lấy thông tin lương từ phần mềm Kế toán; duyệt chi bảng trên 200 triệu | Mọi bảng lương |
  | CFO, KSNB | Duyệt bước của mình trên chứng từ Thanh toán lương | Mọi bảng lương |
  | Ngân quỹ | Chi lương (xem CHUNGTU) | Chứng từ chờ chi |
  | Nhân viên | – | Ước tính tổng thu nhập, bảo hiểm trừ, thuế và thực lĩnh của chính mình; không xem lương cơ bản, phụ cấp |
  | Quản trị hệ thống | – | Không xem bảng lương và số liệu lương |

**Đề xuất**

- **D1** *Chưa đúng* — R10, R19, R20: hiện tuyến duyệt dùng vai trò "Giám đốc khối" và "Kế toán trưởng nhóm" gắn với một nhóm công ty. Cơ cấu mới không còn cấp nhóm, nên cần lấy Giám đốc và Kế toán trưởng được giao cho chính công ty của bảng lương. Cần BA xác nhận Kế toán trưởng là của từng công ty hay của Tập đoàn.
- **D2** *Chưa đúng* — R4: hiện nghỉ bù được chấm "Nghỉ bù" và tính là nghỉ có lương; chưa có loại nghỉ có giấy khám bệnh riêng (đang gộp trong Nghỉ chế độ). Cần chấm cả hai là nghỉ không lương ở công ty theo quyết định họp. Nghỉ ốm có giấy khám hưởng chế độ BHXH thì vẫn chấm loại BHXH trả để báo cơ quan BHXH. Cần kiểm tra lại với quy định hiện hành về nghỉ bù khi làm thêm giờ.
- **D3** *Chưa đúng* — R19: hiện không chặn người duyệt tự duyệt thông tin lương của chính mình (ví dụ KTTH hoặc Giám đốc duyệt lương của mình). Cần áp dụng như mức đóng BHXH: người được khai không duyệt cho mình, bước đó chuyển Chủ tịch.
- **D4** *Chưa đúng* — R19: hiện công ty chưa có Giám đốc thì bỏ bước đó, thông tin lương có hiệu lực khi KTTH duyệt. Cần chuyển bước cuối cho Chủ tịch, giống tuyến duyệt chi (R10).
- **D5** *Bổ sung* — Đưa các giá trị đang cố định thành tham số cấu hình có ngày hiệu lực, theo cách ERP làm (Odoo Payroll: Salary Rule Parameters; MISA AMIS Tiền lương: thiết lập tham số và công thức): tỷ lệ bảo hiểm, ngưỡng 200 triệu, công chuẩn mặc định, mức thử việc tối thiểu 85%, ngưỡng khấu trừ 30%. Chỉ Chủ tịch hoặc Kế toán trưởng sửa, có lịch sử. Lý do: hiện đổi luật hoặc chính sách phải sửa phần mềm.
- **D6** *Bổ sung* — Khoá kỳ lương: sau khi Đã chi lương, mọi chấm công, đơn nghỉ, tạm ứng thuộc tháng đó không đổi được nữa; sai thì điều chỉnh ở kỳ sau bằng dòng truy lĩnh hoặc truy thu (Odoo, SAP đều làm theo cách này). Lý do: đơn nghỉ hoặc chấm công sửa sau khi chi sẽ làm số liệu lệch với số đã chi.

## 4. Edge case

*Khi lập và gửi*

- **E1** Người được điều chuyển công ty trong tháng → mỗi công ty tính theo khoảng ngày làm ở công ty đó, với mã nhân viên của công ty đó. Đi rồi về lại cùng công ty trong một tháng vẫn chỉ một dòng.
- **E2** Nhân viên chưa có thông tin lương ở TIMORI ONE → khi lập bảng, phần mềm thử lấy thông tin lương ở phần mềm Kế toán; vẫn chưa có thì báo Lỗi (R8).
- **E3** Kho thiết bị lỗi khi kiểm tra thiết bị chưa bàn giao → báo Lỗi, chặn gửi cho an toàn.
- **E4** Bảng lương không trích kinh phí công đoàn mà có người đóng bảo hiểm → cảnh báo, hỏi Kế toán trưởng trước khi gửi.
- **E5** Trừ tạm ứng công tác quá 30% thực lĩnh → cảnh báo cần thoả thuận của người lao động (Bộ luật Lao động Điều 102).
- **E14** Người nghỉ việc giữa tháng → tính theo số ngày làm thực tế tới ngày nghỉ; bảng lương cờ "đã nghỉ trước tháng lương" nếu ngày nghỉ trước kỳ (xem NGHIVIEC).

*Khi kiểm tra, duyệt chi và ghi sổ*

- **E6** Công ty chỉ có KTTH, không có kế toán viên → KTTH vẫn kiểm tra được và phải được báo có bảng lương chờ kiểm tra.
- **E7** Hai kế toán viên cùng bấm "Kiểm tra xong" một lúc → chỉ lần đầu có hiệu lực, chỉ một chứng từ Thanh toán lương.
- **E8** Phần mềm Kế toán chưa kết nối hoặc lỗi khi gửi bảng lương → bảng lương ghi "chưa ghi sổ được"; phần mềm gửi lại ở lần đồng bộ sau.
- **E9** Phần mềm Kế toán chưa có nhân viên trên bảng lương → bên đó đồng bộ hồ sơ nhân sự rồi thử lại; vẫn thiếu thì từ chối nhận và báo tên người thiếu.
- **E10** Tháng đó phần mềm Kế toán đã có bảng lương lập riêng đang duyệt hoặc đã ghi sổ, hoặc kỳ đã khoá sổ → phần mềm Kế toán từ chối nhận.
- **E11** Bị từ chối sau khi phần mềm Kế toán đã ghi sổ (ví dụ Ngân quỹ trả lại ở bước chi):
  - Kỳ chưa khoá sổ → phần mềm Kế toán huỷ chứng từ lương, chờ bản duyệt lại.
  - Kỳ đã khoá sổ → giữ nguyên chứng từ, ghi nhật ký để Kế toán trưởng xử lý.
- **E12** HCNS sửa và gửi lại sau khi bị từ chối → phần mềm Kế toán thay bảng cũ bằng bản mới.

*Thông tin lương*

- **E13** Người đã có cam kết 08 từ trước nhưng chưa có bản scan → không bị chặn khi sửa mục khác; danh sách ghi "Cam kết 08 chưa có bản scan".

**Đề xuất**

- **D7** *Chưa đúng* — E6: hiện thông báo "Bảng lương chờ kiểm tra" chỉ gửi kế toán viên, KTTH không được báo. Cần gửi cả KTTH của công ty.
- **D8** *Chưa đúng* — E7: hiện hai lần bấm cùng lúc có thể tạo hai chứng từ Thanh toán lương cho một bảng lương. Cần chặn lần thứ hai, báo bảng đã được kiểm tra.
- **D9** *Bổ sung* — Người duyệt chi nghỉ việc hoặc bị khoá khi chứng từ Thanh toán lương đang chờ → chuyển cho cấp trên của người đó theo cơ cấu tổ chức (quyết định họp với việc giao), không có thì Chủ tịch. Lý do: lương kẹt duyệt là chậm trả lương, vi phạm hạn trả lương.
- **D10** *Bổ sung* — Phép năm dư cuối năm được giữ ở dữ liệu năm đó (quyết định họp), không tự cộng sang năm sau và không tự quy ra tiền trên bảng lương. Khi người lao động nghỉ việc, số phép chưa nghỉ được HCNS đưa vào khoản thanh toán phép trên bảng lương tháng cuối (Bộ luật Lao động Điều 113). Lý do: hiện bảng lương chưa có khoản này. Cần kiểm tra lại với quy định hiện hành.

## 5. Input & Output

### 5.1. Bảng lương

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Công ty | Công ty trả lương | Bắt buộc; công ty HCNS được giao; Trưởng phòng HCNS chọn được mọi công ty | VHS |
| Kỳ lương | Tháng tính lương | Bắt buộc; mỗi công ty mỗi tháng một bảng | 12/2026 |
| Công chuẩn | Số ngày công của tháng | Không bắt buộc; 1 đến 31; mặc định là số ngày thứ Hai đến thứ Sáu trong tháng | 23 |
| Tỷ lệ bảo hiểm tai nạn lao động – bệnh nghề nghiệp | Tỷ lệ doanh nghiệp đóng | Không bắt buộc; 0 đến 1%; mặc định 0,5% | 0,5% |
| Trích kinh phí công đoàn 2% | Doanh nghiệp có trích hay không | Không bắt buộc; HCNS chọn thì mới trích | Có |
| Lý do lập thay | Khi Trưởng phòng HCNS lập hoặc gửi thay | Ít nhất 10 ký tự; chỉ bắt buộc khi công ty có Nhân viên HCNS khác | Nhân viên HCNS nghỉ phép |
| Chấm công theo ngày | Ký hiệu từng ngày | Không bắt buộc; đủ số ngày của tháng; chỉ nhận ký hiệu trong bảng ký hiệu chấm công | 1, NP, KL, LT |
| Ngày công | Tổng ngày công | Tự tính từ chấm công; nhập tay khi không chấm theo ngày | 22 |
| Lương cơ bản, năng suất, phụ cấp, lương đóng BH, người phụ thuộc | Số liệu của dòng | Lấy sẵn từ thông tin lương, sửa được trên dòng | 12.000.000 đ |
| % KPI | Hệ số năng suất | Không bắt buộc; 0 đến 200%; mặc định 100% | 110% |
| Thưởng | Thưởng trong tháng | Không bắt buộc; không âm | 2.000.000 đ |
| % hưởng lương | Tỷ lệ lương thử việc | Chỉ cho người thử việc; 85% đến 100% (Bộ luật Lao động Điều 26) | 85% |
| Trừ tạm ứng công tác | Khoản trừ vào lương | Không bắt buộc; theo R6 | 1.500.000 đ |
| Khấu trừ khác | Khoản trừ khác | Lớn hơn 0 thì phải ghi lý do (Bộ luật Lao động Điều 127) | 500.000 đ, bồi thường làm hỏng thiết bị |
| Không tính lương kỳ này | Loại người khỏi bảng | Ghi lý do ít nhất 5 ký tự | Lương tính ở công ty khác |
| Tài khoản chi trả | Tài khoản tiền của công ty | Bắt buộc khi gửi; tài khoản của chính công ty | Vietcombank VHS |
| Ngày chi trả | Ngày dự kiến trả | Bắt buộc khi gửi | 05/01/2027 |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Danh sách kiểm tra | Mỗi khi mở bảng lương đang lập hoặc chờ kiểm tra | Mức Lỗi chặn gửi (R8); mức Cảnh báo và Thông tin để HCNS, kế toán viên xem |
| Cờ cho người duyệt | Mỗi khi mở bảng lương | Người mới, vừa đổi tài khoản nhận lương, lương lệch hơn 10% so với tháng trước, đã nghỉ trước tháng lương, chưa có hoặc trùng tài khoản nhận lương |
| Thông báo chờ kiểm tra | Khi HCNS gửi | Kế toán viên của công ty |
| Chứng từ Thanh toán lương | Khi kế toán viên kiểm tra xong | Một chứng từ cho cả bảng, kèm danh sách từng người và ghi chú cho người duyệt (người cần kiểm tra, người không tính lương kỳ này, thưởng, tạm ứng) |
| Bảng lương gửi phần mềm Kế toán | Khi chứng từ duyệt tới bước Ngân quỹ; gửi lại nếu lần trước lỗi | Phần mềm Kế toán ghi sổ chi phí lương và báo lại số chứng từ |
| Lịch sử | Mỗi thao tác | Ai làm, lúc nào, ghi chú |

### 5.2. Thông tin lương nhân viên

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Loại hợp đồng | Quyết định cách tính bảo hiểm, thuế (R18) | Bắt buộc; phải khớp khai báo thử việc đã duyệt ở hồ sơ nhân sự | HĐLĐ từ 3 tháng |
| Đóng bảo hiểm bắt buộc, cư trú, đoàn viên công đoàn | Cờ tính lương | Không bắt buộc; Có / Không; cư trú mặc định Có | Có, Có, Không |
| Vùng lương tối thiểu | Vùng của nơi làm việc | Không bắt buộc; vùng 1 đến 4 | Vùng 1 |
| Lương cơ bản, năng suất, ăn trưa, điện thoại, phụ cấp chịu thuế, phụ cấp không chịu thuế | Mức tháng | Không bắt buộc; không âm | 10.000.000 đ |
| Lương đóng BH | Mức đóng bảo hiểm | Phải khớp mức đóng đã duyệt (xem BHXH) | 6.812.000 đ |
| Người phụ thuộc | Số người giảm trừ gia cảnh | Không bắt buộc; 0 đến 30 | 2 |
| Chấm công | Có chấm công theo ngày hay không | Không chấm công thì tính đủ công cả tháng | Có |
| MST / CCCD | Mã số thuế cá nhân | Không bắt buộc; không trùng với người khác | 001099012345 |
| Số tài khoản nhận lương, ngân hàng | Nơi nhận lương | Chỉ gồm 6 đến 20 chữ số; có số tài khoản thì phải chọn ngân hàng; theo R12 | 0123456789, Vietcombank |
| Mã số BHXH | Mã tham gia bảo hiểm | Không bắt buộc; 12 chữ số (số định danh) hoặc 10 chữ số (mã cũ) | 0123456789 |
| Cam kết 08/CK-TNCN | Không khấu trừ 10% (R13) | Bật thì phải có bản scan đã ký (PDF hoặc ảnh, tối đa 10 MB) và năm cam kết (năm trước, năm nay hoặc năm sau); đổi năm phải có bản scan mới | 2026 |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Thông báo chờ duyệt, kết quả | Khi khai, chuyển bước, duyệt xong, từ chối | Người giữ bước tiếp theo; người khai |
| Ước tính lương một tháng đủ công | Khi xem thông tin lương | HCNS xem đủ; nhân viên chỉ xem tổng thu nhập, bảo hiểm trừ, thuế và thực lĩnh của mình |
| Ghi nhận tăng lương | Khi duyệt xong với lương cơ bản cộng năng suất cao hơn trước | Dashboard HCNS, mục khen thưởng – tăng lương |
| Nhắc cam kết 08 | 7 ngày trước 31/12, hoặc khi HCNS bấm nhắc | HCNS và từng người có cam kết |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| ├ Bảng lương | Lập, chấm công, lấy ngày nghỉ và tạm ứng, gửi kiểm tra, trả lại, kiểm tra xong, xoá, xem |
| ├ Thông tin lương nhân viên | Khai thông tin lương, đính kèm cam kết 08, nhắc cam kết 08, lấy thông tin lương từ phần mềm Kế toán |
| └ Bàn làm việc HCNS › tab Trả lương | Xem tổng hợp trả lương theo tháng |
| **Đề nghị** | |
| └ Việc chờ tôi duyệt | Duyệt, từ chối thông tin lương |
| **Nghiệp vụ** | |
| └ Chứng từ chờ tôi xử lý | Duyệt chi, chi lương (xem CHUNGTU) |
| **Công việc & Nghỉ phép** | |
| └ Việc của tôi › thẻ Thông tin lương của tôi | Xem ước tính thực lĩnh của mình |
| **TSCĐ & Tiền lương** *(phần mềm Kế toán)* | |
| └ Bảng lương | Xem bảng lương nhận từ TIMORI ONE, ghi sổ chi phí lương |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập bảng lương, khai thông tin lương | Nhân viên HCNS | Được giao công ty (VHS) | test.hcns |
| Duyệt thông tin lương bước Trưởng phòng HCNS | Trưởng phòng HCNS | Phụ trách mọi công ty | test.truonghcns |
| Kiểm tra bảng lương | Kế toán viên | Được giao công ty | test.ketoan |
| Duyệt thông tin lương bước KTTH; duyệt chi bước KTTH | KTTH | Được giao công ty | test.ktth |
| Duyệt chi bước Kế toán trưởng | Kế toán trưởng | Được giao công ty | test.kttruong |
| Duyệt chi bước CFO | CFO | – | test.cfo |
| Duyệt chi bước KSNB (bảng trên 200 triệu) | Kiểm soát nội bộ | – | test.ksnb |
| Duyệt thông tin lương bước cuối; duyệt chi bước Giám đốc | Giám đốc | Được giao công ty | test.giamdoc |
| Duyệt chi bước Chủ tịch (bảng trên 200 triệu) | Chủ tịch | – | test.chutich |
| Chi lương | Ngân quỹ – Thanh toán | – | test.nganquy |
| Nhân viên xem ước tính lương của mình | Nhân viên | Có thông tin lương đã duyệt | test.nhanvien |

**Kịch bản thử nhanh:**

1. Chuẩn bị: đăng nhập test.hcns → Nhân sự › Thông tin lương nhân viên → khai thông tin lương (lương, tài khoản nhận lương) cho test.nhanvien và test.nhanvien2 → test.truonghcns, test.ktth, test.giamdoc lần lượt duyệt ở Đề nghị › Việc chờ tôi duyệt. Công ty VHS cần có ít nhất một tài khoản ngân hàng để chọn khi chi lương (bản local đã có).
2. Đăng nhập test.hcns → Nhân sự › Bảng lương → lập bảng lương VHS tháng này, lấy ngày nghỉ đã duyệt; người chưa có thông tin lương thì bấm "Không tính lương kỳ này…" và ghi lý do → chọn tài khoản, ngày chi → Gửi kế toán viên kiểm tra.
3. Đăng nhập test.ketoan → Việc chờ tôi duyệt → mở bảng lương → Kiểm tra xong. Kết quả: có chứng từ Thanh toán lương ở Nghiệp vụ › Thanh toán lương.
4. Lần lượt đăng nhập test.ktth, test.kttruong, test.cfo, test.giamdoc → Nghiệp vụ › Chứng từ chờ tôi xử lý → duyệt chứng từ (bảng dưới 200 triệu).
5. Đăng nhập test.nganquy → Nghiệp vụ › Chứng từ chờ tôi xử lý → xác nhận đã chi, ghi số UNC. Kết quả: bảng lương chuyển "Đã chi lương"; cột Phần mềm kế toán hiện "Đã ghi sổ" hoặc báo lỗi nếu chưa kết nối.
6. Đăng nhập test.nhanvien → Công việc & Nghỉ phép › Việc của tôi → thẻ "Thông tin lương của tôi" → Hiện số.
