# Nghỉ việc & bàn giao `NGHIVIEC`

> **Căn cứ:** Quy định Chủ tịch ngày 14/12/2026; biên bản họp (cơ cấu Tập đoàn → Công ty → Phòng ban → Nhân sự; giao việc, nhiệm vụ tháng khi nghỉ việc); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/offboard.py`, `hrmaster.py`, `work.py` · **Cập nhật:** 25/12/2026

**Mô tả:** Nhân viên nộp đơn xin nghỉ việc trên phần mềm, kèm bản đơn viết tay đã ký và bảng kê khai phần mềm tự lập (tạm ứng còn nợ, thiết bị đang giữ, việc đang dở, phép còn lại). Trưởng bộ phận đồng ý và phân công người nhận bàn giao; HCNS thu hồi thiết bị và xác nhận đủ hồ sơ; Giám đốc công ty phê duyệt. Hết ngày làm việc cuối, phần mềm tự khoá tài khoản, chuyển việc cho người nhận, xếp lại cấp dưới và chấm dứt hợp đồng lao động. Không có đơn (sa thải, hết hạn hợp đồng…) thì HCNS ghi nghỉ việc trực tiếp và cũng phải chọn người nhận bàn giao.

---

## 1. Luồng hoạt động

```plantuml
@startuml NGHIVIEC
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
<style>
swimlane {
  width 240
}
</style>

|Nhân viên|
start
if (Có đơn xin nghỉ?) then (Có)
  :Nộp đơn kèm bản đã ký\nvà bảng kê khai;
  |Trưởng bộ phận|
  :Xem xét đơn;
  if (Quyết định) then (Không đồng ý)
    :Đơn không được đồng ý;
    stop
  else (Đồng ý)
  endif
  :Phân công người nhận bàn giao,\nghi chi phí cần thanh toán;
  |Nhân viên|
  :Bàn giao việc, trả thiết bị,\nhoàn tạm ứng;
  |HCNS|
  :Thu hồi thiết bị,\nrà đủ năm mục hồ sơ;
  :Xác nhận đủ hồ sơ;
  |Giám đốc công ty|
  :Xem xét;
  if (Quyết định) then (Không đồng ý)
    :Đơn không được đồng ý;
    stop
  else (Phê duyệt)
  endif
else (Không: sa thải, hết hạn hợp đồng)
  |HCNS|
  :Ghi nghỉ việc trực tiếp,\nchọn người nhận bàn giao;
endif
|TIMORI ONE|
:Ghi ngày làm việc cuối\nvào hồ sơ;
:Hết ngày làm việc cuối: khoá tài khoản,\nbàn giao việc, xếp lại cấp dưới,\nchấm dứt hợp đồng lao động;
|Phần mềm Kế toán|
:Ghi ngày nghỉ việc\ntrong danh sách nhân sự;
stop
@enduml
```

## 2. Sơ đồ trạng thái

Biểu mẫu là đơn xin nghỉ việc.

```mermaid
stateDiagram-v2
    state "Chờ Trưởng bộ phận (mgr)" as mgr
    state "Đang bàn giao, chờ HCNS xác nhận (handover)" as handover
    state "Chờ Giám đốc phê duyệt (dir)" as dir
    state "Đã phê duyệt nghỉ việc (done)" as done
    state "Không đồng ý (rejected)" as rejected
    state "Đã rút đơn (withdrawn)" as withdrawn
    [*] --> mgr: Nộp đơn
    mgr --> handover: Đồng ý, lập bàn giao
    handover --> dir: Xác nhận đủ hồ sơ
    dir --> done: Phê duyệt
    mgr --> rejected: Không đồng ý
    dir --> rejected: Không đồng ý
    mgr --> withdrawn: Rút đơn
    done --> [*]
    rejected --> [*]
    withdrawn --> [*]
```

- Nhân viên rút đơn được ở cả ba trạng thái đang chờ (sơ đồ chỉ vẽ ở bước đầu).
- Bước HCNS xác nhận không có Không đồng ý: hồ sơ thiếu thì HCNS chờ bổ sung.
- HCNS ghi nghỉ việc trực tiếp trong lúc đơn đang mở → đơn chuyển Đã phê duyệt nghỉ việc.
- Đơn đã đóng không mở lại được; muốn đổi ngày nghỉ thì rút đơn và nộp đơn mới.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ Trưởng bộ phận | `mgr` | Đơn vừa nộp, chờ Trưởng bộ phận đồng ý và phân công bàn giao |
| Đang bàn giao, chờ HCNS xác nhận | `handover` | Nhân viên đang bàn giao, trả thiết bị, hoàn tạm ứng; HCNS rà hồ sơ |
| Chờ Giám đốc phê duyệt | `dir` | HCNS đã xác nhận đủ hồ sơ |
| Đã phê duyệt nghỉ việc | `done` | Đã ghi ngày làm việc cuối; hết ngày đó tài khoản bị khoá và việc được bàn giao |
| Không đồng ý | `rejected` | Trưởng bộ phận hoặc Giám đốc không đồng ý, có ghi lý do |
| Đã rút đơn | `withdrawn` | Nhân viên đã rút đơn |

## 3. Quy tắc nghiệp vụ

- **R1** Mỗi nhân viên chỉ có một đơn xin nghỉ việc đang mở. Đang có đơn chưa xong thì bị chặn, phần mềm hướng dẫn rút đơn cũ rồi nộp lại. Chủ tịch không nộp đơn trên phần mềm.
- **R2** Người giữ từng bước phụ thuộc vào người xin nghỉ:

  | Bước | Người giữ |
  |---|---|
  | Trưởng bộ phận | Cấp trên trực tiếp (TOCHUC-R2), không tính Chủ tịch. Chưa có thì: nhân viên HCNS → Trưởng phòng HCNS; người khác (trừ Giám đốc công ty, KTTH, Kế toán trưởng) → Giám đốc công ty; không có ai → Chủ tịch |
  | HCNS xác nhận hồ sơ | Nhân viên HCNS phụ trách công ty của người xin nghỉ và Trưởng phòng HCNS. Người xin nghỉ là Trưởng phòng HCNS và không có ai khác thì mọi nhân viên HCNS; không có ai → Chủ tịch |
  | Giám đốc phê duyệt | Giám đốc công ty. Người xin nghỉ là Giám đốc công ty, KTTH hoặc Kế toán trưởng, hoặc công ty chưa có Giám đốc → Chủ tịch |

  - Chỉ người giữ bước hiện tại được xử lý. Người xin nghỉ không xử lý bước nào trên đơn của mình.
  - Chủ tịch chỉ xử lý khi chính mình giữ bước; không duyệt thay khi công ty đã có Giám đốc.
- **R3** Không đồng ý phải ghi lý do.
- **R4** Khi còn việc dở, việc đã giao hoặc cấp dưới, phải chọn người nhận tương ứng; chưa chọn thì bị chặn ngay ở ô đó. Người nhận phải đang làm việc và không phải người xin nghỉ; có thể là chính Trưởng bộ phận.
- **R5** HCNS chỉ xác nhận được khi đủ năm mục; thiếu mục nào thì bị chặn và chỉ ra mục đó:

  | Mục | Đạt khi |
  |---|---|
  | Đơn xin nghỉ việc | Có bản đơn đã ký đính kèm và Trưởng bộ phận đã đồng ý |
  | Biên bản bàn giao công việc | Trưởng bộ phận đã lập kế hoạch bàn giao |
  | Biên bản thanh toán công nợ tạm ứng | Không còn tạm ứng chưa quyết toán, hoặc HCNS đã ghi cách xử lý (đã thu hồi, trừ vào kỳ lương cuối…) |
  | Chi phí cần thanh toán | Trưởng bộ phận đã ghi các khoản cần thanh toán, thu hồi |
  | Biên bản bàn giao thiết bị, công cụ | Người xin nghỉ không còn giữ thiết bị; HCNS thu hồi hết ở Kho thiết bị, kể cả ghi nhận hỏng, mất |

- **R6** Thời hạn báo trước theo Bộ luật Lao động 2019 Điều 35 chỉ để cảnh báo, không chặn nộp hay duyệt; hai bên có thể thoả thuận:
  - Hợp đồng không xác định thời hạn: 45 ngày.
  - Hợp đồng xác định thời hạn từ 12 đến 36 tháng: 30 ngày.
  - Hợp đồng xác định thời hạn dưới 12 tháng: 3 ngày làm việc.
  - Báo trước ít hơn luật định thì thông báo gửi Trưởng bộ phận ghi rõ số ngày đã báo trước và quy định.
- **R7** Công nợ của nhân viên lấy từ cả đề nghị tạm ứng trên TIMORI ONE lẫn sổ kế toán ở mọi công ty người đó làm: tạm ứng, phải thu khác (nhân viên còn nợ); lương, phải trả khác (công ty còn phải trả). Số liệu sổ kế toán có thể chậm tối đa 1 phút.
- **R8** Tài khoản bị khoá từ ngày sau ngày làm việc cuối. Tài khoản đã được Chủ tịch hoặc Quản trị hệ thống mở lại sau ngày đó thì không bị khoá lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R9** Hết ngày làm việc cuối, phần mềm bàn giao:
  - Việc đang giữ và vai trò phối hợp → người nhận việc dở. Việc giữ nguyên tiến độ, người nhận phải nhận lại (GIAOVIEC). Đề nghị gia hạn, đề nghị dừng đang chờ của việc đó bị bỏ.
  - Việc đã giao cho người khác → người theo dõi. Việc con của việc vừa chuyển do người nhận việc gốc theo dõi.
  - Vị trí trưởng phòng và cấp trên trực tiếp → người thay quản lý.
  - Hợp đồng lao động đang hiệu lực chấm dứt tại ngày làm việc cuối.
  - Nhiệm vụ tháng: nghỉ giữa tháng thì làm bao nhiêu chấm bấy nhiêu. Dòng nhiệm vụ tháng của người nghỉ giữ nguyên để cấp trên chấm phần đã làm tới ngày làm việc cuối; việc chuyển cho người nhận được thêm vào mục C (phát sinh) trong nhiệm vụ tháng của người nhận (NVTHANG-E6).
- **R10** Người nhận đã chọn không còn làm việc lúc bàn giao → giao cho cấp trên trực tiếp của người nghỉ, không có thì cho Chủ tịch. Áp dụng cả khi khai báo nghỉ việc trực tiếp được duyệt lúc người nhận đã không còn hợp lệ.
- **R11** Ghi nghỉ việc trực tiếp (không qua đơn):
  - Phải ghi lý do hoặc số quyết định; ngày làm việc cuối không trước ngày vào làm.
  - Phần mềm liệt kê những thứ còn treo và bắt chọn người nhận bàn giao như R4.
  - Nhân viên HCNS ghi thì phải được Trưởng phòng HCNS duyệt (HOSONS-R4); Trưởng phòng HCNS ghi là có hiệu lực ngay.
  - Đơn xin nghỉ việc đang mở của người đó được đóng lại.
- **R12** Người đã nghỉ mà còn giữ thiết bị thì bảng lương có người đó không chốt được (THIETBI).
- **R13** Quyền theo vai trò:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Người xin nghỉ | Xem trước bảng kê khai, tải mẫu đơn, nộp đơn, bổ sung tệp, rút đơn khi đơn đang chờ | Trạng thái và hồ sơ đơn của mình (không xem người nhận bàn giao, bảng nội bộ) |
  | Trưởng bộ phận | Đồng ý (kèm phân công bàn giao, chi phí) hoặc không đồng ý ở bước Trưởng bộ phận | Đơn của cấp dưới |
  | Nhân viên HCNS | Xác nhận hồ sơ cho người thuộc công ty mình; ghi nghỉ việc trực tiếp (chờ Trưởng phòng HCNS duyệt) | Đơn của công ty mình |
  | Trưởng phòng HCNS | Như nhân viên HCNS cho mọi công ty; ghi nghỉ việc trực tiếp có hiệu lực ngay; duyệt khai báo nghỉ việc của nhân viên HCNS | Mọi đơn |
  | Giám đốc công ty | Phê duyệt hoặc không đồng ý ở bước Giám đốc cho người thuộc công ty mình | Đơn của công ty mình |
  | Chủ tịch | Xử lý bước khi chính mình giữ bước (R2); ghi nghỉ việc trực tiếp | Tất cả |
  | Quản trị hệ thống | Không dùng chức năng này | – |

**Đề xuất**

- **D1** *Chưa đúng* — R4, R10: theo quyết định họp, người nhận việc nghỉ việc thì việc chuyển sang cấp trên của người đó; hiện Trưởng bộ phận tự chọn người nhận (người khác hoặc chính mình), chỉ khi người được chọn không còn hợp lệ mới chuyển cho cấp trên. Cần mặc định điền sẵn cấp trên trực tiếp làm người nhận việc dở, người theo dõi việc đã giao và người thay quản lý; Trưởng bộ phận đổi sang người khác thì ghi lý do. BA chốt có giữ quyền đổi hay không.
- **D2** *Chưa đúng* — R2, R13: hiện các bước còn gọi "Giám đốc khối", "Kế toán trưởng nhóm" theo cấp Nhóm; cơ cấu mới bỏ cấp Nhóm (TOCHUC) nên cần gọi Giám đốc công ty và Kế toán trưởng, người giữ bước xác định theo công ty của người xin nghỉ.
- **D3** *Bổ sung* — Hạn thanh toán khi nghỉ việc: trong 14 ngày làm việc kể từ ngày chấm dứt hợp đồng, công ty phải thanh toán đủ các khoản và trả sổ BHXH (Bộ luật Lao động 2019 Điều 48; kéo dài tối đa 30 ngày trong trường hợp luật cho phép). Phần mềm đếm hạn từ ngày làm việc cuối, nhắc HCNS và KTTH, cảnh báo khi quá hạn. Lý do: rủi ro pháp lý, bị phạt vi phạm hành chính.
- **D4** *Bổ sung* — Danh sách việc khi nghỉ việc (offboarding checklist, theo Odoo HR "Offboarding plan"): ngoài năm mục của R5, thêm báo giảm BHXH, chốt sổ BHXH, thu hồi quyền phần mềm Kế toán, lập quyết định chấm dứt hợp đồng; danh sách mặc định do Trưởng phòng HCNS cấu hình theo công ty, mỗi mục có người phụ trách và hạn. Lý do: hiện các việc sau phê duyệt không được theo dõi.
- **D5** *Bổ sung* — Lý do nghỉ việc chọn theo danh mục (tự nghỉ, hết hạn hợp đồng, sa thải, thoả thuận, nghỉ hưu, khác) như Odoo HR "Departure reason", HCNS cấu hình danh mục. Lý do: hiện chỉ ghi chữ tự do, không thống kê được tỷ lệ nghỉ việc theo lý do.

## 4. Edge case

*Khi nộp và duyệt*

- **E1** HCNS đã ghi nghỉ việc cho người này → nộp đơn bị chặn, phần mềm cho biết ngày làm việc cuối đã ghi.
- **E2** Tệp bị đổi đuôi (ví dụ tệp chạy được đổi thành .pdf) → bị từ chối.
- **E3** Không lấy được số liệu từ sổ kế toán → hồ sơ hiện "Sổ kế toán chưa lấy được" kèm lỗi; HCNS chưa xác nhận được mục công nợ tạm ứng cho tới khi lấy được số liệu hoặc ghi rõ đã đối chiếu với KTTH.
- **E4** Hai người cùng xử lý một bước một lúc (ví dụ hai nhân viên HCNS cùng xác nhận) → chỉ lần đầu có hiệu lực.
- **E5** Có hơn 500 đơn → danh sách "Tất cả" vẫn hiện đủ đơn người dùng được xem.

*Sau phê duyệt*

- **E6** Giám đốc phê duyệt khi ngày làm việc cuối đã qua → lần kiểm tra kế tiếp khoá tài khoản và bàn giao ngay.
- **E7** Đến ngày sau ngày làm việc cuối → tài khoản bị khoá và việc được bàn giao đúng ngày, kể cả khi không ai thao tác trên phần mềm.
- **E8** Người nhận việc chính là người đã giao việc đó → việc thành việc tự theo dõi của người nhận.
- **E9** Đã ghi nghỉ việc nhưng thực tế là điều chuyển → HCNS lập điều chuyển; đến ngày hiệu lực, ngày nghỉ việc bị huỷ (DIEUCHUYEN-E1).

**Đề xuất**

- **D6** *Chưa đúng* — E2: hiện chỉ kiểm tra đuôi tệp; cần kiểm tra nội dung thật của tệp.
- **D7** *Chưa đúng* — E3: hiện HCNS vẫn xác nhận được chỉ dựa vào tạm ứng trên TIMORI ONE, khoản nợ chỉ có trên sổ kế toán có thể bị bỏ sót; cần chặn như E3.
- **D8** *Chưa đúng* — E4: hiện có thể ghi hai lần và gửi thông báo trùng; cần chỉ nhận lần đầu, lần sau báo "đơn đã được xử lý".
- **D9** *Chưa đúng* — E5: hiện chỉ lấy 500 đơn mới nhất rồi mới lọc theo quyền; cần lọc theo quyền trước.
- **D10** *Chưa đúng* — E7: hiện khoá và bàn giao chỉ chạy khi có người đăng nhập, mở danh mục phòng ban, ghi nghỉ việc hoặc phần mềm Kế toán lấy danh sách; cần chạy theo lịch hằng ngày.
- **D11** *Bổ sung* — Người giữ bước (Trưởng bộ phận, HCNS, Giám đốc) nghỉ việc hoặc bị khoá khi đơn đang chờ → đơn chuyển cho cấp trên của người đó, báo người xin nghỉ. Lý do: đơn treo, người xin nghỉ không biết ai xử lý.
- **D12** *Bổ sung* — Người xin nghỉ chưa nộp bản nhiệm vụ tháng cuối hoặc cấp trên chưa chấm khi tới hạn chốt lương → nhắc cấp trên chấm phần đã làm trước ngày chốt. Lý do: R9 chỉ giữ dòng nhiệm vụ, không có gì bảo đảm tháng cuối được chấm.

## 5. Input & Output

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Ngày làm việc cuối | Ngày cuối còn làm việc | Bắt buộc; không ở quá khứ (đơn); không trước ngày vào làm (ghi trực tiếp) | 31/01/2027 |
| Lý do xin nghỉ | | Bắt buộc; tối đa 1.000 ký tự | Chuyển nơi ở |
| Đơn viết tay đã ký | Bản scan đơn | Bắt buộc; PDF, ảnh (JPG, PNG, WEBP, HEIC) hoặc Word; tối đa 10 MB; bổ sung, thay được khi đơn còn chờ | don-nghi-viec.pdf |
| Người nhận việc dở | Nhận việc đang giữ và vai trò phối hợp | Bắt buộc khi còn việc chưa xong; Trưởng bộ phận chọn (R4) | test.nhanvien2 |
| Người theo dõi việc đã giao | Theo dõi, xác nhận việc người nghỉ đã giao | Bắt buộc khi còn việc đã giao chưa xong (R4) | test.nhanvien2 |
| Người thay vị trí quản lý | Thay vị trí trưởng phòng, cấp trên trực tiếp | Bắt buộc khi người nghỉ là trưởng phòng hoặc có cấp dưới (R4) | test.truongbp |
| Chi phí cần thanh toán, thu hồi | Các khoản giữa công ty và người nghỉ | Bắt buộc khi Trưởng bộ phận đồng ý; tối đa 1.000 ký tự; không có thì ghi "Không có" | Không có |
| Cách xử lý công nợ tạm ứng | | Bắt buộc khi còn tạm ứng chưa quyết toán; HCNS ghi khi xác nhận; tối đa 500 ký tự | Trừ vào lương tháng 01 |
| Lý do không đồng ý | | Bắt buộc khi không đồng ý; tối đa 1.000 ký tự | Đang giữa dự án |
| Lý do, số quyết định (ghi trực tiếp) | | Bắt buộc; tối đa 500 ký tự | QĐ 05/2027 – hết hạn hợp đồng |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Mẫu đơn xin nghỉ việc | Khi nhân viên tải mẫu | Tệp Word điền sẵn họ tên, mã, chức danh, bộ phận, ngày vào làm, Trưởng bộ phận và bảng kê khai |
| Bảng kê khai kèm đơn | Khi nộp đơn | Chốt tại thời điểm nộp, lưu cùng đơn |
| Cảnh báo thời hạn báo trước | Khi xem trước, nộp và duyệt đơn | Người xin nghỉ, Trưởng bộ phận (R6) |
| Thông báo từng bước | Khi nộp, đồng ý, xác nhận, phê duyệt, không đồng ý, rút đơn | Người giữ bước tiếp theo, người xin nghỉ, Trưởng bộ phận, HCNS phụ trách |
| Danh sách thiết bị phải thu hồi | Khi Trưởng bộ phận đồng ý và khi phê duyệt | HCNS, Trưởng bộ phận, Giám đốc công ty, Kế toán trưởng |
| Ngày nghỉ việc trên hồ sơ | Khi phê duyệt hoặc ghi trực tiếp | Hồ sơ nhân sự; phần mềm Kế toán qua danh sách nhân sự |
| Khoá tài khoản | Từ ngày sau ngày làm việc cuối | Mọi phiên đăng nhập bị đăng xuất |
| Bàn giao tự động | Từ ngày sau ngày làm việc cuối | Mỗi người nhận một thông báo liệt kê việc mình nhận; người giao việc được báo việc đã đổi người |
| Lịch sử | Mỗi thao tác | Lịch sử đơn, hồ sơ nhân sự, công việc, phòng ban, hợp đồng |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| └ Nghỉ phép › Xin nghỉ việc | Xem bảng kê khai, tải mẫu, nộp, bổ sung tệp, rút đơn; đồng ý, xác nhận, phê duyệt, không đồng ý |
| **Nhân sự** | |
| └ Phòng ban & cấp trên | Ghi nghỉ việc trực tiếp, chọn người nhận bàn giao |

## 7. Tài khoản kiểm thử

Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người xin nghỉ | Nhân viên | Có cấp trên trực tiếp là trưởng phòng; chưa bị ghi nghỉ việc | test.nhanvien |
| Trưởng bộ phận | Nhân viên (là trưởng phòng) | Cấp trên trực tiếp của người xin nghỉ | test.truongbp |
| Người nhận việc dở, người theo dõi việc đã giao | Nhân viên | Cùng công ty, đang làm việc | test.nhanvien2 |
| HCNS xác nhận hồ sơ, thu hồi thiết bị | Nhân viên HCNS | Được giao công ty của người xin nghỉ (VHS) | test.hcns |
| Duyệt ghi nghỉ việc trực tiếp; xác nhận hồ sơ thay | Trưởng phòng HCNS | Phụ trách mọi công ty | test.truonghcns |
| Giám đốc phê duyệt | Giám đốc công ty | Được giao công ty của người xin nghỉ | test.giamdoc |
| Người giữ bước khi không có ai khác | Chủ tịch | – | test.chutich |

**Kịch bản thử nhanh:**

1. test.nhanvien → Công việc & Nghỉ phép › Nghỉ phép › Xin nghỉ việc → xem bảng kê khai, tải mẫu → nộp đơn với ngày làm việc cuối cách hôm nay vài tuần, đính kèm ảnh hoặc PDF.
2. test.truongbp → Đề nghị › Việc chờ tôi duyệt → Đồng ý, chọn test.nhanvien2 nhận việc dở và theo dõi việc đã giao, ghi chi phí "Không có".
3. test.hcns → mở đơn → kiểm tra đủ năm mục → Xác nhận.
4. test.giamdoc → Phê duyệt. Kết quả: hồ sơ test.nhanvien có ngày nghỉ việc; tài khoản dùng được tới hết ngày làm việc cuối.
5. Thử không đồng ý: test.nhanvien2 nộp đơn, test.truongbp không đồng ý có lý do → đơn kết thúc, hồ sơ không đổi.

Lưu ý: không chọn ngày làm việc cuối là hôm nay hoặc ngày đã qua. Sau ngày làm việc cuối test.nhanvien bị khoá và việc chuyển cho test.nhanvien2; muốn dùng lại thì nhờ test.chutich hoặc test.it mở lại (R8).
