# Chứng từ kế toán `CHUNGTUKT`

> **Căn cứ:** mã nguồn `Timori-ke-toan-app/server.mjs` (lập, ghi sổ, bỏ ghi sổ, hủy, khóa sổ), `fundsync.mjs` (nhận chứng từ từ TIMORI ONE), `suspend.mjs`, `test-sua-sai.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Chứng từ kế toán là nơi mọi nghiệp vụ kinh tế được ghi vào sổ của từng công ty trong phần mềm TIMORI ONE · Kế toán. Chứng từ đến từ ba nguồn: kế toán viên lập tay, phần mềm tự lấy về từ chứng từ thu chi đã ghi sổ ở TIMORI ONE, và các phân hệ cuối kỳ tự lập (khấu hao, lương, giá thành, dự phòng, kết chuyển). Chứng từ chỉ vào sổ sách và báo cáo khi đã ghi sổ. Khi phát hiện sai, Kế toán trưởng bỏ ghi sổ để sửa. Hết kỳ, Kế toán trưởng khóa sổ; từ đó không ai sửa được số liệu kỳ đó trừ khi Chủ tịch mở lại.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph QT["TIMORI ONE – Thu Chi, Quỹ TM, Thanh toán đối tác, Bảng lương"]
        A0["Ngân quỹ, kế toán ghi sổ chứng từ thu chi"]
    end
    A0 --> B
    A["Kế toán viên lập chứng từ"] --> B["Kế toán viên kiểm tra, ghi sổ"]
    B -- "Phát hiện sai" --> D["Kế toán trưởng bỏ ghi sổ"]
    D --> E["Kế toán viên sửa hoặc hủy"]
    E --> B
    B -- "Hết kỳ" --> F["Kế toán trưởng khóa sổ"]
    F -- "Cần sửa kỳ đã khóa" --> G{"Chủ tịch mở lại kỳ"}
    G -- "Mở khóa" --> D
    F --> H(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Chứng từ thông thường | Không duyệt; kế toán viên ghi sổ | – |
| Chứng từ có ngày thuộc thời gian công ty tạm ngừng kinh doanh | Kế toán trưởng lập → Chủ tịch duyệt từng chứng từ → ghi sổ | `susp_ok_by` |
| Sửa số liệu của kỳ đã khóa sổ | Chủ tịch mở lại kỳ → Kế toán trưởng bỏ ghi sổ → sửa → ghi sổ → khóa lại | `locked_until` |

## 2. Sơ đồ trạng thái

### 2.1. Chứng từ

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Đã ghi sổ" as posted
    state "Đã hủy" as cancelled
    [*] --> draft: Lập tay, nhận từ TIMORI ONE, nhập hóa đơn
    [*] --> posted: Phân hệ cuối kỳ tự lập
    draft --> posted: Ghi sổ
    posted --> draft: Kế toán trưởng bỏ ghi sổ
    draft --> cancelled: Hủy
    cancelled --> draft: Khôi phục
    posted --> [*]
```

**Ghi chú**

- Chứng từ đã ghi sổ muốn hủy phải bỏ ghi sổ trước.
- Chứng từ do phân hệ cuối kỳ tự lập không khôi phục được sau khi hủy (R4).
- Khóa sổ không phải trạng thái của chứng từ mà là ngày khóa của công ty (R3).
- Duyệt chứng từ thời gian tạm ngừng là bước gắn vào chứng từ, không đổi trạng thái chứng từ (xem 2.2).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | Đã lưu nhưng chưa vào sổ sách, báo cáo; còn sửa được | `draft` | lập chứng từ (`POST /api/vouchers`) · đồng bộ TIMORI ONE · nhập hóa đơn · `unpost` · `restore` |
| Đã ghi sổ | Đã vào sổ sách, báo cáo tài chính, tờ khai; không sửa được trừ khi Kế toán trưởng bỏ ghi sổ | `posted` | `post` · phân hệ cuối kỳ tự lập · phần mềm tự ghi sổ chứng từ từ TIMORI ONE |
| Đã hủy | Không còn hiệu lực, không vào sổ; khôi phục được về Nháp (trừ chứng từ phần mềm tự lập) | `cancelled` | `cancel` |

### 2.2. Duyệt chứng từ thời gian tạm ngừng

```mermaid
stateDiagram-v2
    state "Chờ Chủ tịch duyệt" as wait
    state "Đã duyệt" as ok
    [*] --> wait: Kế toán trưởng lập chứng từ có ngày thuộc thời gian ngừng
    wait --> ok: Chủ tịch bấm Duyệt – tạm ngừng
    ok --> wait: Chứng từ bị sửa
    ok --> [*]: Ghi sổ
```

**Ghi chú**

- Chỉ duyệt được khi chứng từ đang Nháp và có ngày thuộc thời gian tạm ngừng.
- Chưa duyệt thì không ghi sổ được.
- Chứng từ tạm ngừng lấy từ TIMORI ONE được coi là Chủ tịch đã duyệt bên đó.
- Sửa ngày ra ngoài thời gian ngừng thì không cần duyệt nữa.
- Không có thao tác từ chối.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Chủ tịch duyệt | Chứng từ nháp trong thời gian ngừng, chưa có người duyệt | `susp_ok_by` trống |
| Đã duyệt | Chủ tịch đã duyệt, ghi sổ được | `susp_ok_by` có giá trị · `susp-approve` |

## 3. Input & Output

**Input** – thông tin kế toán nhập trên chứng từ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty người dùng được giao; công ty phải đã được Chủ tịch duyệt ở TIMORI ONE | `company_id` |
| Loại chứng từ | Có | Phiếu thu, phiếu chi, báo có, báo nợ, mua hàng, bán hàng, nhập kho, xuất kho, nghiệp vụ khác, số dư đầu kỳ. Các loại khấu hao, lương, giá thành, dự phòng, kết chuyển không chọn được | `type` |
| Ngày chứng từ | Có | Ngày hợp lệ, không thuộc kỳ đã khóa sổ | `date` |
| Đối tượng chính | Không | Thuộc công ty | `partner_id` |
| Diễn giải | Không | Tối đa 1.000 ký tự | `description` |
| Dòng hạch toán | Có, 1–500 dòng (chứng từ số dư đầu kỳ tối đa 20.000 dòng) | Mỗi dòng gồm TK Nợ, TK Có, số tiền (số nguyên, không âm, tối đa 10^15 đồng; khi ghi sổ phải lớn hơn 0), đối tượng bên Nợ / bên Có, diễn giải (tối đa 500 ký tự) | `lines[]` |
| Vật tư, kho, số lượng, đơn giá | Với dòng nhập, xuất kho | Số lượng tối đa 4 chữ số thập phân, không âm; mã hàng, kho thuộc công ty (xem KHO) | `item_id` · `wh_d` · `wh_c` · `qty` · `unit_price` |
| Công trình, dự án | Không | Thuộc công ty | `project_id` |
| Tài khoản ngân hàng / quỹ cụ thể | Với số dư đầu kỳ khi một TK tiền dùng cho nhiều tài khoản | Phải thuộc công ty và đúng TK kế toán của dòng | `d_cash_id` · `c_cash_id` |
| Thuế suất dòng | Không | 10, 8, 5, 0, Không chịu thuế, Không kê khai nộp thuế | `vat_rate` |
| Tiền tệ, tỷ giá | Không | Mặc định VND, tỷ giá 1 | `currency` · `fx_rate` |
| Hóa đơn | Không | Chiều mua vào / bán ra, ký hiệu, số, ngày, MST, tên người bán/mua, tiền hàng và thuế theo từng thuế suất (tối đa 10). Hóa đơn điều chỉnh giảm phải ghi số, ký hiệu, ngày hóa đơn bị điều chỉnh | `invoice` |
| Kiêm phiếu xuất kho | Không | Với chứng từ bán hàng; mặc định có (xem KHO) | `issue_stock` |
| Hợp đồng | Không | Hợp đồng thuộc công ty (xem HDKT) | `contract_id` |

**Theo loại** – điểm khác nhau giữa các nguồn chứng từ:

| | Kế toán lập tay | Nhận từ TIMORI ONE | Phân hệ cuối kỳ tự lập | Số dư đầu kỳ |
|---|---|---|---|---|
| Mã loại | `PT` `PC` `BC` `BN` `MH` `BH` `NK` `XK` `NVK` | `PT` `PC` `BC` `BN` | `KH` `TL` `GT` `DP` `KC` | `OB` |
| Ai tạo | Kế toán viên | Phần mềm, theo chứng từ đã ghi sổ ở TIMORI ONE; mỗi công ty trên chứng từ một chứng từ | Kế toán trưởng chạy ở phân hệ | Màn hình Số dư ban đầu (xem SODU) |
| Trạng thái khi tạo | Nháp, hoặc ghi sổ ngay nếu bấm Lưu & ghi sổ | Nháp; tự ghi sổ nếu thuộc loại chắc chắn đúng (R11) | Đã ghi sổ | Nháp |
| Sửa | Khi Nháp | Khi Nháp; bị cập nhật lại nếu bên TIMORI ONE đổi (R10) | Không sửa tay (R4) | Ở màn hình Số dư ban đầu |
| Kiểm tra riêng | Nghi trùng, cảnh báo TK lệch TT99, số tiền bất thường | TK đối ứng gợi ý theo loại nghiệp vụ, hạng mục bên TIMORI ONE; đối tượng khớp theo mã, MST, tên | Theo phân hệ | Chỉ một bên Nợ hoặc Có mỗi dòng; tổng Nợ = tổng Có |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Số chứng từ | Khi lập | Dạng [loại][năm]-[5 chữ số], tăng dần, không trùng trong một công ty | `nextNo()` |
| Cảnh báo khi lưu | Khi lập | Hiện cho kế toán: nghi trùng (chặn, cho bỏ qua), TK lệch TT99, số tiền khác thường lệ | `dupCheck()` · `softWarn()` |
| Gợi ý sửa | Khi bị chặn vì TK tổng hợp, TK không có hoặc kỳ đã khóa | Nút điền nhanh TK chi tiết hoặc ngày đầu kỳ đang mở | `fixes` |
| Sổ sách, báo cáo | Khi ghi sổ | Nhật ký chung, sổ cái, công nợ, kho, BCTC, tờ khai; chỉ tính chứng từ Đã ghi sổ | `status='posted'` |
| Bản in | Khi bấm In | Phiếu thu, phiếu chi hoặc phiếu kế toán; phiếu nhập kho 01-VT, phiếu xuất kho 02-VT | – |
| Kết quả đồng bộ TIMORI ONE | Mỗi lần đồng bộ | Màn hình Đồng bộ TIMORI ONE: số tạo mới, cập nhật, không đổi, tự ghi sổ, xung đột, không còn, cảnh báo | `fin_links` |
| Danh sách sửa sai | Khi TIMORI ONE hỏi | Chứng từ bị bỏ ghi sổ, hủy sau khi ghi sổ, bút toán điều chỉnh (diễn giải có "đảo", "điều chỉnh", "ghi nhầm"…), kèm người lập, người ghi sổ, số tiền; không tính chứng từ nhận từ TIMORI ONE vì bên đó đã tính. Dùng để đánh giá độ chính xác số liệu (Đánh giá hiệu quả, Kiểm tra kế toán hằng tuần) | `/api/fin/corrections` |
| Chi phí, doanh thu theo tháng | Khi TIMORI ONE hỏi | Dashboard TIMORI ONE; chỉ chứng từ đã ghi sổ, bỏ bút toán kết chuyển, kèm ngày khóa sổ từng công ty | `/api/fin/costs` |
| Kiểm tra số liệu | Khi mở màn Kiểm tra số liệu | Lỗi, cảnh báo: hạch toán TK tổng hợp, quỹ tiền mặt âm, trùng hóa đơn đầu vào, chứng từ chưa ghi sổ, chứng từ từ TIMORI ONE chưa ghi sổ hoặc lệch… | `checks()` |
| Nhật ký thao tác | Mỗi thao tác | Ai, lúc nào, làm gì, trước và sau | `audit()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Chỉ được ghi sổ vào tài khoản chi tiết (tài khoản không có tài khoản con) đang theo dõi. Nháp vẫn lưu được với tài khoản tổng hợp. Ghi sổ vào TK tổng hợp, TK không có hoặc đã ngừng theo dõi thì bị chặn, kèm gợi ý tối đa 6 TK chi tiết để điền ngay.
- **R2** Mỗi dòng khi ghi sổ phải có đủ TK Nợ, TK Có và TK Nợ khác TK Có. Ngoại lệ: chuyển tiền giữa hai tài khoản ngân hàng cùng một TK kế toán, và dòng có mã hàng (chuyển kho).
- **R3** Khóa sổ là chốt số liệu đến một ngày.
  - Không được thêm, sửa, ghi sổ, bỏ ghi sổ, hủy hay khôi phục chứng từ có ngày đến hết ngày khóa, dù ở trạng thái nào. Khi sửa, cả ngày cũ lẫn ngày mới đều được kiểm tra.
  - Bị chặn thì phần mềm gợi ý ghi vào ngày đầu kỳ đang mở như một bút toán điều chỉnh.
  - Lùi ngày khóa hoặc bỏ khóa là mở lại kỳ: chỉ Chủ tịch làm được; phần mềm chạy riêng không nối TIMORI ONE thì Quản trị làm thay.
- **R4** Chứng từ do phân hệ cuối kỳ tự lập không lập, sửa hay khôi phục bằng tay. Bị sai thì Kế toán trưởng bỏ ghi sổ, hủy và chạy lại ở phân hệ. Chứng từ lương chỉ bỏ ghi sổ tại màn hình Bảng lương.
- **R5** Một hóa đơn mua vào (cùng MST người bán, ký hiệu, số) chỉ được hạch toán ở một chứng từ đã ghi sổ. Ghi sổ lần hai bị chặn, kèm số chứng từ đã có.
- **R6** Hai người cùng thao tác một chứng từ:
  - Cùng sửa: bản lưu sau bị chặn nếu chứng từ đã thay đổi kể từ lúc người đó mở.
  - Cùng ghi sổ: chỉ một lần được ghi; người sau được báo chỉ ghi sổ chứng từ đang nháp.
- **R7** Thời gian tạm ngừng kinh doanh là thời gian công ty tạm ngừng theo đề nghị đã duyệt ở TIMORI ONE. Chứng từ có ngày trong thời gian này:
  - Chỉ Kế toán trưởng lập; kế toán viên lập thì bị chặn.
  - Phải được Chủ tịch duyệt trước khi ghi sổ (xem 2.2).
  - Phân hệ cuối kỳ (khấu hao, lương, kết chuyển…) chỉ Kế toán trưởng chạy được.
- **R8** Chứng từ có dòng nhập, xuất kho: ghi sổ và bỏ ghi sổ đều kiểm tra mã hàng, kho, tồn kho. Bán hàng kiêm phiếu xuất kho thì phần mềm tự thêm dòng giá vốn (xem KHO).
- **R9** Công ty đang chờ Chủ tịch duyệt hoặc bị từ chối ở TIMORI ONE thì không ghi được chứng từ nào.
- **R10** Nhận chứng từ từ TIMORI ONE:
  - Phần mềm tự đồng bộ mỗi 5 phút và ngay khi TIMORI ONE báo có thay đổi, lấy chứng từ trong 45 ngày gần đây.
  - Mỗi chứng từ mang mã của chứng từ gốc nên đồng bộ lại không lập trùng.
  - Bên kia thay đổi: chứng từ nháp được cập nhật theo; chứng từ đã ghi sổ thì chỉ báo xung đột, không bị ghi đè. Kế toán trưởng kiểm tra, bỏ ghi sổ rồi đồng bộ lại.
  - Kế toán trưởng khai ánh xạ: hạng mục, đối tượng, tài khoản tiền bên TIMORI ONE ứng với TK, đối tượng nào ở đây.
- **R11** Phần mềm chỉ tự ghi sổ chứng từ từ TIMORI ONE khi mọi dòng thuộc loại chắc chắn đúng: chuyển tiền giữa các tài khoản tiền, chuyển tiền nội bộ Group, lãi tiền gửi, phí ngân hàng, khoản vay đã gắn khế ước, nộp thuế, thu khách hàng hoặc trả nhà cung cấp khi đối tượng còn đủ công nợ đã ghi sổ, trả lương khớp bảng lương, nộp bảo hiểm khớp số đã trích.
  - Chứng từ phải không có cảnh báo và có ngày trong 45 ngày gần đây. Các trường hợp khác để nháp.
  - Đủ điều kiện nhưng ghi sổ bị lỗi (kỳ khóa, âm quỹ…) thì để nháp cho kế toán xử lý.
- **R12** Khi đã kết nối TIMORI ONE, sao kê ngân hàng phải nhập ở TIMORI ONE, không nhập ở phần mềm kế toán.

**Edge case**

*Khi lập, sửa, ghi sổ*

- **E1** Chứng từ cùng loại, cùng đối tượng, cùng tổng tiền với một chứng từ khác trong vòng 7 ngày → hỏi lại "Nghi trùng"; kế toán bấm "Không trùng – vẫn lưu" để lưu. ⚠ Hiện chỉ kiểm tra khi lập mới; sửa một chứng từ nháp thành trùng thì không được hỏi.
- **E2** Ghi sổ hàng loạt (tối đa 1.000 chứng từ một lần) có chứng từ lỗi → chứng từ lỗi giữ nháp và được báo lý do, các chứng từ khác vẫn ghi sổ.
- **E3** Số tiền cao gấp 3 lần trở lên hoặc thấp hơn 1/5 mức thường lệ với đối tượng (khi đối tượng đã có ít nhất 3 chứng từ cùng loại đã ghi sổ) → cảnh báo, không chặn.
- **E4** Diễn giải nói về cổ tức mà hạch toán 3388, hoặc nâng cấp TSCĐ mà hạch toán 2413 → cảnh báo dùng TK theo TT99 (332, 2414), không chặn.
- **E5** Danh sách chứng từ trong kỳ có hơn 2.000 dòng → chỉ hiện 2.000 chứng từ mới nhất. ⚠ Hiện màn hình không báo là còn chứng từ chưa hiện.

*Khi nhận chứng từ từ TIMORI ONE*

- **E6** Bên TIMORI ONE mở lại để sửa hoặc hủy chứng từ → đánh dấu "không còn" và nhắc kế toán xem xét hủy nháp, hoặc kiểm tra nếu đã ghi sổ.
- **E7** Kế toán đã sửa tay một chứng từ nháp nhận từ TIMORI ONE, sau đó bên kia thay đổi chứng từ gốc → nháp được lập lại theo bên kia. ⚠ Hiện các chỉnh sửa của kế toán bị ghi đè mà không có cảnh báo.
- **E8** Kế toán hủy một chứng từ nháp nhận từ TIMORI ONE trong khi chứng từ gốc bên đó vẫn đang ghi sổ → lần đồng bộ sau cần bỏ qua hoặc báo rõ. ⚠ Hiện phần mềm lập lại thì bị trùng mã, cả đợt đồng bộ (mọi công ty) bị lỗi và lặp lại mỗi 5 phút cho đến khi chứng từ được khôi phục.
- **E9** Ngày chứng từ thuộc kỳ đã khóa sổ → không lập, ghi xung đột "kỳ đã khóa sổ" để kế toán xử lý.
- **E10** Chứng từ ngày cũ hơn 45 ngày nhưng mới ghi sổ bên TIMORI ONE (nhập bù, duyệt muộn) → vẫn được lấy về theo ngày ghi sổ bên đó, kèm cảnh báo kiểm tra kỳ kế toán, và không tự ghi sổ.
- **E11** Công ty bên TIMORI ONE chưa có trong phần mềm kế toán → bỏ qua và báo cần khai báo ánh xạ công ty.
- **E12** Không khớp được đối tượng → để trống và cảnh báo. Kế toán chọn "Tự tạo đối tượng chưa có" thì phần mềm tạo đối tượng mới mã QT0001, QT0002…
- **E13** Chứng từ trả lương khớp bảng lương → tách theo từng nhân viên.
- **E14** Nộp bảo hiểm không khớp số đã trích của bảng lương nào → tạm ghi cả vào 3383 và cảnh báo để kế toán tách 3384, 3386, 3382.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Lập, sửa chứng từ Nháp; ghi sổ; hủy và khôi phục chứng từ Nháp; đồng bộ TIMORI ONE; nhập hóa đơn. Chỉ ở công ty được giao, kỳ chưa khóa | `ketoan` |
| Kế toán trưởng, KTTH, Kế toán trưởng nhóm | Như Kế toán viên, cộng: bỏ ghi sổ; khóa sổ; kết chuyển cuối kỳ; lập chứng từ thời gian tạm ngừng; khai báo ánh xạ đồng bộ (hạng mục, đối tượng, tài khoản tiền); xem nhật ký thao tác | `ktt` |
| Chủ tịch | Xem; mở lại kỳ đã khóa sổ; duyệt chứng từ thời gian tạm ngừng | `viewer` + `canUnlock()` |
| CFO, Kiểm soát nội bộ, người chỉ xem | Xem chứng từ, sổ sách các công ty được giao | `viewer` |
| Hành chính nhân sự | Không xem chứng từ, sổ sách | `hcns` |
| Quản trị hệ thống | Như Kế toán trưởng ở mọi công ty; khai báo ánh xạ công ty; khi phần mềm chạy riêng thì mở lại kỳ đã khóa thay Chủ tịch | `admin` |
| TIMORI ONE (máy với máy) | Đọc danh sách sửa sai, chi phí doanh thu; báo có chứng từ mới để phần mềm đồng bộ | `X-Integration-Key` |

Vai trò ở phần mềm kế toán do TIMORI ONE cấp khi đăng nhập chung: KTTH và Kế toán trưởng nhóm thành Kế toán trưởng; Chủ tịch, CFO, Kiểm soát nội bộ thành Chỉ xem.

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** (phần mềm Kế toán) | |
| ├ Chứng từ | Xem; Ghi sổ, Bỏ ghi sổ, Hủy, Khôi phục, In |
| ├ Lập chứng từ mới | Lập, Sửa, Ghi sổ; Chủ tịch Duyệt – tạm ngừng |
| └ Đồng bộ TIMORI ONE | Đồng bộ; Xem chứng từ đã lấy về, Đối chiếu số dư tiền; Khai ánh xạ tài khoản, đối tượng |
| **Cuối kỳ** (phần mềm Kế toán) | |
| └ Kết chuyển & khóa sổ | Khóa sổ, Mở khóa |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Vai trò ghi theo phần mềm Kế toán (do TIMORI ONE cấp khi đăng nhập chung), trừ các bước làm ở TIMORI ONE. Mọi tài khoản test được giao công ty VHS; thử ở công ty VHS.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán viên lập, sửa, ghi sổ, hủy | Kế toán viên | Kỳ chưa khóa sổ | test.ketoan |
| Kế toán trưởng bỏ ghi sổ, khóa sổ | Kế toán trưởng | – | test.kttruong hoặc test.ktth |
| Chủ tịch mở lại kỳ đã khóa | Chỉ xem | Chức danh Chủ tịch ở TIMORI ONE | test.chutich |
| Kế toán trưởng lập, Chủ tịch duyệt chứng từ thời gian tạm ngừng | Kế toán trưởng; Chỉ xem với chức danh Chủ tịch | VHS đang có thời gian tạm ngừng kinh doanh khai ở TIMORI ONE (xem tài liệu Tạm ngừng kinh doanh) | test.kttruong; test.chutich |
| Người lập chứng từ thu chi ở TIMORI ONE | Ngân quỹ – Thanh toán (TIMORI ONE) | Theo tài liệu Chứng từ thu chi | test.nganquy |
| Người chỉ xem | Chỉ xem | – | test.cfo, test.ksnb |
| Hành chính nhân sự (không xem được chứng từ) | HCNS | – | test.hcns |

**Kịch bản thử nhanh:**

1. Đăng nhập phần mềm Kế toán bằng test.ketoan, chọn VHS, vào Nghiệp vụ › Chứng từ: thấy các chứng từ nháp đã lấy về từ TIMORI ONE (ngày 24/04–26/05/2026).
2. test.ketoan vào Nghiệp vụ › Lập chứng từ mới, lập một chứng từ ngày 15/03/2026 có hai dòng Nợ – Có cùng số tiền vào tài khoản chi tiết, rồi Ghi sổ. Mong đợi: trạng thái Đã ghi sổ; test.ketoan không sửa được và không có nút bỏ ghi sổ.
3. Đăng nhập test.kttruong, mở chứng từ đó, bấm bỏ ghi sổ. Mong đợi: chứng từ về Nháp; test.ketoan sửa và ghi sổ lại được.
4. test.kttruong vào Cuối kỳ › Kết chuyển & khóa sổ, khóa sổ đến 31/03/2026, rồi thử bỏ ghi sổ chứng từ trên. Mong đợi: bị chặn vì kỳ đã khóa.
5. Đăng nhập test.chutich, vào Kết chuyển & khóa sổ, bấm "Mở khóa". Mong đợi: VHS về "Chưa khóa sổ"; test.kttruong bỏ ghi sổ được.
