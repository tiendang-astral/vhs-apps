# Tài sản cố định, công cụ dụng cụ, chi phí chờ phân bổ `TSCD`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** TT 45/2013/TT-BTC (sửa đổi bởi TT 147/2016, TT 28/2017, TT 30/2025), TT 99/2025/TT-BTC; mã nguồn `Timori-ke-toan-app/assets.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Kế toán theo dõi tài sản cố định (hữu hình, vô hình, thuê tài chính), bất động sản đầu tư, công cụ dụng cụ và chi phí chờ phân bổ trên một sổ tài sản, mỗi tài sản một thẻ. Hằng tháng, Kế toán trưởng bấm trích khấu hao và phân bổ; phần mềm tự tính theo phương pháp đường thẳng, lẻ theo số ngày trong tháng, và lập ngay chứng từ khấu hao đã ghi sổ. Khi tài sản thanh lý, nhượng bán, Kế toán trưởng ghi giảm thẻ; phần mềm trích nốt khấu hao đến ngày trước ngày ghi giảm và lập chứng từ ghi giảm. Kết quả là sổ tài sản luôn khớp với sổ cái và chi phí khấu hao vào đúng kỳ.

**Yêu cầu kỹ thuật:** Thời gian sử dụng mỗi tài sản từ 1 đến 600 tháng. Mỗi công ty mỗi tháng có một chứng từ khấu hao. Chưa có số liệu về khối lượng tài sản.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán hạch toán chứng từ mua tài sản"] --> B["Kế toán viên ghi tăng, mở thẻ tài sản"]
    subgraph KTB["Kho thiết bị (TIMORI ONE)"]
        K1["HCNS nhập kho thiết bị"] --> K2["Kế toán phân loại thiết bị"]
    end
    K2 --> B
    B --> C["Kế toán trưởng xem bảng khấu hao tháng, bấm trích và ghi sổ"]
    C -- "Tháng sau" --> C
    subgraph TL["Kho thiết bị (TIMORI ONE)"]
        D{"Duyệt thanh lý thiết bị"}
    end
    C --> D
    D -- "Đồng ý" --> E["Kế toán trưởng ghi giảm thẻ"]
    E --> F["Kế toán lập chứng từ thu tiền thanh lý, nếu có"]
    F --> G(["Kết thúc"])
```

Kế toán hạch toán chứng từ mua tài sản như mọi chứng từ khác (ghi Nợ tài khoản nguyên giá). Sau đó kế toán viên mở thẻ tài sản ở màn hình sổ tài sản. Với thiết bị do Hành chính nhân sự nhập ở Kho thiết bị của TIMORI ONE, kế toán phân loại thiết bị ngay trên màn hình sổ tài sản và phần mềm tự mở thẻ.

Cuối mỗi tháng, Kế toán trưởng mở màn hình tính khấu hao, kiểm tra bảng xem trước rồi bấm trích; việc này lặp lại hằng tháng cho đến khi tài sản hết thời gian khấu hao hoặc bị ghi giảm. Khi thiết bị được duyệt thanh lý ở Kho thiết bị (hoặc tài sản thanh lý, nhượng bán vì lý do khác), Kế toán trưởng ghi giảm thẻ. Tiền thu từ thanh lý được lập riêng bằng chứng từ thu, ghi Có thu nhập khác và thuế giá trị gia tăng đầu ra.

**Tuyến duyệt**

Nghiệp vụ này không có tuyến duyệt riêng. Bước duyệt thanh lý thiết bị diễn ra ở Kho thiết bị; tài sản không có trong Kho thiết bị thì Kế toán trưởng ghi giảm trực tiếp.

## 2. Sơ đồ trạng thái

Thẻ tài sản chỉ có hai trạng thái:

```mermaid
stateDiagram-v2
    state "Đang dùng" as active
    state "Đã ghi giảm" as disposed
    [*] --> active: Ghi tăng
    active --> active: Sửa thẻ, trích khấu hao hằng tháng
    active --> disposed: Ghi giảm
    disposed --> [*]
```

Thẻ đã ghi giảm không sửa được và không quay lại Đang dùng. Chứng từ khấu hao hằng tháng đi theo vòng trạng thái chung của chứng từ: phần mềm lập ở trạng thái Đã ghi sổ; muốn tính lại thì Kế toán trưởng bỏ ghi sổ (về Nháp) rồi hủy, sau đó chạy lại. Chứng từ khấu hao không sửa tay được và không khôi phục được sau khi hủy.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Đang dùng | Tài sản đang theo dõi; được trích khấu hao hoặc phân bổ hằng tháng cho đến khi đủ số | `active` |
| Đã ghi giảm | Tài sản đã thanh lý, nhượng bán hoặc ghi giảm vì lý do khác; thôi trích từ ngày ghi giảm | `disposed` |

## 3. Input & Output

**Input** – thông tin kế toán nhập vào thẻ tài sản:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty người dùng được giao | `company_id` |
| Mã tài sản | Có | Tối đa 30 ký tự; không trùng trong cùng công ty | `code` |
| Tên tài sản | Có | Tối đa 300 ký tự | `name` |
| Loại | Có | Một trong năm loại ở bảng Theo loại | `kind` |
| Nhóm theo khung thời gian | Không | Nhóm theo Phụ lục I TT 45/2013; chọn nhóm thì phần mềm gợi ý số tháng theo mức thấp nhất của khung | `group_code` |
| Nguyên giá / giá trị phân bổ | Có | Số nguyên lớn hơn 0 | `cost` |
| Ngày bắt đầu tính khấu hao | Có | Ngày hợp lệ; không nằm trong kỳ đã khóa sổ (khi ghi tăng) | `start_date` |
| Thời gian sử dụng | Có | 1 đến 600 tháng | `life_months` |
| Thời gian còn lại khi bắt đầu theo dõi | Không | Từ 1 tháng đến thời gian sử dụng; bỏ trống thì bằng thời gian sử dụng | `remaining_months` |
| Hao mòn lũy kế khi bắt đầu theo dõi | Không | Từ 0 và nhỏ hơn nguyên giá; dùng cho tài sản chuyển từ phần mềm cũ | `opening_accum` |
| Tài khoản nguyên giá, hao mòn / phân bổ, chi phí | Không | Bỏ trống thì phần mềm lấy tài khoản mặc định theo loại (bảng Theo loại); tài khoản phải có trong hệ thống và không có tài khoản con | `asset_acc` · `dep_acc` · `expense_acc` |
| Công trình / dự án | Không | Phải thuộc công ty; chi phí khấu hao ghi theo công trình này | `project_id` |
| Bộ phận sử dụng | Không | Tối đa 200 ký tự | `department` |
| Ghi chú | Không | Tối đa 1.000 ký tự | `note` |
| Tính chất của khoản chờ phân bổ | Không | Công cụ dụng cụ (hiện vật) hoặc Chi phí trả trước (không phải hiện vật). Ghi khi mở thẻ từ màn hình Số dư ban đầu hoặc từ Kho thiết bị | `cc_type` |

Khi ghi giảm, Kế toán trưởng nhập thêm:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày ghi giảm | Có | Sau ngày bắt đầu tính khấu hao; không nằm trong kỳ đã khóa sổ. Thôi trích khấu hao từ ngày này | `date` |
| Lý do | Không | Tối đa 300 ký tự; bỏ trống thì ghi "Thanh lý, nhượng bán" | `reason` |

**Theo loại** – tài khoản mặc định và cách ghi giảm của từng loại:

| | TSCĐ hữu hình | TSCĐ vô hình | TSCĐ thuê tài chính | Bất động sản đầu tư | CCDC / chi phí chờ phân bổ |
|---|---|---|---|---|---|
| Mã loại | `HH` | `VH` | `TTC` | `BDS` | `CC` |
| Tài khoản nguyên giá | 211 | 213 | 212 | 217 | 242 |
| Tài khoản hao mòn / phân bổ | 2141 | 2143 | 2142 | 2147 | 242 (ghi giảm thẳng giá trị) |
| Tài khoản chi phí mặc định | 6424 | 6424 | 6424 | 632 | 6423 |
| Cảnh báo khi kiểm tra số liệu | Nguyên giá dưới 30 triệu đồng; thời gian ngoài khung của nhóm | Như TSCĐ hữu hình | Thời gian ngoài khung của nhóm | Thời gian ngoài khung của nhóm | Phân bổ quá 36 tháng |
| Bút toán khi ghi giảm | Trích nốt khấu hao; Nợ hao mòn lũy kế / Có nguyên giá; Nợ chi phí khác (811) / Có nguyên giá phần giá trị còn lại | Như TSCĐ hữu hình | Như TSCĐ hữu hình | Như TSCĐ hữu hình | Phân bổ nốt; Nợ chi phí / Có 242 phần giá trị còn lại |
| Đồng bộ sang Kho thiết bị | Có | Không | Có | Không | Có |

Nếu tài khoản mặc định đã có tài khoản chi tiết, phần mềm lấy tài khoản chi tiết theo quy chế tập đoàn (ví dụ 242 lấy 2421, 632 lấy 63271 hoặc 6327).

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Thẻ tài sản | Khi ghi tăng hoặc khi kế toán phân loại thiết bị ở Kho thiết bị | Sổ tài sản của công ty, kèm nguyên giá, khấu hao mỗi tháng, hao mòn lũy kế và giá trị còn lại đến ngày xem | `assets` |
| Bảng tính và phân bổ khấu hao tháng | Khi mở màn hình tính khấu hao | Bản xem trước khi chưa trích; bản đã trích lấy từ chứng từ khấu hao | `preview()` |
| Chứng từ khấu hao | Khi Kế toán trưởng bấm trích; ngày chứng từ là ngày cuối tháng | Sổ cái, trạng thái Đã ghi sổ; mỗi dòng ghi Nợ chi phí / Có hao mòn, gắn với từng tài sản và công trình | `vouchers` loại `KH` |
| Chứng từ ghi giảm | Khi Kế toán trưởng ghi giảm | Sổ cái, trạng thái Đã ghi sổ, ngày là ngày ghi giảm | `vouchers` loại `NVK` · `dispose_voucher_id` |
| Kết quả kiểm tra số liệu | Khi chạy Kiểm tra số liệu | Màn hình Kiểm tra số liệu và gửi sang TIMORI ONE | `checks()` |
| Cảnh báo trích thừa | Khi mở màn hình tính khấu hao mà có tài sản đã trích nhiều hơn số phải trích | Hiện ngay trên màn hình, kèm các chứng từ khấu hao liên quan | `over()` |
| Danh sách tài sản cho Kho thiết bị | Khi TIMORI ONE hỏi; sau mỗi lần ghi tăng phần mềm tự báo đồng bộ | Kho thiết bị của TIMORI ONE | `/api/fin/assets` · `equipSync` |
| Báo đã ghi giảm | Sau khi ghi giảm | Kho thiết bị chuyển thiết bị sang "Đã thanh lý" | `equipDisposed` |
| Nhật ký | Mỗi lần ghi tăng, sửa, trích khấu hao, ghi giảm | Nhật ký thao tác (ai, lúc nào, trước và sau) | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Ghi tăng ở phân hệ này chỉ mở thẻ tài sản; nguyên giá phải được hạch toán bằng chứng từ mua riêng.
- **R2** Khấu hao và phân bổ theo phương pháp đường thẳng, chia đều phần nguyên giá trừ hao mòn lũy kế đầu kỳ cho số tháng còn lại.
- **R3** Tháng bắt đầu và tháng ghi giảm được tính lẻ theo số ngày sử dụng trong tháng, tính cả ngày đầu và ngày cuối.
- **R4** Số trích mỗi tháng bằng hao mòn lũy kế phải có đến cuối tháng trừ đi số đã trích; vì vậy tháng bị bỏ sót được trích bù ở lần chạy sau và tổng số trích không vượt quá giá trị phải khấu hao.
- **R5** Tài sản có trước ngày số dư ban đầu chỉ được tính khấu hao từ ngày số dư ban đầu; phần trước đó đã nằm trong hao mòn lũy kế đầu kỳ.
- **R6** Mỗi công ty mỗi tháng chỉ có một chứng từ khấu hao chưa hủy.
- **R7** Chỉ Kế toán trưởng được trích khấu hao và ghi giảm tài sản.
- **R8** Chứng từ khấu hao do phần mềm lập; không lập tay, không sửa tay. Muốn tính lại phải bỏ ghi sổ, hủy rồi chạy lại.
- **R9** Không ghi tăng, trích khấu hao hay ghi giảm vào kỳ đã khóa sổ.
- **R10** Khi ghi giảm, phần mềm trích nốt khấu hao đến ngày trước ngày ghi giảm rồi mới ghi giảm nguyên giá.
- **R11** Sau khi tài sản đã được trích khấu hao, chỉ Kế toán trưởng được sửa nguyên giá, ngày bắt đầu, hao mòn lũy kế đầu kỳ và thời gian còn lại.
- **R12** Tổng nguyên giá và hao mòn lũy kế trên sổ tài sản phải khớp số dư các tài khoản 211, 212, 213, 217 và hao mòn tương ứng trên sổ cái.

**Edge case**

*Khi ghi tăng và sửa thẻ*

- **E1** Mã tài sản đã có trong công ty → phần mềm chặn.
- **E2** Hai người cùng sửa một thẻ → người lưu sau bị chặn và được yêu cầu tải lại.
- **E3** TSCĐ hữu hình hoặc vô hình có nguyên giá dưới 30 triệu đồng → vẫn lưu được; Kiểm tra số liệu cảnh báo nên theo dõi là công cụ dụng cụ.
- **E4** Mở thẻ nhưng quên hạch toán chứng từ mua (hoặc ngược lại) → Kiểm tra số liệu cảnh báo sổ tài sản lệch sổ cái (R1, R12).
- **E5** Thẻ mở nhầm cần bỏ → phải xóa được thẻ chưa trích khấu hao. ⚠ Hiện không có chức năng xóa thẻ; cách duy nhất là ghi giảm, và việc này lập thêm chứng từ ghi giảm.
- **E6** Kế toán viên đổi tài khoản hao mòn hoặc loại tài sản sau khi tài sản đã trích khấu hao → phải bị chặn như khi đổi nguyên giá (R11). ⚠ Hiện phần mềm cho đổi; số đã trích được tính theo tài khoản hao mòn mới nên bị coi như chưa trích, và lần trích sau sẽ trích lại toàn bộ.
- **E7** Sửa nguyên giá hoặc ngày bắt đầu của tài sản có ngày nằm trong kỳ đã khóa sổ → phải bị chặn như khi ghi tăng (R9). ⚠ Hiện phần mềm chỉ kiểm tra khóa sổ khi ghi tăng, không kiểm tra khi sửa; phần chênh lệch dồn vào lần trích tiếp theo.
- **E8** Chọn tài khoản đã ngừng theo dõi → phải bị chặn như khi hạch toán chứng từ. ⚠ Hiện phần mềm chỉ kiểm tra tài khoản có tồn tại và không có tài khoản con, không kiểm tra tài khoản còn đang dùng.

*Khi trích khấu hao*

- **E9** Bấm trích lần hai trong cùng tháng → phần mềm chặn và cho biết số chứng từ khấu hao đã có (R6).
- **E10** Trong tháng không có tài sản nào phải trích → phần mềm chặn và báo không có tài sản phải trích.
- **E11** Bỏ qua một tháng không trích → Kiểm tra số liệu báo Lỗi "Chưa trích khấu hao" cho tháng đó; lần trích sau tự trích bù (R4).
- **E12** Có tài sản đã trích nhiều hơn số phải trích (ví dụ lần trích trước tính dồn cả thời gian trước ngày số dư ban đầu) → màn hình khấu hao cảnh báo, kèm chứng từ liên quan để Kế toán trưởng bỏ ghi sổ, hủy và trích lại.
- **E13** Bất động sản đầu tư nắm giữ chờ tăng giá → không phải trích khấu hao theo chuẩn mực kế toán. ⚠ Hiện phần mềm trích khấu hao mọi bất động sản đầu tư, không phân biệt loại nắm giữ chờ tăng giá.

*Khi ghi giảm*

- **E14** Ngày ghi giảm trùng hoặc trước ngày bắt đầu tính khấu hao → phần mềm chặn.
- **E15** Ghi giảm thẻ đã ghi giảm → phần mềm chặn.
- **E16** Ghi giảm công cụ dụng cụ ở công ty có tài khoản 242 đã tách tài khoản chi tiết → bút toán phân bổ nốt phải ghi vào đúng tài khoản chi tiết trên thẻ (ví dụ 2421). ⚠ Hiện phần mềm luôn ghi Có tài khoản 242 tổng hợp, nên tài khoản chi tiết vẫn còn số dư.
- **E17** Ghi giảm với ngày lùi về một tháng đã trích khấu hao → phải bị chặn hoặc tính trừ phần đã trích sau ngày ghi giảm. ⚠ Hiện phần mềm không tính đến chứng từ khấu hao cuối tháng đó, nên trích trùng phần ngày đầu tháng và ghi sai giá trị còn lại; sau đó màn hình khấu hao mới báo trích thừa (E12).
- **E18** Kế toán hủy chứng từ ghi giảm → thẻ phải trở lại Đang dùng hoặc bị chặn hủy. ⚠ Hiện chứng từ ghi giảm là chứng từ thường nên hủy được, nhưng thẻ vẫn ở trạng thái Đã ghi giảm và không có cách khôi phục.
- **E19** Kho thiết bị không kết nối được khi ghi giảm → vẫn ghi giảm bình thường; việc báo sang Kho thiết bị bị bỏ qua.

## 5. Phân quyền

Quyền dưới đây áp dụng trong các công ty người dùng được giao. Công ty chưa được Chủ tịch duyệt ở TIMORI ONE hoặc bị từ chối thì mọi vai trò chỉ được xem.

| Vai trò | Quyền | Mã |
|---|---|---|
| Quản trị | Như Kế toán trưởng, ở mọi công ty | `admin` |
| Kế toán trưởng | Mọi quyền của kế toán viên; trích khấu hao hằng tháng; ghi giảm tài sản; sửa nguyên giá, ngày bắt đầu, hao mòn đầu kỳ và thời gian còn lại của tài sản đã trích; bỏ ghi sổ chứng từ khấu hao | `ktt` |
| Kế toán viên | Ghi tăng tài sản; sửa thẻ đang dùng (trừ các trường ở R11 khi đã trích); xem bảng khấu hao xem trước; hủy chứng từ khấu hao đã bỏ ghi sổ | `ketoan` |
| Chỉ xem | Xem sổ tài sản và bảng khấu hao | `viewer` |
| Hành chính nhân sự | Không xem được phân hệ này | `hcns` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| TSCĐ | Tài sản cố định | `HH` · `VH` · `TTC` |
| CCDC | Công cụ dụng cụ; cùng với chi phí trả trước, theo dõi ở tài khoản 242 và phân bổ dần vào chi phí | `CC` |
| Ghi tăng | Mở thẻ tài sản để bắt đầu theo dõi và trích khấu hao | `POST /api/assets` |
| Ghi giảm | Thôi theo dõi tài sản do thanh lý, nhượng bán hoặc lý do khác; phần mềm lập chứng từ xóa nguyên giá và hao mòn | `dispose` |
| Nguyên giá | Giá trị ghi nhận ban đầu của tài sản, hoặc tổng số tiền cần phân bổ của CCDC, chi phí trả trước | `cost` |
| Hao mòn lũy kế | Tổng số đã khấu hao hoặc phân bổ, gồm hao mòn khi bắt đầu theo dõi và số đã trích trên phần mềm | `accumulated` |
| Giá trị còn lại | Nguyên giá trừ hao mòn lũy kế | `net_value` |
| Khung thời gian TT 45 | Số năm khấu hao tối thiểu và tối đa của từng nhóm tài sản theo Phụ lục I TT 45/2013 | `TT45_GROUPS` |
| Ngày số dư ban đầu | Ngày công ty bắt đầu dùng phần mềm, khai ở màn hình Số dư ban đầu | `opening_meta.date` |
| Khóa sổ | Kế toán trưởng chốt số liệu đến một ngày; từ đó không ghi thêm hay sửa chứng từ trong kỳ đã khóa | `locked_until` |
| Kiểm tra số liệu | Màn hình rà soát sổ sách theo các mức Lỗi, Cảnh báo, Thông tin | `checks()` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ kế toán | Chứng từ mua tài sản hạch toán nguyên giá; chứng từ khấu hao và chứng từ ghi giảm đi theo vòng trạng thái và quy định khóa sổ chung của chứng từ |
| Kho thiết bị (tài liệu THIETBI, TIMORI ONE) | Gửi thiết bị mới để kế toán phân loại là tài sản cố định, công cụ dụng cụ hay chi phí một lần, và mở thẻ ở đây; cho biết ai đang giữ tài sản; báo thiết bị đã duyệt thanh lý để kế toán ghi giảm. Ngược lại, nhận danh sách thẻ và thông báo đã ghi giảm |
| Số dư ban đầu | Mở thẻ cho tài sản đang dùng khi chuyển từ phần mềm cũ; nguyên giá và hao mòn của các thẻ này đưa vào chứng từ số dư ban đầu; ngày số dư ban đầu quyết định thời điểm bắt đầu tính khấu hao (R5) |
| Khóa sổ và kết chuyển cuối kỳ | Chặn ghi tăng, trích khấu hao, ghi giảm vào kỳ đã khóa; chi phí khấu hao được kết chuyển cuối kỳ cùng các chi phí khác |
| Kiểm tra số liệu và Kiểm tra kế toán hằng tuần (TIMORI ONE) | Nhận các cảnh báo và lỗi của phân hệ tài sản: chưa trích khấu hao, sổ tài sản lệch sổ cái, không đủ tiêu chuẩn tài sản cố định, thời gian ngoài khung |
| Thu tiền thanh lý | Lập riêng bằng chứng từ thu, ghi thu nhập khác và thuế giá trị gia tăng đầu ra |
