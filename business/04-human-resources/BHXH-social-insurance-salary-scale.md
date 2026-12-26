# Thang lương và mức đóng BHXH `BHXH`

> **Căn cứ:** Quy định Chủ tịch ngày 17/11, 27/11 và 01/12/2026 (thang lương đóng BHXH ban hành 01/12/2026); ghi chú họp chuẩn hoá nghiệp vụ tháng 12/2026 (cơ cấu Tập đoàn → Công ty → Phòng ban → Nhân sự); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/inslevel.py`, `hrreq.py`, `insurance.py` · **Cập nhật:** 25/12/2026

**Mô tả:** Chủ tịch ban hành thang lương đóng BHXH dùng chung cho cả Tập đoàn, gồm 9 chức danh, mỗi chức danh 15 bậc. Khi khai nhân viên, HCNS chọn chức danh và bậc để lấy mức lương đóng bảo hiểm. Nếu dùng mức khác thang (ví dụ giữ mức đã đóng ở công ty cũ) hoặc không đóng bảo hiểm thì phải ghi lý do. Muốn đổi mức đóng đã được duyệt (tăng hằng năm, đổi bậc…) thì Trưởng phòng HCNS và Giám đốc công ty duyệt, và phải ghi tháng bắt đầu áp dụng. Bảng lương chỉ tính bảo hiểm theo mức đã duyệt.

---

## 1. Luồng hoạt động

```plantuml
@startuml BHXH
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 300

|Chủ tịch|
start
:Ban hành hoặc sửa thang lương;
|Nhân viên HCNS|
:Khai hoặc đổi mức đóng\ncho nhân viên;
if (Loại khai báo?) then (Nhân viên mới)
  :Duyệt theo tuyến khai\nnhân viên mới (xem HOSONS);
else (Người đã có hồ sơ)
  |Trưởng phòng HCNS|
  :Xem xét;
  if (Quyết định) then (Từ chối)
    :Khai báo bị từ chối,\ngiữ mức cũ;
    stop
  else (Duyệt)
  endif
  if (Đổi mức đã duyệt?) then (Có)
    |Giám đốc|
    :Xem xét;
    if (Quyết định) then (Từ chối)
      :Khai báo bị từ chối,\ngiữ mức cũ;
      stop
    else (Duyệt)
    endif
  else (Không, mức lần đầu)
  endif
endif
|Nhân viên HCNS|
:Mức mới có hiệu lực\ntừ tháng áp dụng;
:Lập bảng lương theo\nmức đã duyệt (xem BANGLUONG);
|Phần mềm Kế toán|
:Nhận mức đóng, thống kê\nngười tham gia BHXH;
stop
@enduml
```

## 2. Sơ đồ trạng thái

Vòng đời của một khai báo đổi mức đóng bảo hiểm.

```mermaid
stateDiagram-v2
    state "Chờ Trưởng phòng HCNS (pending · hrh)" as hrh
    state "Chờ Giám đốc (pending · dir)" as dir
    state "Chờ Chủ tịch (pending · chair)" as chair
    state "Đã duyệt (approved)" as approved
    state "Bị từ chối (rejected)" as rejected
    state "Đã rút lại (cancelled)" as cancelled
    [*] --> hrh: Nhân viên HCNS khai
    [*] --> dir: Trưởng phòng HCNS khai
    hrh --> dir: Duyệt
    hrh --> chair: Duyệt (không có Giám đốc)
    dir --> approved: Duyệt
    chair --> approved: Duyệt
    hrh --> rejected: Từ chối
    hrh --> cancelled: Rút lại
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

- Ở mọi bước đang chờ, người duyệt từ chối được và người khai rút lại được. Sơ đồ chỉ vẽ ở bước đầu.
- Chủ tịch duyệt thay được ở mọi bước khi mở chi tiết.
- Khai báo bị từ chối hoặc đã rút lại không mở lại được. Muốn đổi thì khai mới.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ Trưởng phòng HCNS | `pending` · `hrh` | Nhân viên HCNS đã khai, chờ Trưởng phòng HCNS duyệt |
| Chờ Giám đốc | `pending` · `dir` | Chờ Giám đốc của công ty duyệt |
| Chờ Chủ tịch | `pending` · `chair` | Công ty chưa có Giám đốc, hoặc Giám đốc chính là người được đổi mức; chờ Chủ tịch duyệt |
| Đã duyệt | `approved` | Mức mới đã ghi vào hồ sơ, kèm tháng áp dụng |
| Bị từ chối | `rejected` | Người duyệt từ chối, có ghi lý do; mức cũ giữ nguyên |
| Đã rút lại | `cancelled` | Người khai rút lại trước khi được duyệt |

## 3. Quy tắc nghiệp vụ

- **R1** Thang lương đóng BHXH dùng chung cho mọi công ty trong Tập đoàn:
  - Mỗi công ty còn có bảng mức đóng theo vị trí công việc. Bảng này có từ trước thang lương và vẫn dùng được.
  - Sửa thang lương không tự đổi mức đóng của người đã được duyệt. Muốn đổi thì khai đổi mức cho từng người.
  - Mức của mỗi bậc phải cao hơn bậc liền dưới và thấp hơn bậc liền trên của cùng chức danh.
  - Không mức nào được thấp hơn 3.700.000 đồng (lương tối thiểu vùng IV từ 01/01/2026).
- **R2** Nếu chưa khai ngày bắt đầu đóng: tháng hết thử việc còn từ 14 ngày làm việc (thứ Hai đến thứ Bảy) trở lên thì đóng từ tháng đó, ngược lại đóng từ tháng sau.
- **R3** Tuyến duyệt mức đóng:
  - Nhân viên mới (Nhân viên HCNS hoặc Trưởng phòng HCNS khai): đi theo tuyến khai nhân viên mới Trưởng phòng HCNS → KTTH → Giám đốc (xem HOSONS).
  - Người đã có hồ sơ, khai mức lần đầu, Nhân viên HCNS khai: Trưởng phòng HCNS duyệt.
  - Đổi mức đã duyệt, Nhân viên HCNS khai: Trưởng phòng HCNS → Giám đốc.
  - Đổi mức đã duyệt, Trưởng phòng HCNS khai: chỉ Giám đốc duyệt.
  - Chủ tịch khai thì không cần duyệt, có hiệu lực ngay. Sửa thang lương, bảng mức đóng theo vị trí cũng không cần duyệt.
  - Người được đổi mức không được duyệt cho chính mình. Nếu Giám đốc chính là người được đổi mức, hoặc công ty chưa có Giám đốc, thì Chủ tịch duyệt bước cuối.
  - Chưa có Trưởng phòng HCNS thì bỏ bước đó. Cả tuyến không có ai duyệt thì khai báo có hiệu lực ngay.
  - Chỉ chọn lại chức danh, bậc mà mức đóng không đổi thì không tính là đổi mức.
  - Người duyệt từ chối phải ghi lý do.
- **R4** Mỗi người chỉ có một khai báo đổi mức đóng đang chờ duyệt. Khi đang có thì không khai mới được, phải chờ duyệt xong hoặc người khai rút lại.
- **R5** Mức mới chỉ áp dụng từ tháng đã khai, các tháng trước vẫn tính theo mức cũ:
  - Để trống tháng áp dụng thì lấy tháng hiện tại.
  - Lùi tối đa 1 tháng vì bảng lương các tháng trước đã chốt. Khai trước tối đa 12 tháng.
- **R6** Thông tin lương và bảng lương phải ghi đúng mức đã duyệt theo từng tháng. Bảng lương lệch mức thì không gửi được (xem BANGLUONG).
- **R7** Quyền theo vai trò:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Nhân viên HCNS | Khai, đổi mức đóng cho người thuộc công ty mình được giao (phải chờ duyệt) | Thang lương, bảng mức đóng theo vị trí |
  | Trưởng phòng HCNS | Khai, sửa, bỏ vị trí trong bảng mức đóng của mọi công ty; duyệt ở bước Trưởng phòng HCNS; khai đổi mức (đi thẳng tới bước Giám đốc) | Như Nhân viên HCNS, mọi công ty |
  | Giám đốc | Duyệt hoặc từ chối đổi mức đóng của người thuộc công ty mình | Thang lương, bảng vị trí của công ty mình |
  | KTTH | Duyệt mức đóng của nhân viên mới ở bước KTTH (xem HOSONS) | Thang lương, bảng vị trí của công ty mình |
  | Chủ tịch | Sửa thang lương; khai bảng vị trí của mọi công ty; khai hoặc đổi mức đóng, có hiệu lực ngay; duyệt thay ở mọi bước | Tất cả |
  | Quản trị hệ thống | – | Không xem |

**Đề xuất**

- **D1** *Chưa đúng* — R3, R7: hiện bước Giám đốc lấy theo vai trò "Giám đốc khối", gắn với một nhóm công ty. Cơ cấu mới không còn cấp nhóm, nên cần lấy Giám đốc của công ty ký hợp đồng lao động với người được đổi mức.
- **D2** *Bổ sung* — Thang lương cần có phiên bản và ngày hiệu lực, theo cách ERP làm (SAP: bảng thang lương có thời hạn hiệu lực, Odoo: cấu trúc lương theo phiên bản). Mỗi lần ban hành tạo một phiên bản mới, phiên bản cũ vẫn tra được. Lý do: hiện sửa một ô là ghi đè, chỉ còn trong lịch sử thao tác, nên khó tra mức đóng của một thời điểm khi thanh tra BHXH.
- **D3** *Bổ sung* — Kiểm tra mức thấp nhất theo vùng lương tối thiểu của từng công ty, thay vì chỉ theo vùng IV (R1). Bậc thấp hơn lương tối thiểu vùng của công ty thì không chọn được cho nhân viên công ty đó. Lý do: công ty ở vùng I mà khai 3,8 triệu vẫn qua được bước khai, đến bảng lương mới bị chặn. Cần kiểm tra lại với quy định hiện hành về việc xây dựng và công khai thang lương.
- **D4** *Bổ sung* — Nâng bậc định kỳ là một tham số cấu hình: số tháng giữ bậc tối thiểu, tháng xét nâng bậc trong năm. Đến hạn thì phần mềm gợi ý danh sách để HCNS khai đổi mức hàng loạt, mỗi người vẫn đi tuyến R3 (giống chức năng Điều chỉnh lương của MISA AMIS). Lý do: hiện "tăng hằng năm" phải khai tay từng người, dễ bỏ sót.

## 4. Edge case

*Khi khai mức đóng*

- **E1** Nhân viên được giao nhiều công ty → vị trí phải thuộc công ty ký hợp đồng lao động.
- **E2** Bỏ một vị trí khỏi bảng của công ty → vị trí ngừng dùng, không chọn mới được. Người đã gán vị trí đó vẫn giữ mức đóng đã duyệt.

*Khi đổi mức*

- **E3** Đến tháng áp dụng mà HCNS đã sửa ô "Lương đóng BH" ở thông tin lương thành số khác mức cũ → phần mềm không ghi đè, bảng lương báo lệch để HCNS sửa (R6).

*Khi tính lương*

- **E4** Có hợp đồng lao động nhưng ngày bắt đầu đóng bảo hiểm sau tháng lương → tháng này chưa đóng. Bảng lương cảnh báo vì hợp đồng từ đủ 1 tháng thuộc diện đóng bắt buộc.
- **E5** Nghỉ không lương hoặc hưởng BHXH từ 14 ngày trong tháng → tháng đó không đóng. Bảng lương nhắc HCNS báo giảm với cơ quan BHXH.
- **E6** Bắt đầu đóng bảo hiểm đúng tháng lương → bảng lương nhắc HCNS báo tăng lao động với cơ quan BHXH.
- **E7** Đổi mức từ tháng lương → bảng lương ghi rõ mức cũ, mức mới.
- **E8** Phần mềm Kế toán chưa kết nối → dashboard báo chưa có số liệu bảo hiểm. Việc khai và duyệt mức đóng vẫn làm bình thường.

**Đề xuất**

- **D5** *Chưa đúng* — E1: hiện khi sửa hồ sơ, phần mềm đối chiếu vị trí với công ty có số thứ tự nhỏ nhất mà người đó được giao, không phải công ty ký hợp đồng lao động. Danh sách gửi phần mềm Kế toán cũng lấy công ty theo cách này. Cần lấy theo công ty ký hợp đồng lao động trong hồ sơ nhân sự.
- **D6** *Bổ sung* — Người được đổi mức nghỉ việc, hoặc được điều chuyển sang công ty khác khi khai báo đang chờ → khai báo tự huỷ, báo người khai (xem NGHIVIEC, DIEUCHUYEN). Lý do: tránh duyệt một mức đóng cho người không còn ở công ty đó.
- **D7** *Bổ sung* — Khai báo chờ quá số ngày cấu hình (ví dụ 3 ngày làm việc) → nhắc người giữ bước và báo Trưởng phòng HCNS. Lý do: khai báo kẹt qua kỳ chốt lương thì mức mới phải lùi tháng áp dụng, mà R5 chỉ cho lùi 1 tháng.
- **D8** *Bổ sung* — Mức đóng vượt mức trần đóng BHXH (20 lần mức tham chiếu) → cảnh báo khi khai, bảng lương chỉ tính tới mức trần. Lý do: tránh khai một mức mà bảo hiểm không thu trên phần vượt.

## 5. Input & Output

### 5.1. Thang lương và bảng mức đóng theo vị trí

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Mức đóng của một bậc | Mức lương đóng BHXH của một chức danh, một bậc | Bắt buộc; chỉ Chủ tịch sửa; theo R1 | 5.612.000 đ (Chuyên viên bậc 1) |
| Công ty | Công ty của bảng mức đóng theo vị trí | Bắt buộc; công ty đang có | VHS |
| Vị trí | Tên vị trí công việc | Bắt buộc; tối đa 120 ký tự; không trùng vị trí đang dùng của cùng công ty | Kế toán tổng hợp |
| Mức đóng theo vị trí | Mức đóng BHXH của vị trí đó | Bắt buộc; tối thiểu 3.700.000 đ | 6.500.000 đ |
| Ghi chú | Giải thích thêm | Không bắt buộc; tối đa 300 ký tự | Áp dụng từ 2025 |

**Thang lương** ban hành ngày 01/12/2026 (nghìn đồng). Chủ tịch sửa được từng ô:

| Chức danh | Cấp bậc | Bậc 1 | Bậc 15 |
|---|---|---|---|
| Tổng giám đốc | L11, 12, 13 | 7.712 | 46.512 |
| Phó tổng giám đốc | L10 | 7.412 | 39.612 |
| Giám đốc | L10, 9 | 7.112 | 27.212 |
| Trưởng phòng cấp 1 | L9 | 6.812 | 23.812 |
| Trưởng phòng cấp 2 | L8, 7 | 6.512 | 19.412 |
| Phó phòng | L6 | 6.212 | 15.312 |
| Trưởng nhóm | L5 | 5.912 | 11.712 |
| Chuyên viên | L4, 3 | 5.612 | 10.912 |
| Nhân viên | L2, 1 | 5.310 | 10.400 |

"Trưởng nhóm" ở đây là chức danh trong thang lương, không phải cấp tổ chức (cơ cấu không còn cấp Nhóm).

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Lịch sử sửa thang lương, bảng vị trí | Mỗi lần sửa | Ai sửa, lúc nào, mức trước và sau |

### 5.2. Khai báo mức đóng của nhân viên

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Chức danh theo thang lương | Chọn dòng trong thang lương | Bắt buộc, trừ khi chọn vị trí hoặc nhập mức kèm lý do; phải có trong thang lương | Chuyên viên |
| Bậc | Bậc trong chức danh | Bắt buộc khi đã chọn chức danh; bậc 1 đến 15. Người đã đóng ở công ty cũ thì để trống bậc và nhập mức kế thừa | 3 |
| Vị trí theo bảng của công ty | Cách lấy mức cũ, thay cho thang lương | Không bắt buộc; vị trí đang dùng của đúng công ty của nhân viên | Kế toán tổng hợp |
| Mức đóng | Mức lương đóng BHXH | Không bắt buộc; để trống thì lấy theo bậc hoặc vị trí; tối thiểu 3.700.000 đ | 7.000.000 đ |
| Lý do | Giải thích mức khác thang | Bắt buộc khi mức khác bậc hoặc vị trí, ngoài bậc, không theo thang, hoặc không đóng; tối đa 300 ký tự | Kế thừa mức đóng ở công ty cũ |
| Không đóng bảo hiểm | Người không thuộc diện đóng | Không bắt buộc; bật thì phải ghi lý do và xoá các ô mức đóng | Cộng tác viên |
| Ngày bắt đầu đóng bảo hiểm | Ngày bắt đầu tham gia | Không bắt buộc; không trước ngày làm chính thức (ngày sau ngày hết thử việc), hoặc ngày vào làm nếu không thử việc. Để trống thì theo R2 | 01/02/2027 |
| Tháng áp dụng mức mới | Tháng bắt đầu tính mức mới | Bắt buộc khi đổi mức; theo R5 | 01/2027 |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Mô tả cho người duyệt | Khi khai | Một dòng: tăng hay giảm bao nhiêu, mức cũ, mức mới, hiệu lực từ ngày 01 của tháng áp dụng, chức danh, bậc, lý do |
| Thông báo chờ duyệt, kết quả | Khi khai, chuyển bước, duyệt xong, từ chối | Người giữ bước tiếp theo; người khai |
| Mức đóng đã duyệt | Khi duyệt xong | Hồ sơ nhân sự: mức mới, mức cũ, tháng áp dụng |
| Cập nhật thông tin lương | Đến tháng áp dụng | Ô "Lương đóng BH" ở thông tin lương đổi sang mức mới, nếu đang ghi mức cũ (E3) |
| Ghi chú trên bảng lương | Các kỳ trước tháng áp dụng và kỳ đầu theo mức mới | Dòng lương của người đó: kỳ này đóng theo mức nào, mức mới hiệu lực từ ngày nào |
| Mức đóng gửi phần mềm Kế toán | Cùng danh sách nhân sự | Thử việc, ngày bắt đầu đóng, mức đã duyệt, mức cũ, tháng áp dụng, không đóng |
| Thống kê người tham gia BHXH | Khi mở dashboard | Lấy từ phần mềm Kế toán, theo công ty người xem được phép xem |
| Lịch sử | Mỗi thao tác khai, duyệt | Ai làm, lúc nào, ghi chú |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| ├ Phòng ban & cấp trên | Sửa thang lương; khai bảng mức đóng theo vị trí; khai, đổi mức đóng khi thêm nhân viên, sửa hồ sơ |
| └ Bàn làm việc HCNS › tab Bảo hiểm xã hội | Xem người tham gia bảo hiểm, người lệch mức đã duyệt |
| **Đề nghị** | |
| └ Việc chờ tôi duyệt | Duyệt, từ chối khai báo mức đóng |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Ban hành, sửa thang lương | Chủ tịch | – | test.chutich |
| Người khai mức đóng | Nhân viên HCNS | Được giao công ty của nhân viên (VHS) | test.hcns |
| Duyệt bước Trưởng phòng HCNS; khai bảng vị trí | Trưởng phòng HCNS | Phụ trách mọi công ty | test.truonghcns |
| Duyệt bước Giám đốc (đổi mức đã duyệt) | Giám đốc | Được giao công ty của nhân viên; không phải chính người được đổi mức | test.giamdoc |
| Duyệt bước KTTH (mức đóng của nhân viên mới) | KTTH | Được giao công ty của nhân viên mới | test.ktth |
| Người được đổi mức | Nhân viên | Đã có mức đóng được duyệt | test.nhanvien |

**Kịch bản thử nhanh:**

1. Chuẩn bị: đăng nhập test.hcns → Nhân sự › Phòng ban & cấp trên → sửa hồ sơ test.nhanvien, chọn chức danh và bậc → test.truonghcns duyệt ở Đề nghị › Việc chờ tôi duyệt. Kết quả: test.nhanvien có mức đóng đã duyệt (mức lần đầu chỉ qua Trưởng phòng HCNS).
2. Đăng nhập test.hcns → sửa hồ sơ test.nhanvien, đổi sang bậc cao hơn, chọn tháng áp dụng → khai báo chờ Trưởng phòng HCNS.
3. Đăng nhập test.truonghcns → Việc chờ tôi duyệt → Duyệt → khai báo chuyển sang chờ Giám đốc.
4. Đăng nhập test.giamdoc → Việc chờ tôi duyệt → Duyệt. Kết quả: hồ sơ test.nhanvien ghi mức mới từ tháng áp dụng, tab Bảo hiểm xã hội hiện mức mới.
5. Thử từ chối: lặp bước 2, test.giamdoc từ chối có ghi lý do → mức đóng giữ nguyên mức cũ.
