# Kế hoạch nguồn tháng `NGUONTHANG`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 20/12/2026 và 21/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/cashplan.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Mỗi tháng, KTTH của từng công ty lập kế hoạch nguồn tiền cho tháng sau: tháng sau công ty cần chi bao nhiêu, có bao nhiêu tiền và tiền vào lúc nào, cân đối theo từng tuần. Phần mềm tự kéo phần lớn số liệu từ các nghiệp vụ khác (lịch trả nợ vay, lương, đợt thanh toán hợp đồng, đề nghị đang chờ, thấu chi, số dư quỹ, kế hoạch xuất hoá đơn, hạn mức vay còn lại); KTTH rà, sửa và nhập thêm. Tuần nào thiếu tiền thì phải có phương án bù đủ mới gửi duyệt được. Mục tiêu là đến ngày 25 hằng tháng, mọi công ty đều có kế hoạch nguồn tháng sau đã được duyệt, và lãnh đạo xem được bức tranh nguồn tiền của toàn Group. Giai đoạn đầu kế hoạch chỉ để theo dõi, không chặn chứng từ thu chi.

**Yêu cầu kỹ thuật:** Phần mềm tự tạo bản nháp từ ngày 20 và báo lãnh đạo vào ngày 25; lịch chạy mỗi sáng sau 6 giờ. Chưa có số liệu về khối lượng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["KTTH rà bản nháp, sửa và nhập thêm dòng"] --> B["KTTH lập phương án bù cho tuần thiếu tiền"]
    B --> C["KTTH gửi duyệt"]
    C --> D{"Duyệt theo tuyến"}
    D -- "Trả lại" --> A
    D -- "Duyệt xong" --> E["Lãnh đạo theo dõi thực tế so với kế hoạch"]
    E -- "Chủ tịch / CFO mở lại" --> A
    E --> F(["Kết thúc"])
```

Từ ngày 20, phần mềm tự tạo bản nháp kế hoạch tháng sau cho từng công ty, đã điền sẵn các dòng tự kéo, và báo KTTH. KTTH cũng có thể tự tạo kế hoạch bất cứ lúc nào. KTTH rà từng dòng, sửa số, nhập thêm các khoản phần mềm chưa biết (thuế phải nộp, khoản thu khác…). Nếu có tuần tồn cuối âm, KTTH thêm phương án bù (giải ngân hạn mức, vay nội bộ, lùi chi, đẩy thu, xin thấu chi…) cho đủ số thiếu rồi gửi duyệt. Kế hoạch đi qua các bước duyệt theo tuyến; bị trả lại thì về KTTH sửa và gửi lại. Sau khi duyệt, trong tháng phần mềm đặt thu chi thực tế cạnh kế hoạch để theo dõi. Nếu số liệu thay đổi lớn, Chủ tịch hoặc CFO mở lại để KTTH lập lại.

**Tuyến duyệt**

Mọi kế hoạch đi cùng một tuyến; bước nào công ty không có người giữ vai trò đó thì bỏ:

| Bước | Người duyệt | Mã |
|---|---|---|
| 1 | Kế toán trưởng nhóm của công ty (bỏ nếu công ty không có) | `ktt` |
| 2 | CFO (luôn có) | `cfo` |
| 3 | Giám đốc khối của công ty (bỏ nếu công ty không có) | `dir` |
| 4 | Chủ tịch (luôn có) | `chair` |

- Tuyến được xác định mỗi lần gửi.

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Đang lập" as draft
    state "Chờ Kế toán trưởng" as ktt
    state "Chờ CFO" as cfo
    state "Chờ Giám đốc khối" as dir
    state "Chờ Chủ tịch" as chair
    state "Đã duyệt" as approved
    state "Bị trả lại" as returned
    [*] --> draft: Tạo
    draft --> ktt: Gửi
    ktt --> cfo: Duyệt
    cfo --> dir: Duyệt
    dir --> chair: Duyệt
    chair --> approved: Duyệt
    cfo --> returned: Trả lại
    returned --> ktt: Gửi lại
    approved --> returned: Mở lại
    approved --> [*]
```

Sơ đồ thể hiện tuyến đủ bốn bước. Ở mọi bước đang chờ, người duyệt có thể trả lại. Kế hoạch không có trạng thái hủy và không xoá được; mỗi công ty mỗi tháng chỉ có một kế hoạch.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chưa lập | Công ty chưa có kế hoạch cho tháng đó (chỉ hiện trên màn hình, không lưu) | `none` |
| Đang lập | Bản nháp do phần mềm hoặc KTTH tạo, KTTH đang rà | `draft` |
| Chờ Kế toán trưởng | | `ktt` |
| Chờ CFO | | `cfo` |
| Chờ Giám đốc khối | | `dir` |
| Chờ Chủ tịch | | `chair` |
| Đã duyệt | Duyệt xong; dùng để theo dõi thực tế trong tháng | `approved` |
| Bị trả lại | Người duyệt trả lại hoặc Chủ tịch / CFO mở lại; KTTH sửa và gửi lại | `returned` |

## 3. Input & Output

**Input** – mỗi kế hoạch gồm các dòng thuộc ba phần: Nguồn cần, Nguồn có, Phương án bù. Thông tin của một dòng:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Phần | Có | Nguồn cần, Nguồn có hoặc Phương án bù; không đổi được sau khi tạo dòng | `side` |
| Nhóm | Có | Theo bảng nhóm dưới | `grp` |
| Nội dung | Có | 3 đến 300 ký tự | `label` |
| Số tiền | Có | Lớn hơn 0 | `amount` |
| Ngày dự kiến | Bắt buộc với phương án bù | Phải trong tháng kế hoạch. Bỏ trống thì số tiền được rải đều các tuần | `due_date` |
| Mức ưu tiên | Nguồn cần | Cao, Trung bình (mặc định), Thấp | `priority` |
| Mức chắc chắn | Nguồn có | Chắc chắn, Khả năng cao (mặc định), Chưa chắc (mặc định cho công nợ quá hạn) | `certainty` |
| Người chịu trách nhiệm | Với phương án bù | Tối đa 120 ký tự | `owner` |
| Công ty bên kia | Với nhóm nội bộ | Một công ty khác trong Group | `partner_company_id` |
| Ghi chú | Không | Tối đa 500 ký tự | `note` |

**Theo nhóm** – các nhóm dòng và số phần mềm tự kéo:

| Phần | Nhóm | Phần mềm tự kéo | Mã |
|---|---|---|---|
| Nguồn cần | Trả nợ vay (gốc, lãi) | Các kỳ trả gốc, lãi trong tháng chưa chi, theo lịch trả nợ; ưu tiên Cao | `vay` |
| Nguồn cần | Lương, bảo hiểm, thuế TNCN | Lương thực lĩnh (ngày 15), bảo hiểm bắt buộc (cuối tháng), thuế TNCN (ngày 20) theo kỳ lương gần nhất; ưu tiên Cao | `luong` |
| Nguồn cần | Thanh toán nhà cung cấp theo hợp đồng | Đợt thanh toán và kỳ hợp đồng mua định kỳ đến hạn trong tháng, chưa chi | `hopdong` |
| Nguồn cần | Đề nghị thanh toán, tạm ứng đang chờ | Đề nghị đang chờ duyệt hoặc chưa lập được chứng từ | `denghi` |
| Nguồn cần | Thuế phải nộp | Không, KTTH nhập | `thue` |
| Nguồn cần | Chi thường xuyên | Trung bình "Chi khác" 3 tháng liền trước tháng hiện tại, rải đều các tuần | `thuongxuyen` |
| Nguồn cần | Xoá quỹ âm, thấu chi đến hạn | Thấu chi đã duyệt chưa xoá, hạn hoàn trả đến hết tháng kế hoạch; ưu tiên Cao | `thauchi` |
| Nguồn cần | Cho vay / chuyển nội bộ trong Group | Không, KTTH nhập | `noibo` |
| Nguồn cần | Khoản khác, đầu tư | Không, KTTH nhập | `khac` |
| Nguồn có | Tồn quỹ đầu tháng | Số dư sổ quỹ từng tài khoản đang dùng tại ngày lập; Chắc chắn | `tonquy` |
| Nguồn có | Thu khách hàng theo hợp đồng | Kế hoạch xuất hoá đơn Chờ xuất hoặc Đã xuất có hạn trong tháng; đợt thu và kỳ hợp đồng bán định kỳ trong tháng chưa có kế hoạch hoá đơn; Khả năng cao | `khachhang` |
| Nguồn có | Công nợ quá hạn dự kiến thu | Không, KTTH nhập | `congno` |
| Nguồn có | Góp vốn, vay nội bộ trong Group | Không, KTTH nhập | `noibo` |
| Nguồn có | Thu khác | Không, KTTH nhập | `khac` |
| Nguồn có | Hạn mức vay còn giải ngân được | Hạn mức còn trống của công ty; là nguồn dự phòng | `hanmuc` |
| Phương án bù | Giải ngân hạn mức, Vay nội bộ, Lùi khoản chi ưu tiên thấp, Đẩy thu công nợ, Xin thấu chi, Phương án khác | Không, KTTH nhập | `giaingan` · `noibo` · `luichi` · `daythu` · `thauchi` · `khac` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Bản nháp kế hoạch tháng sau | Mỗi sáng từ ngày 20, cho công ty đang hoạt động, đã có thu chi và có KTTH, nếu chưa có kế hoạch | Báo KTTH của công ty | `run_daily()` |
| Cân đối theo tuần | Luôn tính lại khi xem | 5 tuần: 1–7, 8–14, 15–21, 22–28, 29 đến hết tháng. Mỗi tuần: tồn đầu, thu, chi, phương án bù, tồn cuối; số thiếu nhất, tuần bắt đầu thiếu, số còn phải bù | `balance()` |
| Xem toàn Group | Khi xem nhiều công ty | Cộng các kế hoạch, bỏ các dòng vay / cho vay nội bộ; bảng theo từng công ty | `view()` |
| Thông báo chờ duyệt | Khi gửi và mỗi lần chuyển bước | Người duyệt của bước tiếp theo | `_notify()` |
| Thông báo kết quả | Khi duyệt xong hoặc bị trả lại (kèm lý do) | Người tạo kế hoạch | `_notify()` |
| Báo công ty chưa có kế hoạch được duyệt | Ngày 25 | Chủ tịch, CFO | `run_daily()` |
| Đánh dấu trễ | Từ sau ngày 25 với kế hoạch tháng sau, hoặc tháng kế hoạch đã đến mà chưa duyệt | Trên màn hình | `late` |
| Thực tế so với kế hoạch | Khi tháng kế hoạch đã bắt đầu | Thu, chi đã ghi sổ theo tuần đặt cạnh kế hoạch; tuần chi thực tế vượt kế hoạch hơn 10% tô đỏ | `actual()` |
| Việc chờ tôi duyệt | Khi kế hoạch đang chờ | Người duyệt bước hiện tại | `todo()` |
| Lịch sử | Mỗi thao tác | Trên kế hoạch | `cash_plan_events` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Mỗi công ty mỗi tháng chỉ có một kế hoạch nguồn.
- **R2** Chỉ KTTH của công ty được tạo, sửa, lấy lại số và gửi duyệt; chỉ khi kế hoạch Đang lập hoặc Bị trả lại.
- **R3** Kế hoạch phải có ít nhất một dòng nguồn cần mới gửi duyệt được.
- **R4** Tuần nào tồn cuối âm thì phải có phương án bù đủ số thiếu mới gửi duyệt được.
- **R5** Chỉ nguồn có mức Chắc chắn hoặc Khả năng cao được tính vào cân đối. Nguồn Chưa chắc và hạn mức vay còn lại hiện riêng là nguồn dự phòng.
- **R6** Dòng không ghi ngày được rải đều các tuần; phần lẻ dồn vào tuần cuối.
- **R7** Mỗi phương án bù phải có ngày dự kiến và người chịu trách nhiệm.
- **R8** Dòng tự kéo sửa được. "Lấy lại số tự động" chỉ thay các dòng tự kéo chưa bị sửa tay; dòng đã sửa tay và dòng nhập tay được giữ.
- **R9** Khi xem toàn Group, các dòng vay / cho vay nội bộ giữa các công ty trong Group được bỏ ra vì triệt tiêu nhau.
- **R10** Trả lại và mở lại phải ghi lý do ít nhất 5 ký tự.
- **R11** Chỉ Chủ tịch hoặc CFO được mở lại kế hoạch đã duyệt.
- **R12** Kế hoạch không chặn chứng từ thu chi; thực tế lệch kế hoạch chỉ được tô đỏ để theo dõi.

**Edge case**

*Số tự kéo*

- **E1** Kỳ trả nợ vay đã quá hạn từ tháng trước mà chưa chi → được kéo vào tuần đầu của tháng kế hoạch.
- **E2** Đề nghị đang chờ có hạn ngoài tháng kế hoạch → được tính vào tuần đầu.
- **E3** Đề nghị đã duyệt và đã thành chứng từ chi nhưng Ngân quỹ chưa chi → vẫn phải nằm trong nguồn cần. ⚠ Hiện phần mềm chỉ kéo đề nghị đang chờ duyệt, không kéo chứng từ chi đã lập mà chưa chi, nên các khoản này bị bỏ sót.
- **E4** Tồn quỹ đầu tháng → phải là số dư dự kiến đầu tháng kế hoạch. ⚠ Hiện phần mềm lấy số dư sổ quỹ tại ngày lập (thường là ngày 20), chưa trừ các khoản còn thu chi trong phần còn lại của tháng hiện tại.
- **E5** Kế hoạch hoá đơn đã xuất và khách đã trả một phần → chỉ phần còn phải thu được tính. ⚠ Hiện phần mềm tính toàn bộ giá trị hoá đơn, và lấy ngày dự kiến xuất làm ngày thu khi hoá đơn không ghi hạn thanh toán cụ thể (chưa cộng số ngày được nợ).
- **E6** Hạn mức vay đã quá ngày đáo hạn → không được tính là nguồn dự phòng. ⚠ Hiện phần mềm vẫn tính phần hạn mức còn trống, không xét ngày đáo hạn của hạn mức.
- **E7** Lịch trả nợ vay hoặc hạn mức tính lỗi → phần mềm vẫn tạo kế hoạch, bỏ qua phần đó. ⚠ Hiện không có thông báo nào, nên KTTH không biết kế hoạch đang thiếu dòng trả nợ vay.
- **E8** Công ty chưa có kỳ lương nào → không có dòng lương; KTTH tự nhập.
- **E9** KTTH xoá một dòng tự kéo rồi bấm "Lấy lại số tự động" → dòng đó được kéo lại (R8).

*Lập, gửi và duyệt*

- **E10** Phần mềm và KTTH cùng tạo kế hoạch cho một công ty, một tháng → chỉ một kế hoạch được lưu; lần tạo sau mở kế hoạch đã có (R1).
- **E11** Ngày dự kiến của dòng nhập tay ngoài tháng kế hoạch → phần mềm chặn.
- **E12** Gửi duyệt khi còn tuần thiếu tiền → phần mềm chặn và cho biết thiếu từ tuần nào, còn phải bù bao nhiêu (R4).
- **E13** Bản nháp do phần mềm tự tạo → không có người tạo. ⚠ Hiện thông báo duyệt xong hoặc bị trả lại chỉ gửi cho người tạo, nên KTTH không nhận được thông báo kết quả của các kế hoạch này.
- **E14** Chủ tịch hoặc CFO mở lại kế hoạch đã duyệt → kế hoạch về Bị trả lại kèm lý do. ⚠ Hiện phần mềm không gửi thông báo cho KTTH khi mở lại.
- **E15** Lịch chạy không hoạt động đúng ngày 25 → Chủ tịch, CFO phải vẫn được báo. ⚠ Hiện phần mềm chỉ báo khi chạy đúng ngày 25; các ngày sau không báo bù.

*Theo dõi thực tế*

- **E16** Thực tế thu chi trong tháng → chỉ tính thu chi thật với bên ngoài. ⚠ Hiện phần mềm cộng mọi bút toán đã ghi sổ, kể cả chuyển tiền giữa các tài khoản của cùng công ty (màn hình có ghi chú điều này), nên thu và chi thực tế cùng bị đội lên.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| KTTH | Tạo, sửa dòng, lấy lại số, gửi duyệt kế hoạch của công ty mình khi Đang lập hoặc Bị trả lại; xem kế hoạch của công ty mình | `chief_accountant` |
| Kế toán trưởng nhóm | Duyệt hoặc trả lại ở bước Kế toán trưởng; xem kế hoạch các công ty mình phụ trách | `group_chief` |
| CFO | Duyệt hoặc trả lại ở bước CFO; mở lại kế hoạch đã duyệt; xem tất cả và toàn Group | `cfo` |
| Giám đốc khối | Duyệt hoặc trả lại ở bước Giám đốc khối; xem kế hoạch công ty mình | `director` |
| Chủ tịch | Duyệt hoặc trả lại ở bước Chủ tịch; mở lại kế hoạch đã duyệt; xem tất cả và toàn Group | `chairman` |
| Kế toán ngân sách | Chỉ xem, mọi công ty và toàn Group | `budget` |
| Các vai trò khác (kể cả Kiểm soát nội bộ, Ngân quỹ) | Không xem được kế hoạch nguồn | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Nguồn cần | Các khoản công ty phải chi trong tháng | `side='out'` |
| Nguồn có | Tiền hiện có và các khoản dự kiến thu trong tháng | `side='in'` |
| Phương án bù | Cách xử lý số tiền thiếu của một tuần | `side='fix'` |
| Dòng tự kéo | Dòng phần mềm lấy từ nghiệp vụ khác; đã sửa tay thì không bị thay khi lấy lại số | `source='auto'` · `edited` |
| Nguồn dự phòng | Nguồn Chưa chắc và hạn mức vay còn lại; hiện riêng, không tính vào cân đối | `unsure` · `reserve` |
| Tồn cuối tuần | Tồn đầu tháng cộng thu, trừ chi, cộng phương án bù luỹ kế đến hết tuần | `close` |
| Thiếu nhất trong tháng | Tồn cuối tuần âm nhiều nhất khi chưa tính phương án bù | `short` |
| Còn phải bù | Tồn cuối tuần âm nhiều nhất sau khi đã tính phương án bù | `left` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| TNCN | Thu nhập cá nhân | `pit` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Khoản vay | Cung cấp các kỳ trả gốc, lãi trong tháng và hạn mức vay còn giải ngân được |
| Bảng lương | Cung cấp lương thực lĩnh, bảo hiểm, thuế thu nhập cá nhân của kỳ lương gần nhất |
| Quản lý hợp đồng | Cung cấp đợt thanh toán hợp đồng mua, đợt thu hợp đồng bán, kỳ hợp đồng định kỳ đến hạn trong tháng |
| Đề nghị tạm ứng / thanh toán | Cung cấp các đề nghị đang chờ duyệt |
| Thấu chi & xoá quỹ âm | Cung cấp các khoản thấu chi đã duyệt chưa xoá, đến hạn hoàn trả |
| Xuất hoá đơn & thu tiền | Cung cấp các khoản dự kiến thu theo kế hoạch xuất hoá đơn |
| Chứng từ thu chi | Cung cấp số dư sổ quỹ, trung bình chi khác và thu chi thực tế đã ghi sổ để so với kế hoạch |
| Việc chờ tôi duyệt | Liệt kê kế hoạch nguồn đang chờ từng người duyệt |
