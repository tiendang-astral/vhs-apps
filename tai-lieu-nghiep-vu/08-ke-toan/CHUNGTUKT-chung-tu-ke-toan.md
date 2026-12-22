# Chứng từ kế toán `CHUNGTUKT`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** mã nguồn `Timori-ke-toan-app/server.mjs` (lập, ghi sổ, bỏ ghi sổ, hủy, khóa sổ), `fundsync.mjs` (nhận chứng từ từ TIMORI ONE), `suspend.mjs`, `test-sua-sai.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Chứng từ kế toán là nơi mọi nghiệp vụ kinh tế được ghi vào sổ của từng công ty trong phần mềm TIMORI ONE · Kế toán. Chứng từ đến từ ba nguồn: kế toán viên lập tay, phần mềm tự lấy về từ chứng từ thu chi đã ghi sổ ở TIMORI ONE, và các phân hệ cuối kỳ tự lập (khấu hao, lương, giá thành, dự phòng, kết chuyển). Chứng từ chỉ vào sổ sách và báo cáo khi đã ghi sổ. Khi phát hiện sai, Kế toán trưởng bỏ ghi sổ để sửa. Hết kỳ, Kế toán trưởng khóa sổ; từ đó không ai sửa được số liệu kỳ đó trừ khi Chủ tịch mở lại.

**Yêu cầu kỹ thuật:** Một chứng từ có từ 1 đến 500 dòng hạch toán (chứng từ số dư đầu kỳ tối đa 20.000 dòng). Ghi sổ hàng loạt tối đa 1.000 chứng từ một lần. Phần mềm tự đồng bộ với TIMORI ONE mỗi 5 phút, lấy chứng từ trong 45 ngày gần đây, và ngay khi TIMORI ONE báo có thay đổi. Danh sách chứng từ hiện tối đa 2.000 dòng. Chưa có số liệu về khối lượng chứng từ.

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
    G --> D
    F --> H(["Kết thúc"])
```

Kế toán viên lập chứng từ trên màn hình Lập chứng từ mới, hoặc nhận chứng từ nháp do phần mềm lấy về từ TIMORI ONE (phiếu thu, phiếu chi, báo có, báo nợ đã ghi sổ bên đó). Kế toán viên kiểm tra, bổ sung hóa đơn, đối tượng, tài khoản rồi ghi sổ. Một số loại chứng từ từ TIMORI ONE được phần mềm tự ghi sổ khi chắc chắn đúng (R14). Nếu phát hiện sai sau khi đã ghi sổ, Kế toán trưởng bỏ ghi sổ để kế toán viên sửa hoặc hủy rồi ghi sổ lại. Hết kỳ, Kế toán trưởng khóa sổ đến một ngày; muốn sửa chứng từ của kỳ đã khóa thì Chủ tịch phải mở lại kỳ.

**Tuyến duyệt**

Chứng từ kế toán không qua cấp duyệt, trừ hai trường hợp sau:

| Trường hợp | Bước duyệt | Mã |
|---|---|---|
| Chứng từ thông thường | Không duyệt; kế toán viên ghi sổ | – |
| Chứng từ có ngày thuộc thời gian công ty tạm ngừng kinh doanh | Kế toán trưởng lập → Chủ tịch duyệt từng chứng từ → ghi sổ | `susp_ok_by` |
| Sửa số liệu của kỳ đã khóa sổ | Chủ tịch mở lại kỳ → Kế toán trưởng bỏ ghi sổ → sửa → ghi sổ → khóa lại | `locked_until` |

- Chứng từ thời gian tạm ngừng lấy từ TIMORI ONE được coi là Chủ tịch đã duyệt bên đó.

## 2. Sơ đồ trạng thái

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

Chứng từ do các phân hệ khấu hao, lương, giá thành, dự phòng và kết chuyển tự lập được ghi sổ ngay khi lập; muốn sửa thì bỏ ghi sổ, hủy và chạy lại ở phân hệ đó, không khôi phục được. Khóa sổ không phải trạng thái của chứng từ mà là ngày khóa của công ty: mọi chứng từ có ngày đến hết ngày khóa đều không thay đổi được, dù ở trạng thái nào.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | Đã lưu nhưng chưa vào sổ sách, báo cáo; còn sửa được | `draft` |
| Đã ghi sổ | Đã vào sổ sách, báo cáo tài chính, tờ khai; không sửa được trừ khi Kế toán trưởng bỏ ghi sổ | `posted` |
| Đã hủy | Không còn hiệu lực, không vào sổ; khôi phục được về Nháp (trừ chứng từ phần mềm tự lập) | `cancelled` |

## 3. Input & Output

**Input** – thông tin kế toán nhập trên chứng từ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty người dùng được giao; công ty phải đã được Chủ tịch duyệt ở TIMORI ONE | `company_id` |
| Loại chứng từ | Có | Phiếu thu, phiếu chi, báo có, báo nợ, mua hàng, bán hàng, nhập kho, xuất kho, nghiệp vụ khác, số dư đầu kỳ. Các loại khấu hao, lương, giá thành, dự phòng, kết chuyển không chọn được | `type` |
| Ngày chứng từ | Có | Ngày hợp lệ, không thuộc kỳ đã khóa sổ | `date` |
| Đối tượng chính | Không | Thuộc công ty | `partner_id` |
| Diễn giải | Không | Tối đa 1.000 ký tự | `description` |
| Dòng hạch toán | Có, 1–500 dòng | Mỗi dòng gồm TK Nợ, TK Có, số tiền (số nguyên, không âm, tối đa 10^15 đồng; khi ghi sổ phải lớn hơn 0), đối tượng bên Nợ / bên Có, diễn giải (tối đa 500 ký tự) | `lines[]` |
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
| Trạng thái khi tạo | Nháp, hoặc ghi sổ ngay nếu bấm Lưu & ghi sổ | Nháp; tự ghi sổ nếu thuộc loại chắc chắn đúng (R14) | Đã ghi sổ | Nháp |
| Sửa | Khi Nháp | Khi Nháp; bị cập nhật lại nếu bên TIMORI ONE đổi (E10) | Không sửa tay (R8) | Ở màn hình Số dư ban đầu |
| Kiểm tra riêng | Nghi trùng, cảnh báo TK lệch TT99, số tiền bất thường | TK đối ứng gợi ý theo loại nghiệp vụ, hạng mục bên TIMORI ONE; đối tượng khớp theo mã, MST, tên | Theo phân hệ | Chỉ một bên Nợ hoặc Có mỗi dòng; tổng Nợ = tổng Có |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Số chứng từ | Khi lập | Dạng [loại][năm]-[5 chữ số], tăng dần theo công ty | `nextNo()` |
| Cảnh báo khi lưu | Khi lập | Hiện cho kế toán: nghi trùng (chặn, cho bỏ qua), TK lệch TT99, số tiền khác thường lệ | `dupCheck()` · `softWarn()` |
| Gợi ý sửa | Khi bị chặn vì TK tổng hợp, TK không có hoặc kỳ đã khóa | Nút điền nhanh TK chi tiết hoặc ngày đầu kỳ đang mở | `fixes` |
| Sổ sách, báo cáo | Khi ghi sổ | Nhật ký chung, sổ cái, công nợ, kho, BCTC, tờ khai; chỉ tính chứng từ Đã ghi sổ | `status='posted'` |
| Bản in | Khi bấm In | Phiếu thu, phiếu chi hoặc phiếu kế toán; phiếu nhập kho 01-VT, phiếu xuất kho 02-VT | – |
| Kết quả đồng bộ TIMORI ONE | Mỗi lần đồng bộ | Màn hình Đồng bộ TIMORI ONE: số tạo mới, cập nhật, không đổi, tự ghi sổ, xung đột, không còn, cảnh báo | `fin_links` |
| Danh sách sửa sai | Khi TIMORI ONE hỏi | Chứng từ bị bỏ ghi sổ, hủy sau khi ghi sổ, bút toán điều chỉnh (diễn giải có "đảo", "điều chỉnh", "ghi nhầm"…), kèm người lập, người ghi sổ, số tiền; dùng để đánh giá độ chính xác số liệu | `/api/fin/corrections` |
| Chi phí, doanh thu theo tháng | Khi TIMORI ONE hỏi | Dashboard TIMORI ONE; chỉ chứng từ đã ghi sổ, bỏ bút toán kết chuyển, kèm ngày khóa sổ từng công ty | `/api/fin/costs` |
| Kiểm tra số liệu | Khi mở màn Kiểm tra số liệu | Lỗi, cảnh báo: hạch toán TK tổng hợp, quỹ tiền mặt âm, trùng hóa đơn đầu vào, chứng từ chưa ghi sổ, chứng từ từ TIMORI ONE chưa ghi sổ hoặc lệch… | `checks()` |
| Nhật ký thao tác | Mỗi thao tác | Ai, lúc nào, làm gì, trước và sau | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ chứng từ Đã ghi sổ mới được tính vào sổ sách, báo cáo tài chính và số liệu gửi TIMORI ONE.
- **R2** Chỉ được ghi sổ vào tài khoản chi tiết (tài khoản không có tài khoản con) đang theo dõi. Nháp vẫn lưu được với tài khoản tổng hợp.
- **R3** Mỗi dòng khi ghi sổ phải có đủ TK Nợ và TK Có, số tiền lớn hơn 0, và TK Nợ khác TK Có. Ngoại lệ: chuyển tiền giữa hai tài khoản ngân hàng cùng một TK kế toán, và dòng có mã hàng (chuyển kho).
- **R4** Chỉ sửa được chứng từ ở trạng thái Nháp. Chứng từ đã ghi sổ phải được bỏ ghi sổ trước.
- **R5** Chỉ Kế toán trưởng bỏ ghi sổ được.
- **R6** Không được thêm, sửa, ghi sổ, bỏ ghi sổ, hủy hay khôi phục chứng từ có ngày thuộc kỳ đã khóa sổ. Khi sửa, cả ngày cũ lẫn ngày mới đều được kiểm tra.
- **R7** Chỉ Kế toán trưởng khóa sổ. Lùi ngày khóa hoặc bỏ khóa (mở lại kỳ) chỉ Chủ tịch làm được; khi phần mềm chạy riêng không nối TIMORI ONE thì Quản trị làm thay.
- **R8** Chứng từ do phân hệ cuối kỳ tự lập không lập, sửa hay khôi phục bằng tay. Chứng từ lương chỉ bỏ ghi sổ tại màn hình Bảng lương.
- **R9** Một hóa đơn mua vào (cùng MST người bán, ký hiệu, số) chỉ được hạch toán ở một chứng từ đã ghi sổ.
- **R10** Số chứng từ do phần mềm cấp, không trùng trong một công ty.
- **R11** Khi hai người cùng sửa một chứng từ, bản lưu sau bị chặn nếu chứng từ đã thay đổi kể từ lúc người đó mở.
- **R12** Mỗi chứng từ nhận từ TIMORI ONE mang mã tham chiếu của chứng từ gốc. Đồng bộ lại không lập trùng; nếu bên kia thay đổi, chứng từ nháp được cập nhật theo, còn chứng từ đã ghi sổ thì chỉ báo xung đột, không bị ghi đè.
- **R13** Chứng từ có ngày thuộc thời gian tạm ngừng kinh doanh chỉ Kế toán trưởng lập được và phải được Chủ tịch duyệt trước khi ghi sổ. Sửa chứng từ sau khi duyệt thì mất duyệt.
- **R14** Phần mềm chỉ tự ghi sổ chứng từ từ TIMORI ONE khi mọi dòng thuộc loại chắc chắn đúng: chuyển tiền giữa các tài khoản tiền, chuyển tiền nội bộ Group, lãi tiền gửi, phí ngân hàng, khoản vay đã gắn khế ước, nộp thuế, thu khách hàng hoặc trả nhà cung cấp khi đối tượng còn đủ công nợ đã ghi sổ, trả lương khớp bảng lương, nộp bảo hiểm khớp số đã trích. Chứng từ phải không có cảnh báo và có ngày trong 45 ngày gần đây. Các trường hợp khác để nháp.
- **R15** Mọi thao tác trên chứng từ, khóa sổ và đồng bộ đều được ghi nhật ký.
- **R16** Bỏ ghi sổ, hủy sau khi đã ghi sổ và bút toán điều chỉnh được báo sang TIMORI ONE để đánh giá độ chính xác. Chứng từ nhận từ TIMORI ONE không tính ở đây vì bên đó đã tính.
- **R17** Công ty đang chờ Chủ tịch duyệt hoặc bị từ chối ở TIMORI ONE thì không ghi được chứng từ nào.
- **R18** Khi đã kết nối TIMORI ONE, sao kê ngân hàng phải nhập ở TIMORI ONE, không nhập ở phần mềm kế toán.

**Edge case**

*Khi lập, sửa, ghi sổ*

- **E1** Chứng từ cùng loại, cùng đối tượng, cùng tổng tiền với một chứng từ khác trong vòng 7 ngày → phần mềm hỏi lại "Nghi trùng"; kế toán bấm "Không trùng – vẫn lưu" để lưu. ⚠ Hiện chỉ kiểm tra khi lập mới; sửa một chứng từ nháp thành trùng thì không được hỏi.
- **E2** Ghi sổ với TK tổng hợp hoặc TK không có, đã ngừng theo dõi → phần mềm chặn và gợi ý tối đa 6 TK chi tiết để điền ngay (R2).
- **E3** Ngày chứng từ thuộc kỳ đã khóa → phần mềm chặn và gợi ý ghi vào ngày đầu kỳ đang mở như một bút toán điều chỉnh (R6).
- **E4** Hóa đơn mua vào đã hạch toán ở chứng từ khác → phần mềm chặn khi ghi sổ và nêu số chứng từ đã có (R9).
- **E5** Hai người cùng ghi sổ một chứng từ → các lệnh ghi được xử lý lần lượt; người sau được báo chỉ ghi sổ chứng từ đang nháp (R11).
- **E6** Ghi sổ hàng loạt có chứng từ lỗi → từng chứng từ ghi riêng; chứng từ lỗi giữ nháp và được báo lý do, các chứng từ khác vẫn ghi sổ.
- **E7** Số tiền cao gấp 3 lần trở lên hoặc thấp hơn 1/5 mức thường lệ với đối tượng (khi đối tượng đã có ít nhất 3 chứng từ cùng loại đã ghi sổ) → phần mềm cảnh báo, không chặn.
- **E8** Diễn giải nói về cổ tức mà hạch toán 3388, hoặc nâng cấp TSCĐ mà hạch toán 2413 → phần mềm cảnh báo dùng TK theo TT99 (332, 2414), không chặn.
- **E9** Chứng từ do phân hệ tự lập bị sai → Kế toán trưởng bỏ ghi sổ, hủy và chạy lại ở phân hệ; không sửa tay, không khôi phục được (R8).
- **E10** Công ty bị tạm ngừng kinh doanh, kế toán viên lập chứng từ trong thời gian ngừng → phần mềm chặn; Kế toán trưởng lập, Chủ tịch duyệt rồi mới ghi sổ (R13).
- **E11** Danh sách chứng từ trong kỳ có hơn 2.000 dòng → phần mềm chỉ trả về 2.000 chứng từ mới nhất. ⚠ Hiện màn hình không báo là còn chứng từ chưa hiện.

*Khi nhận chứng từ từ TIMORI ONE*

- **E12** Bên TIMORI ONE sửa chứng từ đã sang và kế toán đã ghi sổ → phần mềm báo xung đột; Kế toán trưởng kiểm tra, bỏ ghi sổ rồi đồng bộ lại (R12).
- **E13** Bên TIMORI ONE mở lại để sửa hoặc hủy chứng từ → phần mềm đánh dấu "không còn" và nhắc kế toán xem xét hủy nháp, hoặc kiểm tra nếu đã ghi sổ.
- **E14** Kế toán đã sửa tay một chứng từ nháp nhận từ TIMORI ONE, sau đó bên kia thay đổi chứng từ gốc → nháp được lập lại theo bên kia. ⚠ Hiện các chỉnh sửa của kế toán bị ghi đè mà không có cảnh báo.
- **E15** Kế toán hủy một chứng từ nháp nhận từ TIMORI ONE trong khi chứng từ gốc bên đó vẫn đang ghi sổ → lần đồng bộ sau cần bỏ qua hoặc báo rõ. ⚠ Hiện chứng từ đã hủy vẫn giữ mã tham chiếu, nên khi phần mềm lập lại thì bị trùng mã, cả đợt đồng bộ (mọi công ty) bị lỗi và lặp lại mỗi 5 phút cho đến khi chứng từ được khôi phục.
- **E16** Ngày chứng từ thuộc kỳ đã khóa sổ → phần mềm không lập, ghi xung đột "kỳ đã khóa sổ" để kế toán xử lý.
- **E17** Chứng từ ngày cũ hơn 45 ngày nhưng mới ghi sổ bên TIMORI ONE (nhập bù, duyệt muộn) → vẫn được lấy về theo ngày ghi sổ bên đó, kèm cảnh báo kiểm tra kỳ kế toán, và không tự ghi sổ.
- **E18** Công ty bên TIMORI ONE chưa có trong phần mềm kế toán → bỏ qua và báo cần khai báo ánh xạ công ty.
- **E19** Không khớp được đối tượng → để trống và cảnh báo; nếu kế toán chọn "Tự tạo đối tượng chưa có", phần mềm tạo đối tượng mới mã QT0001, QT0002…
- **E20** Chứng từ đủ điều kiện tự ghi sổ nhưng ghi sổ bị lỗi (kỳ khóa, âm quỹ…) → để nháp, kế toán xử lý (R14).
- **E21** Nộp bảo hiểm không khớp số đã trích của bảng lương nào → tạm ghi cả vào 3383 và cảnh báo để kế toán tách 3384, 3386, 3382.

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

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Ghi sổ | Đưa chứng từ vào sổ sách; từ đó chứng từ không sửa được | `posted` |
| Bỏ ghi sổ | Đưa chứng từ đã ghi sổ về Nháp để sửa | `unpost` |
| Khóa sổ | Chốt số liệu đến một ngày; chứng từ đến ngày đó không thay đổi được | `locked_until` |
| TK chi tiết, TK tổng hợp | TK chi tiết là tài khoản không có tài khoản con; TK tổng hợp là tài khoản đã mở tài khoản con | `leafSet()` |
| Mã tham chiếu | Mã nối chứng từ kế toán với chứng từ gốc ở TIMORI ONE hoặc hóa đơn | `ext_ref` (`QTTC:…`, `HDDT:…`) |
| Ánh xạ | Khai báo của Kế toán trưởng để phần mềm biết hạng mục, đối tượng, tài khoản tiền bên TIMORI ONE ứng với TK, đối tượng nào ở đây | `fin_map` |
| Xung đột | Chứng từ bên TIMORI ONE đã đổi trong khi bên kế toán đã ghi sổ | `conflict` |
| Tạm ngừng kinh doanh | Thời gian công ty tạm ngừng theo đề nghị đã duyệt ở TIMORI ONE | `company_susp` |
| KTTH | Kế toán tổng hợp, kế toán phụ trách công ty | – |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ thu chi (TIMORI ONE) | Nguồn của phiếu thu, phiếu chi, báo có, báo nợ; khi bên đó ghi sổ, mở lại hoặc hủy, phần mềm kế toán lấy về hoặc đánh dấu |
| Bảng lương | Chứng từ trả lương từ TIMORI ONE được tách theo từng nhân viên khi khớp bảng lương; chứng từ lương chỉ bỏ ghi sổ tại Bảng lương |
| Số dư ban đầu | Lập chứng từ số dư đầu kỳ của công ty |
| Hệ thống tài khoản | Quyết định tài khoản nào là TK chi tiết được ghi sổ |
| Hàng tồn kho | Kiểm tra mã hàng, kho, tồn kho khi ghi sổ và bỏ ghi sổ; tự thêm dòng giá vốn khi bán hàng kiêm phiếu xuất |
| Tài sản cố định, Giá thành, Dự phòng, Bảng lương | Tự lập chứng từ đã ghi sổ (khấu hao, giá thành, dự phòng, lương) |
| Theo dõi hợp đồng | Chứng từ được gắn vào hợp đồng để theo dõi thanh toán |
| Hóa đơn điện tử | Nhập hóa đơn XML, quét cổng thuế thành chứng từ nháp |
| Chốt báo cáo tài chính | Cần khóa sổ đến hết kỳ trước khi chốt |
| Tạm ngừng kinh doanh | Cung cấp thời gian ngừng để chặn và yêu cầu Chủ tịch duyệt chứng từ |
| Duyệt khai báo (TIMORI ONE) | Công ty chưa được duyệt thì không ghi được chứng từ |
| Đánh giá hiệu quả, Kiểm tra kế toán hằng tuần | Nhận danh sách sửa sai và kết quả kiểm tra số liệu để tính lỗi theo người |
| Khoản vay | Chứng từ vay từ TIMORI ONE được gắn khế ước |
