# Kế hoạch nguồn tháng `NGUONTHANG`

> **Căn cứ:** Quy định Chủ tịch ngày 20/12/2026 và 21/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/cashplan.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Mỗi tháng, KTTH (kế toán phụ trách công ty) của từng công ty lập kế hoạch nguồn tiền cho tháng sau: tháng sau công ty cần chi bao nhiêu, có bao nhiêu tiền và tiền vào lúc nào, cân đối theo từng tuần. Phần mềm tự kéo phần lớn số liệu từ các nghiệp vụ khác (lịch trả nợ vay, lương, đợt thanh toán hợp đồng, đề nghị đang chờ, thấu chi, số dư quỹ, kế hoạch xuất hoá đơn, hạn mức vay còn lại); KTTH rà, sửa và nhập thêm. Tuần nào thiếu tiền thì phải có phương án bù đủ mới gửi duyệt được. Mục tiêu là đến ngày 25 hằng tháng, mọi công ty đều có kế hoạch nguồn tháng sau đã được duyệt, và lãnh đạo xem được bức tranh nguồn tiền của toàn Group. Giai đoạn đầu kế hoạch chỉ để theo dõi, không chặn chứng từ thu chi.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["KTTH rà bản nháp, sửa và nhập thêm dòng"] --> B["KTTH lập phương án bù cho tuần thiếu tiền"]
    B --> C["KTTH gửi duyệt"]
    C --> D{"Kế toán trưởng nhóm → CFO → Giám đốc khối → Chủ tịch"}
    D -- "Trả lại" --> A
    D -- "Duyệt" --> E["Lãnh đạo theo dõi thực tế so với kế hoạch"]
    E -- "Mở lại" --> A
    E --> F(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Công ty có Kế toán trưởng nhóm và Giám đốc khối | Kế toán trưởng nhóm → CFO → Giám đốc khối → Chủ tịch | `ktt → cfo → dir → chair` |
| Công ty không có Kế toán trưởng nhóm | CFO → Giám đốc khối → Chủ tịch | `cfo → dir → chair` |
| Công ty không có Giám đốc khối | Kế toán trưởng nhóm → CFO → Chủ tịch | `ktt → cfo → chair` |
| Công ty không có cả hai | CFO → Chủ tịch | `cfo → chair` |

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
    draft --> ktt: Gửi duyệt
    ktt --> cfo: Duyệt
    cfo --> dir: Duyệt
    dir --> chair: Duyệt
    chair --> approved: Duyệt
    cfo --> returned: Trả lại
    returned --> ktt: Gửi lại
    approved --> returned: Mở lại
    approved --> [*]
```

**Ghi chú**

- Sơ đồ vẽ tuyến đủ bốn bước; bước công ty không có người giữ vai trò thì bỏ qua (xem Các trường hợp).
- Ở mọi bước đang chờ, người duyệt đều trả lại được.
- Kế hoạch không có trạng thái hủy và không xoá được.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chưa lập | Công ty chưa có kế hoạch cho tháng đó (chỉ hiện trên màn hình, không lưu) | `none` | – |
| Đang lập | Bản nháp do phần mềm hoặc KTTH tạo, KTTH đang rà | `draft` | `create` · `run_daily()` |
| Chờ Kế toán trưởng | Chờ Kế toán trưởng nhóm duyệt | `ktt` | `submit` |
| Chờ CFO | Chờ CFO duyệt | `cfo` | `submit` · `approve` |
| Chờ Giám đốc khối | Chờ Giám đốc khối duyệt | `dir` | `approve` |
| Chờ Chủ tịch | Chờ Chủ tịch duyệt | `chair` | `approve` |
| Đã duyệt | Duyệt xong; dùng để theo dõi thực tế trong tháng | `approved` | `approve` (bước Chủ tịch) |
| Bị trả lại | Người duyệt trả lại hoặc Chủ tịch / CFO mở lại; KTTH sửa và gửi lại | `returned` | `reject` · `reopen` |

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
| Bản nháp kế hoạch tháng sau | Mỗi sáng (sau 6 giờ) từ ngày 20, cho công ty đang hoạt động, đã có thu chi và có KTTH, nếu chưa có kế hoạch | Báo KTTH của công ty | `run_daily()` |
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

**Quy tắc**

- **R1** Mỗi công ty mỗi tháng chỉ có một kế hoạch nguồn. KTTH tự tạo được bất cứ lúc nào, không cần chờ bản nháp ngày 20.
- **R2** Chỉ gửi duyệt được khi:
  - Có ít nhất một dòng nguồn cần.
  - Tuần nào tồn cuối âm thì đã có phương án bù đủ số thiếu. Chưa đủ thì phần mềm chặn và báo thiếu từ tuần nào, còn phải bù bao nhiêu.
- **R3** Tuyến duyệt xác định lại mỗi lần gửi, theo người đang giữ vai trò ở công ty lúc đó.
- **R4** Chỉ nguồn có mức Chắc chắn hoặc Khả năng cao được tính vào cân đối. Nguồn Chưa chắc và hạn mức vay còn lại hiện riêng là nguồn dự phòng.
- **R5** Dòng không ghi ngày được rải đều các tuần; phần lẻ dồn vào tuần cuối.
- **R6** Dòng tự kéo là dòng phần mềm lấy từ nghiệp vụ khác; KTTH sửa được. "Lấy lại số tự động" chỉ thay các dòng tự kéo chưa bị sửa tay; dòng đã sửa tay và dòng nhập tay được giữ. Dòng tự kéo đã bị xoá thì được kéo lại.
- **R7** Trả lại và mở lại phải ghi lý do ít nhất 5 ký tự. Mở lại dùng khi số liệu thay đổi lớn sau khi duyệt, để KTTH lập lại.
- **R8** Kế hoạch không chặn chứng từ thu chi; thực tế lệch kế hoạch chỉ để theo dõi.

**Edge case**

*Số tự kéo*

- **E1** Kỳ trả nợ vay đã quá hạn từ tháng trước mà chưa chi → kéo vào tuần đầu của tháng kế hoạch.
- **E2** Đề nghị đang chờ có hạn ngoài tháng kế hoạch → tính vào tuần đầu.
- **E3** Đề nghị đã duyệt, đã thành chứng từ chi nhưng Ngân quỹ chưa chi → phải nằm trong nguồn cần. ⚠ Hiện chỉ kéo đề nghị đang chờ duyệt, các khoản này bị bỏ sót.
- **E4** Tồn quỹ đầu tháng → phải là số dư dự kiến đầu tháng kế hoạch. ⚠ Hiện lấy số dư sổ quỹ tại ngày lập (thường ngày 20), chưa trừ thu chi còn lại của tháng hiện tại.
- **E5** Hoá đơn đã xuất, khách đã trả một phần → chỉ tính phần còn phải thu. ⚠ Hiện tính toàn bộ giá trị hoá đơn; hoá đơn không ghi hạn thanh toán thì lấy ngày dự kiến xuất làm ngày thu, chưa cộng số ngày được nợ.
- **E6** Hạn mức vay đã quá ngày đáo hạn → không tính là nguồn dự phòng. ⚠ Hiện vẫn tính phần hạn mức còn trống.
- **E7** Lịch trả nợ vay hoặc hạn mức tính lỗi → vẫn tạo kế hoạch, bỏ qua phần đó. ⚠ Hiện không báo gì, KTTH không biết kế hoạch thiếu dòng trả nợ vay.
- **E8** Công ty chưa có kỳ lương nào → không có dòng lương; KTTH tự nhập.

*Lập, gửi và duyệt*

- **E9** Phần mềm và KTTH cùng tạo kế hoạch cho một công ty, một tháng → chỉ lưu một kế hoạch; lần tạo sau mở kế hoạch đã có.
- **E10** Bản nháp do phần mềm tự tạo → KTTH phải nhận thông báo duyệt xong hoặc bị trả lại. ⚠ Hiện thông báo chỉ gửi người tạo, bản nháp tự tạo không có người tạo nên KTTH không nhận được.
- **E11** Chủ tịch hoặc CFO mở lại kế hoạch đã duyệt → KTTH phải được báo. ⚠ Hiện không gửi thông báo.
- **E12** Lịch chạy không hoạt động đúng ngày 25 → Chủ tịch, CFO vẫn phải được báo. ⚠ Hiện chỉ báo khi chạy đúng ngày 25, các ngày sau không báo bù.

*Theo dõi thực tế*

- **E13** Thực tế thu chi trong tháng → chỉ tính thu chi thật với bên ngoài. ⚠ Hiện cộng mọi bút toán đã ghi sổ, kể cả chuyển tiền giữa các tài khoản cùng công ty (màn hình có ghi chú), nên thu và chi thực tế cùng bị đội lên.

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

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Tổng quan** | |
| └ Kế hoạch nguồn tháng | Tạo, sửa dòng, lấy lại số tự động, gửi duyệt, duyệt, trả lại, mở lại, xem toàn Group, xem thực tế so với kế hoạch, xuất Excel |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập kế hoạch | KTTH – Phụ trách kế toán | Được giao công ty VHS | test.ktth |
| Kế toán trưởng nhóm | Kế toán trưởng nhóm | Được giao công ty VHS | test.kttruong |
| CFO (duyệt, mở lại) | Giám đốc tài chính (CFO) | – | test.cfo |
| Giám đốc khối | Giám đốc khối | Được giao công ty VHS | test.giamdoc |
| Chủ tịch (duyệt, mở lại, nhận báo ngày 25) | Chủ tịch | – | test.chutich |
| Người chỉ xem | Kế toán ngân sách – vay vốn | – | test.ktngansach |
| Người không được xem | Kiểm soát nội bộ, Ngân quỹ – Thanh toán | – | test.ksnb, test.nganquy |
| KTTH ở công ty không có Kế toán trưởng nhóm hoặc Giám đốc khối (tuyến rút gọn) | KTTH – Phụ trách kế toán | Công ty không có vai trò đó | test.ktth.mpn – công ty MPN không có Kế toán trưởng nhóm và chưa giao Giám đốc |

**Kịch bản thử nhanh:**

1. Đăng nhập test.ktth → Tổng quan › Kế hoạch nguồn tháng → chọn VHS, tháng 01/2027 → mở bản nháp phần mềm đã tạo từ ngày 20, chưa có thì bấm tạo. Mong đợi: có các dòng tự kéo như tồn quỹ đầu tháng, chi thường xuyên, trả nợ của hai khoản vay test nếu đến kỳ.
2. Thêm một dòng nguồn cần nhóm "Thuế phải nộp" → Gửi duyệt. Nếu có tuần thiếu tiền, phần mềm chặn và báo thiếu từ tuần nào, còn phải bù bao nhiêu; thêm dòng phương án bù có ngày dự kiến, người chịu trách nhiệm, đủ số thiếu rồi gửi lại.
3. test.kttruong vào Đề nghị › Việc chờ tôi duyệt → Trả lại, ghi lý do. Mong đợi: Bị trả lại; test.ktth sửa và gửi lại được.
4. Lần lượt test.kttruong, test.cfo, test.giamdoc, test.chutich duyệt. Mong đợi: Đã duyệt.
5. test.cfo mở lại kế hoạch, ghi lý do ít nhất 5 ký tự. Mong đợi: Bị trả lại. test.ktngansach xem được kế hoạch nhưng không sửa được; test.ksnb không thấy mục Kế hoạch nguồn tháng.
