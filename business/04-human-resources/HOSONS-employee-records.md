# Hồ sơ nhân sự `HOSONS`

> **Căn cứ:** Quy định Chủ tịch ngày 15/11, 16/11, 19/11 và 20/11/2026; biên bản họp cơ cấu tổ chức (Tập đoàn → Công ty → Phòng ban → Nhân sự); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/hrmaster.py`, `hrreq.py`, `work.py`; `Timori-ke-toan-app/payroll.mjs` · **Cập nhật:** 25/12/2026

**Mô tả:** Hành chính nhân sự (HCNS) khai báo toàn bộ nhân sự của Tập đoàn, kể cả Giám đốc, Phó giám đốc: nhân viên mới, sửa hồ sơ (chức danh, ngày vào làm, thử việc), cấp tài khoản đăng nhập, quản lý hợp đồng lao động, và đề xuất công ty, phòng ban cho từng người. Khai báo của nhân viên HCNS qua Trưởng phòng HCNS duyệt; nhân viên mới còn qua KTTH và Giám đốc công ty; Chủ tịch xếp phòng ban, chỉ định cấp trên và giao vai trò. Chủ tịch không tự khai nhân sự. TIMORI ONE là nơi gốc của danh sách nhân sự: duyệt xong, phần mềm Kế toán tự lấy về để tính lương. Qua ngày làm việc cuối, tài khoản người nghỉ việc tự bị khoá.

---

## 1. Luồng hoạt động

```plantuml
@startuml HOSONS
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
<style>
swimlane {
  width 240
}
</style>

|HCNS|
start
:Khai nhân viên mới\nhoặc sửa hồ sơ;
|TIMORI ONE|
:Xác định tuyến duyệt;
if (Người khai là Trưởng phòng HCNS?) then (Không)
  |Trưởng phòng HCNS|
  :Xem xét khai báo;
  if (Quyết định) then (Từ chối)
    :Khai báo bị từ chối;
    stop
  else (Duyệt)
  endif
else (Có)
endif
|TIMORI ONE|
if (Nhân viên mới?) then (Có)
  |KTTH|
  :Xem xét nhân viên mới;
  if (Quyết định) then (Từ chối)
    :Khai báo bị từ chối;
    stop
  else (Duyệt)
  endif
  |Giám đốc công ty|
  :Xem xét nhân viên mới;
  if (Quyết định) then (Từ chối)
    :Khai báo bị từ chối;
    stop
  else (Duyệt)
  endif
  |TIMORI ONE|
  :Tạo hồ sơ, cấp mã nhân viên\nvà tài khoản đăng nhập;
  |Chủ tịch|
  :Xếp phòng ban, chỉ định cấp trên,\ngiao vai trò;
else (Không)
  |TIMORI ONE|
  :Cập nhật hồ sơ;
endif
|HCNS|
:Khai hợp đồng lao động,\nđính kèm bản đã ký;
|Phần mềm Kế toán|
:Lấy danh sách nhân sự\nđể tính lương;
stop
@enduml
```

## 2. Sơ đồ trạng thái

Biểu mẫu là một khai báo HCNS. Bản thân hồ sơ nhân sự không qua duyệt; tình trạng tự xác định theo ngày: Thử việc (chưa qua ngày hết thử việc), Chính thức, Đã nghỉ việc (đã qua ngày làm việc cuối).

```mermaid
stateDiagram-v2
    state "Chờ Trưởng phòng HCNS (pending · hrh)" as hrh
    state "Chờ KTTH (pending · ktth)" as ktth
    state "Chờ Giám đốc công ty (pending · dir)" as dir
    state "Chờ Chủ tịch (pending · chair)" as chair
    state "Đã duyệt (approved)" as approved
    state "Bị từ chối (rejected)" as rejected
    state "Đã rút lại (cancelled)" as cancelled
    [*] --> hrh: Nhân viên HCNS khai
    [*] --> ktth: Trưởng phòng HCNS khai nhân viên mới
    [*] --> chair: Đề nghị gộp hồ sơ trùng
    hrh --> ktth: Duyệt (nhân viên mới)
    ktth --> dir: Duyệt
    dir --> approved: Duyệt, tạo hồ sơ
    hrh --> approved: Duyệt (khai báo khác)
    chair --> approved: Duyệt, gộp hồ sơ
    hrh --> rejected: Từ chối
    hrh --> cancelled: Người khai rút lại
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

- Ở mọi bước đang chờ, người duyệt từ chối được và người khai rút lại được (sơ đồ chỉ vẽ ở bước đầu).
- Bị từ chối, Đã rút lại không mở lại được; HCNS khai một khai báo mới.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ Trưởng phòng HCNS | `pending` · `hrh` | Nhân viên HCNS đã khai, chờ Trưởng phòng HCNS duyệt |
| Chờ KTTH | `pending` · `ktth` | Nhân viên mới, chờ KTTH của công ty duyệt |
| Chờ Giám đốc công ty | `pending` · `dir` | Nhân viên mới, chờ Giám đốc của công ty duyệt |
| Chờ Chủ tịch | `pending` · `chair` | Đề nghị gộp hồ sơ trùng, chờ Chủ tịch duyệt |
| Đã duyệt | `approved` | Nội dung khai đã được thực hiện |
| Bị từ chối | `rejected` | Người duyệt từ chối, có ghi lý do; hồ sơ không thay đổi |
| Đã rút lại | `cancelled` | Người khai rút lại trước khi được duyệt |

## 3. Quy tắc nghiệp vụ

- **R1** Danh sách nhân sự chỉ khai ở TIMORI ONE. Phần mềm Kế toán không cho thêm nhân viên mới, không cho sửa mã, họ tên, tài khoản, chức danh, phòng ban, ngày vào làm, ngày nghỉ việc của người đã có hồ sơ gốc. Danh sách gửi phần mềm Kế toán gồm cả người nghỉ việc trong 400 ngày gần nhất.
- **R2** Khai báo của nhân viên HCNS được kiểm tra ngay lúc khai nhưng chưa có hiệu lực cho tới khi duyệt xong.
- **R3** Người khai không được tự duyệt khai báo của mình.
- **R4** Tuyến duyệt theo loại khai báo và người khai:

  | Trường hợp | Các bước duyệt |
  |---|---|
  | Nhân viên HCNS khai nhân viên mới | Trưởng phòng HCNS → KTTH → Giám đốc công ty |
  | Trưởng phòng HCNS khai nhân viên mới | KTTH → Giám đốc công ty |
  | Nhân viên HCNS sửa hồ sơ, cấp tài khoản, khai nghỉ việc | Trưởng phòng HCNS |
  | Trưởng phòng HCNS sửa hồ sơ, cấp tài khoản, khai nghỉ việc | Không cần duyệt, có hiệu lực ngay |
  | Trưởng phòng HCNS đề nghị gộp hồ sơ trùng | Chủ tịch |

  - Trưởng phòng HCNS phụ trách mọi công ty. KTTH (kế toán phụ trách công ty) và Giám đốc công ty là người được giao công ty của nhân viên.
  - Bước chưa có người giữ thì bỏ qua và ghi vào lịch sử. Cả tuyến không có ai thì khai báo có hiệu lực ngay; chưa có Trưởng phòng HCNS thì màn hình nhắc Chủ tịch giao người.
  - Chủ tịch duyệt hoặc từ chối thay ở mọi bước khi mở chi tiết; khai báo chỉ hiện ở mục chờ duyệt của Chủ tịch khi tới bước Chủ tịch.
- **R5** Đổi mức đóng bảo hiểm của người đã có mức được duyệt đi theo tuyến riêng (BHXH). Thông tin lương theo BANGLUONG. Khai nghỉ việc và bàn giao theo NGHIVIEC.
- **R6** Khi duyệt, nội dung được kiểm tra lại; còn sai thì không duyệt được. Duyệt xong, nội dung được thực hiện dưới tên người khai.
- **R7** Người duyệt không sửa nội dung khai. Thấy sai thì từ chối, ghi rõ lý do và ô cần sửa để HCNS khai lại.
- **R8** Chỉ Chủ tịch được xếp người vào phòng ban, chỉ định cấp trên trực tiếp và chuyển nhân viên sang công ty khác (TOCHUC). HCNS chỉ đề xuất phòng ban khi khai nhân viên mới; phòng ban đề xuất có hiệu lực khi khai báo duyệt xong. HCNS sửa họ tên, chức danh, ngày vào làm, thử việc, bảo hiểm, nghỉ việc.
- **R9** HCNS chỉ khai cho người thuộc công ty mình được giao. HCNS thuộc phòng ban dùng chung (TOCHUC-R5) còn phụ trách mọi người của các phòng ban dùng chung.
- **R10** Mỗi hồ sơ có một mã nhân viên duy nhất theo công ty trả lương (công ty ký hợp đồng lao động), dạng [mã công ty]-[số thứ tự 4 chữ số], ví dụ VHS-0012. Chuyển sang công ty khác thì cấp mã mới của công ty đó, mã cũ lưu vào lịch sử.
- **R11** Tài khoản của người nghỉ việc bị khoá từ ngày sau ngày làm việc cuối. Chủ tịch hoặc Quản trị hệ thống mở khoá sau ngày đó thì không bị khoá lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R12** Qua ngày làm việc cuối, phần mềm tự chấm dứt các hợp đồng lao động đang hiệu lực của người đó (NGHIVIEC).
- **R13** Gộp hồ sơ trùng:
  - Không gộp tài khoản Quản trị hệ thống hoặc Chủ tịch.
  - Không gộp hai hồ sơ cùng có tài khoản đăng nhập. Hồ sơ kia có tài khoản thì hồ sơ giữ lại phải là hồ sơ có tài khoản.
  - Hai hồ sơ cùng có tên trong một bảng lương thì không gộp được; HCNS xoá dòng thừa trước.
- **R14** Trình tự lập bộ máy: Quản trị hệ thống tạo tài khoản Chủ tịch; Chủ tịch tạo một tài khoản HCNS (TAIKHOAN); HCNS khai báo mọi nhân sự khác, kể cả Giám đốc, Phó giám đốc, và đề xuất công ty, phòng ban; Chủ tịch duyệt. Chủ tịch không tự khai nhân sự.
- **R15** Hợp đồng lao động theo loại:

  | | Thử việc | Xác định thời hạn | Không xác định thời hạn | Phụ lục | Khoán việc, cộng tác viên, khác |
  |---|---|---|---|---|---|
  | Ngày hết hạn | Bắt buộc | Bắt buộc | Không được nhập | Không bắt buộc | Không bắt buộc |
  | Giới hạn | Tối đa 180 ngày | Tối đa 36 tháng | – | – | – |
  | Cảnh báo cho HCNS | Đã hết thử việc mà hợp đồng đang hiệu lực vẫn là thử việc | Đã ký quá 2 lần (lần sau phải là không xác định thời hạn) | – | Không tính là hợp đồng đang hiệu lực | – |

- **R16** Quyền theo vai trò:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Nhân viên HCNS | Khai nhân viên mới, sửa hồ sơ, cấp tài khoản, khai nghỉ việc (chờ duyệt) cho công ty mình được giao; khai, sửa, chấm dứt hợp đồng lao động, đính kèm bản ký; rút lại khai báo của mình khi đang chờ | Khai báo của công ty mình |
  | Trưởng phòng HCNS | Như nhân viên HCNS cho mọi công ty, có hiệu lực ngay (trừ nhân viên mới); duyệt bước Trưởng phòng HCNS; đề nghị gộp hồ sơ trùng; gộp một lần danh sách nhân viên từ phần mềm Kế toán; xoá hợp đồng đã có bản ký | Mọi khai báo |
  | KTTH | Duyệt, từ chối ở bước KTTH cho nhân viên mới thuộc công ty mình | Các khai báo đó |
  | Giám đốc công ty | Duyệt, từ chối ở bước Giám đốc cho nhân viên mới thuộc công ty mình | Hợp đồng lao động đã ký của công ty mình |
  | Chủ tịch | Xếp phòng ban, chỉ định cấp trên, giao vai trò, chuyển công ty, duyệt gộp hồ sơ trùng, duyệt thay ở mọi bước | Tất cả |
  | Nhân viên | – | Hồ sơ và hợp đồng đã ký của chính mình |
  | Quản trị hệ thống | Không khai hồ sơ nhân sự | – |

**Đề xuất**

- **D1** *Chưa đúng* — R14: hiện tuyến nhân viên mới kết thúc ở Giám đốc công ty, Chủ tịch chỉ nhận thông báo để xếp phòng ban, cấp trên; cần thêm bước Chủ tịch duyệt cuối tuyến nhân viên mới, gộp luôn việc xếp phòng ban, chỉ định cấp trên, giao vai trò trong lần duyệt đó, để nhân viên mới không tồn tại ở trạng thái "có tài khoản nhưng chưa có chỗ trong cơ cấu".
- **D2** *Chưa đúng* — R14: hiện Chủ tịch khai được nhân viên mới, sửa hồ sơ với hiệu lực ngay; cần chặn Chủ tịch tự khai, chỉ giữ ngoại lệ tạo tài khoản HCNS đầu tiên (TAIKHOAN).
- **D3** *Chưa đúng* — R4: hiện màn hình gọi bước duyệt là "Giám đốc khối", màn hình phân quyền ghi "Giám đốc nhóm", một giám đốc giữ nhiều công ty theo nhóm; cơ cấu mới không còn cấp Nhóm (TOCHUC) nên cần đổi thành Giám đốc công ty, gắn theo từng công ty.
- **D4** *Bổ sung* — Kiểm tra chặt cấp trên, cấp dưới: khai báo nhân viên mới chỉ duyệt xong khi đủ công ty, phòng ban, cấp trên trực tiếp (hoặc trưởng phòng làm cấp trên) và vai trò; hồ sơ nào thiếu một trong bốn thông tin thì hiện ở danh sách "Hồ sơ thiếu" cho HCNS và Chủ tịch, tài khoản chưa dùng được Công việc & Nghỉ phép. Tham khảo SAP SuccessFactors Employee Central: thông tin công việc bắt buộc có công ty, phòng ban, người quản lý. Lý do: hiện cấp trên và phòng ban không bắt buộc, đơn nghỉ phép, nhiệm vụ tháng, giao việc của người đó không có người duyệt.
- **D5** *Bổ sung* — Không cho khoá tài khoản, ghi nghỉ việc hoặc chuyển công ty người đang là cấp trên trực tiếp hay trưởng phòng mà chưa chọn người thay (như NGHIVIEC-R4). Lý do: cấp dưới bị mất cấp trên, luồng duyệt treo.

## 4. Edge case

*Khi khai và duyệt*

- **E1** Tên đăng nhập bị người khác dùng mất trong lúc khai báo đang chờ → bấm duyệt bị chặn, báo rõ ô sai; người duyệt từ chối để HCNS khai lại (R6).
- **E2** Khai báo nhân viên mới lập trước ngày 17/11/2026 (chưa có ô ngày vào làm, bảo hiểm) → vẫn duyệt được; duyệt xong phần mềm nhắc HCNS bổ sung ở hồ sơ.
- **E3** Nhân viên mới không qua ai duyệt (cả tuyến không có người giữ) → hồ sơ được tạo ngay nhưng phòng ban HCNS đề xuất không được ghi, Chủ tịch xếp sau.
- **E4** Hai người cùng bấm duyệt một khai báo cùng lúc → chỉ lần đầu có hiệu lực.
- **E5** Có hơn 500 khai báo → mục chờ duyệt vẫn phải hiện đủ.
- **E6** Hai hồ sơ cùng công ty được tạo cùng lúc → mỗi hồ sơ nhận một mã nhân viên khác nhau.

*Nghỉ việc, chuyển công ty, đồng bộ với Kế toán*

- **E7** Người đã qua ngày làm việc cuối nhưng chưa ai đăng nhập hoặc mở danh mục → tài khoản vẫn bị khoá đúng ngày.
- **E8** Chủ tịch xếp người vào phòng ban của công ty khác → hồ sơ được phân về công ty đó và cấp mã mới (R10). Cách đúng để chuyển công ty là lập điều chuyển (DIEUCHUYEN).
- **E9** Hồ sơ bị tắt Công việc & Nghỉ phép hoặc đổi sang Quản trị hệ thống → không còn trong danh sách gửi Kế toán, nhưng không bị coi là nghỉ việc khi HCNS chưa khai nghỉ việc.
- **E10** Phần mềm Kế toán chưa kết nối hoặc đang lỗi → thao tác ở TIMORI ONE vẫn thành công; bên Kế toán tự lấy lại ở lần đồng bộ sau.
- **E11** Người mới được thêm sang phần mềm Kế toán khi còn thử việc → ghi là hợp đồng thử việc, chưa đóng bảo hiểm, lương bằng 0 chờ HCNS khai thông tin lương. Người đã nghỉ việc trước khi có trong danh sách thì không được thêm.
- **E12** Nhân viên ở phần mềm Kế toán chưa từng ghép với hồ sơ gốc → giữ nguyên, không tự ghi nghỉ việc.

*Gộp hồ sơ*

- **E13** Hồ sơ thừa chưa phát sinh dữ liệu gì → bị xoá hẳn. Có dữ liệu thì bị khoá với ghi chú "đã gộp vào …", dữ liệu chuyển sang hồ sơ giữ lại.
- **E14** Bên Kế toán chưa gộp được (cùng có trong một bảng lương, hoặc chứng từ thuộc kỳ đã khoá sổ) → lệnh gộp ghi "bị chặn", lần đồng bộ sau thử lại.
- **E15** Cùng họ tên nhưng khác công ty → không tự coi là trùng, chỉ liệt kê riêng để HCNS kiểm tra ngày sinh, căn cước, số tài khoản trước khi đề nghị gộp.

*Tệp*

- **E16** Tệp bị đổi đuôi (ví dụ tệp chạy được đổi thành .pdf) → bị từ chối.

**Đề xuất**

- **D6** *Chưa đúng* — E4: hiện nội dung có thể bị thực hiện hai lần (ví dụ tạo hai hồ sơ cho cùng một người không có tài khoản); cần chỉ lần duyệt đầu có hiệu lực, lần sau báo "khai báo đã được xử lý".
- **D7** *Chưa đúng* — E5: hiện chỉ lấy 500 khai báo mới nhất rồi mới lọc theo quyền, khai báo cũ đang chờ có thể không hiện; cần lọc theo quyền và trạng thái trước.
- **D8** *Chưa đúng* — E6: hiện thao tác thứ hai bị báo lỗi; cần tự nhận số tiếp theo.
- **D9** *Chưa đúng* — E7: hiện chỉ khoá khi có người đăng nhập, mở danh mục nhân sự hoặc phần mềm Kế toán lấy danh sách; cần chạy theo lịch hằng ngày.
- **D10** *Chưa đúng* — E9: hiện phần mềm Kế toán ghi nghỉ việc ngay ngày đó dù HCNS chưa khai nghỉ việc; cần chỉ ghi nghỉ việc theo ngày nghỉ việc HCNS đã khai.
- **D11** *Chưa đúng* — E16: hiện chỉ kiểm tra đuôi tệp; cần kiểm tra nội dung thật của tệp.
- **D12** *Bổ sung* — Khai báo đang chờ mà người được khai đã nghỉ việc, đã gộp hoặc đã chuyển công ty → không duyệt được, báo người khai khai lại. Lý do: thực hiện nội dung cũ lên hồ sơ đã thay đổi.

## 5. Input & Output

### 5.1. Khai nhân viên mới, sửa hồ sơ

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Họ tên | Tên nhân viên | Bắt buộc; tối đa 200 ký tự | Nguyễn Văn An |
| Không cấp tài khoản đăng nhập | Cho công nhân, lái xe, bảo vệ… vẫn có hồ sơ, có trong sơ đồ tổ chức và bảng lương | Không bắt buộc | Có |
| Tên đăng nhập | Tên dùng để đăng nhập | Bắt buộc khi có tài khoản; viết liền không dấu, chữ thường, số, dấu chấm, gạch; không trùng | an.nguyen |
| Mật khẩu ban đầu | Mật khẩu lần đầu | Bắt buộc khi có tài khoản; tối thiểu 6 ký tự; lần đăng nhập đầu phải đổi | (ẩn) |
| Công ty | Công ty ký hợp đồng lao động và trả lương | Bắt buộc; HCNS chỉ chọn công ty mình được giao | VHS |
| Phòng ban | Phòng ban đề xuất | Không bắt buộc (xem D4); có hiệu lực khi duyệt xong; phòng ban của một công ty thì công ty lấy theo phòng ban | Kinh doanh |
| Cấp trên trực tiếp | Người duyệt cho nhân viên | Chỉ Chủ tịch chỉ định; không trỏ vòng (người được chọn không được là cấp dưới của người này) | Trần Thị Bình |
| Email | Nhận thông báo | Không bắt buộc; đúng định dạng email | an@vhs.vn |
| Chức danh | Chức danh công việc | Không bắt buộc; tối đa 120 ký tự; trống thì lấy chức danh trong thang lương bảo hiểm | Nhân viên kinh doanh |
| Ngày vào làm | Ngày bắt đầu làm việc | Bắt buộc | 01/12/2026 |
| Ngày hết thử việc | Mốc chuyển chính thức | Không bắt buộc; sau ngày vào làm, thử việc tối đa 180 ngày (Bộ luật Lao động Điều 25) | 28/02/2027 |
| Bảo hiểm | Chức danh, bậc, mức đóng, ngày bắt đầu đóng | Bắt buộc; xem BHXH | Bậc 1 |
| Bộ công cụ dụng cụ cấp kèm | Thiết bị cấp cho nhân viên mới | Không bắt buộc; duyệt xong phần mềm lập sẵn phiếu cấp phát (THIETBI) | Bộ văn phòng |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Mã nhân viên | Khi tạo hồ sơ; cấp lại khi chuyển công ty | Hồ sơ nhân sự (R10) |
| Tài khoản đăng nhập | Duyệt xong nhân viên mới có tài khoản, hoặc khai báo cấp tài khoản | Nhân viên; vai trò Nhân viên, chỉ dùng Công việc & Nghỉ phép, chờ Chủ tịch giao vai trò |
| Thông báo chờ duyệt | Khi khai và mỗi khi chuyển bước | Người giữ bước tiếp theo |
| Thông báo kết quả | Khi duyệt từng bước, duyệt xong hoặc từ chối | Người khai |
| Thông báo xếp phòng ban, chỉ định cấp trên | Khi nhân viên mới do HCNS khai được duyệt xong | Chủ tịch |
| Danh sách nhân sự gốc | Ngay sau mỗi thay đổi; phần mềm Kế toán còn tự lấy theo chu kỳ | Phần mềm Kế toán: thêm người mới, cập nhật họ tên, phòng ban, chức danh, thử việc, mức đóng bảo hiểm, ngày nghỉ việc |
| Gộp hồ sơ trùng | Khi gộp xong | Phần mềm Kế toán chuyển dòng lương, công nợ sang mã giữ lại và báo kết quả |
| Khoá tài khoản | Từ ngày sau ngày làm việc cuối | Tài khoản bị khoá, phiên đăng nhập hết hiệu lực |
| Lịch sử | Mỗi thao tác | Ai làm, lúc nào, nội dung |

### 5.2. Hợp đồng lao động

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Nhân viên | Người ký hợp đồng | Bắt buộc; đã có mã nhân viên; thuộc công ty HCNS được giao | VHS-0012 |
| Loại hợp đồng | Thử việc, xác định thời hạn, không xác định thời hạn, phụ lục, khác | Bắt buộc; xem R15 | Xác định thời hạn |
| Số hợp đồng | Số trên bản giấy | Không bắt buộc; tối đa 60 ký tự | 12/2026/HĐLĐ |
| Ngày ký | | Không bắt buộc | 28/11/2026 |
| Ngày bắt đầu | | Bắt buộc | 01/12/2026 |
| Ngày hết hạn | | Theo loại (R15); sau ngày bắt đầu | 30/11/2027 |
| Lương theo hợp đồng | | Không bắt buộc; số | 12.000.000 |
| Chức danh | | Không bắt buộc; trống thì lấy chức danh trên hồ sơ | Nhân viên kinh doanh |
| Bản đã ký | Bản scan | Không bắt buộc; PDF, ảnh, Word hoặc ZIP; mỗi tệp tối đa 10 MB | hdld.pdf |
| Ngày chấm dứt, lý do | Khi chấm dứt hợp đồng | Bắt buộc khi chấm dứt; không trước ngày bắt đầu; lý do tối đa 300 ký tự | 31/12/2026 – nghỉ việc |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Cảnh báo hợp đồng | Khi mở bàn làm việc HCNS | HCNS: chưa có hợp đồng, hết hạn trong 45 ngày tới, chưa có bản ký, sai loại theo R15 |
| Hợp đồng của tôi | Sau khi khai | Nhân viên xem được hợp đồng và bản ký của mình |

**Đề xuất**

- **D13** *Bổ sung* — Danh sách việc nhận người mới (onboarding checklist, theo Odoo HR "Onboarding plan"): duyệt xong nhân viên mới thì sinh các việc ký hợp đồng lao động, báo tăng BHXH, cấp thiết bị (THIETBI), xếp phòng ban và cấp trên, mỗi việc có người phụ trách và hạn; danh sách việc mặc định do Trưởng phòng HCNS cấu hình theo công ty. Lý do: hiện chỉ có cảnh báo rời rạc, dễ sót hợp đồng hoặc báo tăng BHXH.

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| ├ Phòng ban & cấp trên | Thêm nhân viên, sửa hồ sơ, cấp tài khoản, đề nghị gộp hồ sơ; xếp phòng ban, chỉ định cấp trên (Chủ tịch) |
| ├ Khai báo HCNS chờ duyệt | Duyệt, từ chối, rút lại |
| └ Bàn làm việc HCNS › Hồ sơ nhân sự, Hợp đồng lao động | Khai, sửa, chấm dứt hợp đồng, đính kèm bản ký. Chủ tịch, Giám đốc, CFO thấy với tên "Điều hành nhân sự" |
| **Công việc & Nghỉ phép** | |
| └ Hồ sơ & hợp đồng của tôi | Xem hồ sơ, hợp đồng đã ký |

## 7. Tài khoản kiểm thử

Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người khai hồ sơ | Nhân viên HCNS | Được giao công ty của nhân viên (VHS) | test.hcns |
| Duyệt bước Trưởng phòng HCNS; khai có hiệu lực ngay | Trưởng phòng HCNS | Phụ trách mọi công ty | test.truonghcns |
| Duyệt bước KTTH (nhân viên mới) | KTTH | Được giao công ty của nhân viên mới | test.ktth |
| Duyệt bước Giám đốc công ty (nhân viên mới) | Giám đốc công ty | Được giao công ty của nhân viên mới | test.giamdoc |
| Xếp phòng ban, chỉ định cấp trên, giao vai trò; duyệt gộp hồ sơ | Chủ tịch | – | test.chutich |
| Nhân viên xem hợp đồng của mình | Nhân viên | Đã có hợp đồng lao động được khai | test.nhanvien2 |

**Kịch bản thử nhanh:**

1. test.hcns → Nhân sự › Phòng ban & cấp trên → Thêm nhân viên, công ty VHS, cấp tài khoản ngay → khai báo chờ Trưởng phòng HCNS.
2. test.truonghcns → Đề nghị › Việc chờ tôi duyệt → Duyệt; lần lượt test.ktth rồi test.giamdoc duyệt. Kết quả: hồ sơ có mã VHS-…, tài khoản được tạo.
3. test.chutich → Nhân sự › Phòng ban & cấp trên → xếp nhân viên mới vào phòng Kinh doanh (TEST), cấp trên test.truongbp.
4. test.hcns → Bàn làm việc HCNS › Hồ sơ nhân sự → mở test.nhanvien2 → Thêm hợp đồng, đính kèm PDF dưới 10 MB.
5. test.nhanvien2 → Công việc & Nghỉ phép › Hồ sơ & hợp đồng của tôi → thấy hợp đồng vừa khai, mở được bản ký.
6. Thử từ chối: test.hcns sửa chức danh test.nhanvien → test.truonghcns từ chối, ghi lý do → hồ sơ không đổi, test.hcns thấy khai báo "Bị từ chối".
