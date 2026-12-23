# Tài sản cố định, công cụ dụng cụ, chi phí chờ phân bổ `TSCD`

> **Căn cứ:** TT 45/2013/TT-BTC (sửa đổi bởi TT 147/2016, TT 28/2017, TT 30/2025), TT 99/2025/TT-BTC; mã nguồn `Timori-ke-toan-app/assets.mjs`, `equipclass.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Kế toán theo dõi tài sản cố định (hữu hình, vô hình, thuê tài chính), bất động sản đầu tư, công cụ dụng cụ và chi phí chờ phân bổ trên một sổ tài sản, mỗi tài sản một thẻ. Hằng tháng, Kế toán trưởng bấm trích khấu hao và phân bổ; phần mềm tự tính theo phương pháp đường thẳng, lẻ theo số ngày trong tháng, và lập ngay chứng từ khấu hao đã ghi sổ. Khi tài sản thanh lý, nhượng bán, Kế toán trưởng ghi giảm thẻ; phần mềm trích nốt khấu hao đến ngày trước ngày ghi giảm và lập chứng từ ghi giảm. Kết quả là sổ tài sản luôn khớp với sổ cái và chi phí khấu hao vào đúng kỳ.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán hạch toán chứng từ mua tài sản"] --> B["Kế toán viên ghi tăng, mở thẻ tài sản"]
    subgraph KTB["Kho thiết bị (TIMORI ONE)"]
        K1["HCNS nhập kho thiết bị"]
    end
    K1 --> K2["Kế toán phân loại thiết bị"]
    K2 --> B
    B --> C["Kế toán trưởng xem bảng khấu hao tháng, bấm trích và ghi sổ"]
    C -- "Tháng sau" --> C
    subgraph TL["Kho thiết bị (TIMORI ONE)"]
        D{"Duyệt thanh lý thiết bị"}
    end
    C --> D
    D -- "Đồng ý" --> E["Kế toán trưởng ghi giảm thẻ"]
    C -- "Tài sản ngoài Kho thiết bị thanh lý, nhượng bán" --> E
    E --> F["Kế toán lập chứng từ thu tiền thanh lý, nếu có"]
    F --> G(["Kết thúc"])
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Đang dùng" as active
    state "Đã ghi giảm" as disposed
    [*] --> active: Ghi tăng
    active --> active: Sửa thẻ, trích khấu hao hằng tháng
    active --> disposed: Ghi giảm
    disposed --> [*]
```

**Ghi chú**

- Thẻ đã ghi giảm không sửa được, không ghi giảm lần nữa và không quay lại Đang dùng.
- Chứng từ khấu hao hằng tháng theo vòng trạng thái chung của chứng từ kế toán (R4).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Đang dùng | Tài sản đang theo dõi; được trích khấu hao hoặc phân bổ hằng tháng cho đến khi đủ số | `active` | `create` (ghi tăng; phân loại thiết bị từ Kho thiết bị) |
| Đã ghi giảm | Tài sản đã thanh lý, nhượng bán hoặc ghi giảm vì lý do khác; thôi trích từ ngày ghi giảm | `disposed` | `dispose` |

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

**Quy tắc**

- **R1** Ghi tăng ở phân hệ này chỉ mở thẻ tài sản; nguyên giá phải được hạch toán bằng chứng từ mua riêng.
- **R2** Thiết bị do HCNS nhập ở Kho thiết bị được kế toán phân loại ngay trên sổ tài sản: tài sản cố định, công cụ dụng cụ hoặc chi phí một lần.
  - Tài sản cố định, công cụ dụng cụ thì phần mềm tự mở thẻ. Chi phí một lần không mở thẻ.
  - Ngưỡng cần Kế toán trưởng duyệt và các quy tắc phân loại khác: xem tài liệu Kho thiết bị.
- **R3** Khấu hao và phân bổ:
  - Theo phương pháp đường thẳng: chia đều phần nguyên giá trừ hao mòn lũy kế đầu kỳ cho số tháng còn lại.
  - Tháng bắt đầu và tháng ghi giảm tính lẻ theo số ngày sử dụng, tính cả ngày đầu và ngày cuối.
  - Số trích mỗi tháng bằng hao mòn lũy kế phải có đến cuối tháng trừ số đã trích. Tháng bị bỏ sót thì Kiểm tra số liệu báo lỗi "Chưa trích khấu hao" và lần trích sau tự trích bù. Tổng số trích không vượt giá trị phải khấu hao.
  - Tài sản có trước ngày số dư ban đầu (ngày công ty bắt đầu dùng phần mềm) chỉ tính khấu hao từ ngày đó; phần trước đó nằm trong hao mòn lũy kế đầu kỳ. Nguyên giá và hao mòn của các thẻ này tự vào chứng từ số dư ban đầu.
- **R4** Chứng từ khấu hao:
  - Mỗi công ty mỗi tháng chỉ có một chứng từ khấu hao chưa hủy. Bấm trích lần hai trong tháng thì bị chặn, kèm số chứng từ đã có.
  - Phần mềm lập ở trạng thái Đã ghi sổ; không lập tay, không sửa tay.
  - Muốn tính lại: bỏ ghi sổ, hủy rồi chạy lại. Chứng từ đã hủy không khôi phục được.
- **R5** Không ghi tăng, trích khấu hao hay ghi giảm vào kỳ đã khóa sổ. ⚠ Hiện sửa nguyên giá hoặc ngày bắt đầu của tài sản có ngày trong kỳ đã khóa vẫn được; phần chênh lệch dồn vào lần trích tiếp theo.
- **R6** Ghi giảm:
  - Phần mềm trích nốt khấu hao đến ngày trước ngày ghi giảm rồi mới ghi giảm nguyên giá.
  - Thiết bị đã được duyệt thanh lý ở Kho thiết bị hiện ra để Kế toán trưởng ghi giảm. Tài sản không có trong Kho thiết bị thì Kế toán trưởng ghi giảm trực tiếp.
  - Tiền thu từ thanh lý lập riêng bằng chứng từ thu, ghi Có thu nhập khác và thuế giá trị gia tăng đầu ra.
- **R7** Tổng nguyên giá và hao mòn lũy kế trên sổ tài sản phải khớp số dư các tài khoản 211, 212, 213, 217 và hao mòn tương ứng trên sổ cái. Mở thẻ mà quên hạch toán chứng từ mua (hoặc ngược lại) thì Kiểm tra số liệu cảnh báo lệch.

**Edge case**

*Khi ghi tăng và sửa thẻ*

- **E1** Hai người cùng sửa một thẻ → người lưu sau bị chặn và được yêu cầu tải lại.
- **E2** TSCĐ hữu hình hoặc vô hình có nguyên giá dưới 30 triệu đồng → vẫn lưu được; Kiểm tra số liệu cảnh báo nên theo dõi là công cụ dụng cụ.
- **E3** Thẻ mở nhầm cần bỏ → phải xóa được thẻ chưa trích khấu hao. ⚠ Hiện không có chức năng xóa thẻ; chỉ ghi giảm được, và việc này lập thêm chứng từ ghi giảm.
- **E4** Kế toán viên đổi tài khoản hao mòn hoặc loại tài sản sau khi đã trích khấu hao → phải bị chặn như khi đổi nguyên giá. ⚠ Hiện cho đổi; số đã trích bị coi như chưa trích và lần sau trích lại toàn bộ.
- **E5** Chọn tài khoản đã ngừng theo dõi → phải bị chặn như khi hạch toán chứng từ. ⚠ Hiện chỉ kiểm tra tài khoản có tồn tại và không có tài khoản con.

*Khi trích khấu hao*

- **E6** Trong tháng không có tài sản nào phải trích → chặn, báo không có tài sản phải trích.
- **E7** Có tài sản đã trích nhiều hơn số phải trích (ví dụ lần trước tính dồn cả thời gian trước ngày số dư ban đầu) → màn hình khấu hao cảnh báo, kèm chứng từ liên quan để Kế toán trưởng bỏ ghi sổ, hủy và trích lại.
- **E8** Bất động sản đầu tư nắm giữ chờ tăng giá → không phải trích khấu hao theo chuẩn mực. ⚠ Hiện trích khấu hao mọi bất động sản đầu tư.

*Khi ghi giảm*

- **E9** Ghi giảm công cụ dụng cụ ở công ty đã tách 242 thành tài khoản chi tiết → bút toán phân bổ nốt phải ghi vào đúng tài khoản chi tiết trên thẻ (ví dụ 2421). ⚠ Hiện luôn ghi Có 242 tổng hợp, nên tài khoản chi tiết vẫn còn số dư.
- **E10** Ghi giảm với ngày lùi về một tháng đã trích khấu hao → phải bị chặn hoặc trừ phần đã trích sau ngày ghi giảm. ⚠ Hiện trích trùng phần ngày đầu tháng và ghi sai giá trị còn lại; sau đó màn hình khấu hao mới báo trích thừa (E7).
- **E11** Kế toán hủy chứng từ ghi giảm → thẻ phải trở lại Đang dùng hoặc bị chặn hủy. ⚠ Hiện hủy được, nhưng thẻ vẫn Đã ghi giảm và không có cách khôi phục.
- **E12** Kho thiết bị không kết nối được khi ghi giảm → vẫn ghi giảm bình thường; việc báo sang Kho thiết bị bị bỏ qua.

## 5. Phân quyền

Quyền dưới đây áp dụng trong các công ty người dùng được giao. Công ty chưa được Chủ tịch duyệt ở TIMORI ONE hoặc bị từ chối thì mọi vai trò chỉ được xem.

| Vai trò | Quyền | Mã |
|---|---|---|
| Quản trị | Như Kế toán trưởng, ở mọi công ty | `admin` |
| Kế toán trưởng | Mọi quyền của kế toán viên; trích khấu hao hằng tháng; ghi giảm tài sản; sửa nguyên giá, ngày bắt đầu, hao mòn đầu kỳ và thời gian còn lại của tài sản đã trích; bỏ ghi sổ chứng từ khấu hao | `ktt` |
| Kế toán viên | Ghi tăng tài sản; sửa thẻ đang dùng (trừ nguyên giá, ngày bắt đầu, hao mòn đầu kỳ và thời gian còn lại khi tài sản đã trích); xem bảng khấu hao xem trước; hủy chứng từ khấu hao đã bỏ ghi sổ | `ketoan` |
| Chỉ xem | Xem sổ tài sản và bảng khấu hao | `viewer` |
| Hành chính nhân sự | Không xem được phân hệ này | `hcns` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **TSCĐ & Tiền lương** (phần mềm Kế toán) | |
| ├ Tài sản cố định, CCDC | Ghi tăng, sửa thẻ, ghi giảm |
| ├ Tài sản cố định, CCDC › thẻ Thiết bị từ Kho thiết bị chờ kế toán phân loại | Phân loại thiết bị |
| └ Tính khấu hao, phân bổ | Xem bảng khấu hao tháng, trích khấu hao và ghi sổ |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Vai trò ghi theo phần mềm Kế toán (do TIMORI ONE cấp khi đăng nhập chung), trừ các bước làm ở TIMORI ONE. Mọi tài khoản test được giao công ty VHS; thử ở công ty VHS.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán hạch toán mua tài sản, ghi tăng thẻ, phân loại thiết bị từ Kho thiết bị | Kế toán viên | – | test.ketoan |
| Kế toán trưởng trích khấu hao, ghi giảm, duyệt phân loại thiết bị từ ngưỡng | Kế toán trưởng | – | test.kttruong hoặc test.ktth |
| HCNS nhập kho thiết bị (TIMORI ONE) | Nhân viên HCNS (TIMORI ONE) | Công ty VHS | test.hcns |
| Người duyệt thanh lý thiết bị (TIMORI ONE) | Giám đốc khối hoặc Chủ tịch (TIMORI ONE) | Công ty mình phụ trách, theo tài liệu Kho thiết bị | test.giamdoc, test.chutich |
| Người chỉ xem | Chỉ xem | – | test.cfo |

**Kịch bản thử nhanh:**

1. Đăng nhập phần mềm Kế toán bằng test.ketoan, chọn VHS. Lập và ghi sổ chứng từ mua máy tính ngày 01/12/2026: Nợ 211, Có 331 một nhà cung cấp, 36.000.000 đ.
2. test.ketoan vào TSCĐ & Tiền lương › Tài sản cố định, CCDC, ghi tăng thẻ: nguyên giá 36.000.000 đ, ngày bắt đầu dùng 01/12/2026, thời gian sử dụng 36 tháng. Mong đợi: thẻ hiện trong sổ tài sản.
3. test.ketoan vào Tính khấu hao, phân bổ, chọn tháng 12/2026. Mong đợi: bảng xem trước có thẻ trên, khấu hao 1.000.000 đ; không có nút "Trích khấu hao & ghi sổ".
4. Đăng nhập test.kttruong, cùng trang, bấm "Trích khấu hao & ghi sổ". Mong đợi: một chứng từ khấu hao tháng 12/2026 đã ghi sổ 1.000.000 đ (Có 2141); bấm trích lại tháng 12 bị chặn vì mỗi tháng có một chứng từ khấu hao.
5. Luồng thiết bị từ Kho thiết bị và thanh lý: làm theo kịch bản ở tài liệu Kho thiết bị (test.hcns nhập kho, test.giamdoc duyệt thanh lý); sau đó test.ketoan phân loại thiết bị ở thẻ "Thiết bị từ Kho thiết bị chờ kế toán phân loại", test.kttruong ghi giảm thẻ đã thanh lý.
