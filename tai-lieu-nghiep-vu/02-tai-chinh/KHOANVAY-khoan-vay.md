# Khoản vay `KHOANVAY`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch các ngày 19/11, 20/11, 25/11, 28/11, 30/11 và 10/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/modules/loan.py`, `Timori-Quan-tri-tai-chinh/app/services/loans.py`, `Timori-ke-toan-app/loans.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Kế toán ngân sách quản lý toàn bộ khoản vay và hạn mức tín dụng của các công ty trong Group. Mọi thay đổi về khoản vay (hạn mức mới, hợp đồng vay hoặc khế ước mới, gia hạn, đổi lãi suất, tài sản bảo đảm, đối chiếu dư nợ, khai dư nợ đầu kỳ) đều phải lập hồ sơ vay và được duyệt; khi duyệt xong, phần mềm tự ghi vào sổ khoản vay. Từ sổ này và các chứng từ giải ngân, trả nợ đã ghi sổ, phần mềm tính dư nợ, lập lịch trả gốc lãi, nhắc lập lệnh trả nợ và cảnh báo đến hạn. Phần mềm kế toán lấy danh sách khế ước để theo dõi từng khế ước trên tài khoản 3411 và đối chiếu dư nợ hằng tháng.

**Yêu cầu kỹ thuật:** Nhắc lệnh trả nợ chạy mỗi sáng sau 6 giờ. Lãi trên lịch trả nợ là số dự kiến, tính theo dư nợ thực tế từng ngày × lãi suất / 365. Chưa có số liệu về khối lượng khoản vay.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán ngân sách lập hồ sơ vay, gửi"] --> B{"Duyệt theo tuyến"}
    B -- "Trả lại" --> A
    B -- "Duyệt xong" --> C["Khoản vay có trong sổ khoản vay"]
    subgraph CT["Chứng từ thu chi"]
        D["Kế toán ngân sách lập chứng từ giải ngân, trả gốc, trả lãi"] --> E{"Duyệt theo tuyến chứng từ"}
    end
    C --> D
    E --> F["Kế toán ngân sách đối chiếu dư nợ với ngân hàng hằng tháng"]
    F --> G(["Kết thúc khi tất toán"])
    subgraph KT["Phần mềm kế toán"]
        H["Kế toán trưởng xử lý dư nợ đầu kỳ, theo dõi từng khế ước trên TK 3411"]
    end
    C --> H
```

Kế toán ngân sách lập hồ sơ vay cho mỗi thay đổi về khoản vay và gửi đi duyệt theo tuyến (bảng dưới). Khi Chủ tịch (hoặc Giám đốc khối, với hồ sơ khai dư nợ đầu kỳ) duyệt bước cuối, phần mềm tự cập nhật sổ khoản vay. Hồ sơ vay không làm phát sinh tiền: tiền giải ngân, trả gốc, trả lãi đi qua chứng từ ở Thu Chi & Vay nợ, có chọn khoản vay (luồng duyệt mô tả ở tài liệu Chứng từ thu chi). Đến kỳ trả nợ, phần mềm nhắc Kế toán ngân sách lập lệnh trả. Hằng tháng, Kế toán ngân sách lập hồ sơ Đối chiếu dư nợ theo xác nhận của ngân hàng.

Ở phía phần mềm kế toán, mỗi khi đồng bộ chứng từ, danh sách khế ước được lấy từ TIMORI ONE và mỗi chứng từ vay được gắn với khế ước của nó. Kế toán trưởng xử lý dư nợ đầu kỳ của khoản vay có từ trước và theo dõi dư nợ từng khế ước.

**Tuyến duyệt hồ sơ vay**

Tuyến duyệt phụ thuộc vào loại hồ sơ:

| Loại hồ sơ | Các bước duyệt | Mã |
|---|---|---|
| Hạn mức tín dụng, Hợp đồng vay / khế ước, Gia hạn / cơ cấu nợ, Tài sản bảo đảm / bảo lãnh | KTTH kiểm tra → CFO → Kiểm soát nội bộ → Chủ tịch | `chk → ctl → pre → chair` |
| Điều chỉnh lãi suất, Đối chiếu dư nợ | KTTH kiểm tra → CFO → Chủ tịch | `chk → ctl → chair` |
| Khai dư nợ đầu kỳ | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → Giám đốc khối | `chk → ktt → ctl → dir` |

- Hồ sơ khai dư nợ đầu kỳ: công ty chưa có Kế toán trưởng nhóm thì bỏ bước đó; chưa có Giám đốc khối thì Chủ tịch duyệt cuối.
- Các loại hồ sơ khác không có bước Kế toán trưởng nhóm.
- Công ty đang tạm ngừng kinh doanh: hồ sơ luôn qua Chủ tịch duyệt.

## 2. Sơ đồ trạng thái

**Hồ sơ vay**

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ KTTH kiểm tra" as chk
    state "Chờ CFO duyệt" as ctl
    state "Chờ Kiểm soát nội bộ" as pre
    state "Chờ Chủ tịch" as chair
    state "Đã duyệt, đã ghi sổ khoản vay" as posted
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> chk: Gửi
    chk --> ctl: Duyệt
    ctl --> pre: Duyệt
    pre --> chair: Duyệt
    chair --> posted: Duyệt
    chk --> draft: Trả lại
    chair --> draft: Trả lại
    posted --> draft: Chủ tịch duyệt mở lại
    posted --> cancelled: Chủ tịch duyệt hủy
    posted --> [*]
```

Sơ đồ thể hiện tuyến dài nhất của loại hồ sơ thông thường. Hồ sơ khai dư nợ đầu kỳ có thêm bước Chờ Kế toán trưởng nhóm (`ktt`) sau KTTH và kết thúc ở Chờ Giám đốc khối (`dir`). Ở mọi bước đang chờ, người duyệt có thể trả lại; hồ sơ về Nháp để người lập sửa. Mở lại hoặc hủy hồ sơ đã duyệt phải có đề nghị và được Chủ tịch duyệt; khi đó phần mềm gỡ thay đổi mà hồ sơ đã ghi vào sổ khoản vay.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | Kế toán ngân sách đang soạn, hoặc hồ sơ bị trả lại | `draft` |
| Chờ KTTH kiểm tra | KTTH của công ty vay kiểm tra hồ sơ | `chk` |
| Chờ Kế toán trưởng nhóm | Chỉ có ở hồ sơ khai dư nợ đầu kỳ | `ktt` |
| Chờ CFO duyệt | | `ctl` |
| Chờ Kiểm soát nội bộ | Kiểm soát nội bộ kiểm tra trước khi trình Chủ tịch | `pre` |
| Chờ Giám đốc khối | Bước cuối của hồ sơ khai dư nợ đầu kỳ | `dir` |
| Chờ Chủ tịch | Bước cuối của các hồ sơ còn lại | `chair` |
| Đã duyệt | Đã duyệt xong, sổ khoản vay đã được cập nhật | `posted` |
| Đã hủy | Hồ sơ bị hủy theo duyệt của Chủ tịch | `cancelled` |

**Khoản vay trong sổ** – tình trạng do phần mềm tự xác định từ chứng từ, không ai chọn tay:

| Tình trạng | Ý nghĩa | Mã |
|---|---|---|
| Hạn mức | Bản ghi là hạn mức tín dụng; dư nợ là tổng dư nợ các khế ước thuộc hạn mức | `kind='limit'` |
| Chờ giải ngân | Khoản vay đã duyệt, chưa có giải ngân ghi sổ và chưa khai dư nợ đầu kỳ | `status_of()` |
| Đang vay | Còn dư nợ | `status_of()` |
| Đã tất toán | Đã giải ngân và dư nợ về 0 | `status_of()` |

## 3. Input & Output

**Input** – thông tin Kế toán ngân sách nhập vào hồ sơ vay:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày hồ sơ | Có | | `doc_date` |
| Loại hồ sơ | Có | Một trong 7 loại (xem bảng Theo loại) | `kind` |
| Công ty vay | Với hạn mức, hợp đồng vay | Hồ sơ khác lấy công ty của khoản vay đã chọn | `company_id` |
| Khoản vay | Với 5 loại hồ sơ trên khoản vay có sẵn | Chọn khoản vay hoặc hạn mức đã duyệt; đổi lãi suất, đối chiếu, khai dư nợ đầu kỳ phải chọn khoản vay, không chọn hạn mức | `loan_id` |
| Mã khoản vay / hạn mức | Với hạn mức, hợp đồng vay | Tự viết hoa; không trùng mã đã có. Khế ước mới dùng lại mã của hợp đồng đã có thì được ghi thành mã/số khế ước | `code` |
| Bên cho vay, loại bên cho vay | Với hạn mức, hợp đồng vay | Loại: Ngân hàng, Tổ chức tín dụng khác, Cá nhân, Công ty trong Group, Tổ chức khác | `lender` · `lender_type` |
| Số hợp đồng tín dụng, số khế ước | Không | | `contract_no` · `drawdown_no` |
| Thuộc hạn mức | Không | Phải là hạn mức của cùng công ty | `limit_id` |
| Kỳ hạn | Với hợp đồng vay | Ngắn hạn hoặc Dài hạn | `term` |
| Tổng hạn mức | Với hạn mức | Lớn hơn 0 | `limit_amount` |
| Số tiền vay | Với hợp đồng vay | | `amount` |
| Ngày hiệu lực, ngày đáo hạn | Đáo hạn bắt buộc với hạn mức, hợp đồng vay | Đáo hạn không trước ngày hiệu lực | `start_date` · `maturity_date` |
| Lãi suất, loại lãi suất | Không | 0 đến 40%/năm; Cố định hoặc Thả nổi | `rate` · `rate_type` |
| Ngày trả lãi hằng tháng | Không | 1 đến 31; bỏ trống thì lấy ngày của ngày đáo hạn | `interest_day` |
| Cách trả gốc | Với hợp đồng vay | Trả gốc một lần cuối kỳ, Trả gốc đều hằng tháng, Theo lịch của ngân hàng | `repay_method` |
| Ngày chốt và dư nợ gốc tại ngày chốt | Bắt buộc với khai dư nợ đầu kỳ; tuỳ chọn khi lập hợp đồng vay | Dư nợ lớn hơn 0 và không lớn hơn số tiền vay; ngày chốt không sau hôm nay và phải trước mọi chứng từ giải ngân, trả gốc đã ghi sổ | `opening_date` · `opening_balance` |
| Gốc mỗi kỳ theo khế ước | Không | Không lớn hơn số tiền vay | `installment` |
| Ngày đáo hạn mới, lãi suất mới | Với gia hạn: ít nhất một trong hai; với đổi lãi suất: lãi suất mới | | `new_maturity` · `new_rate` |
| Ngày áp dụng | Với đổi lãi suất | | `effective_date` |
| Tài sản bảo đảm / bên bảo lãnh | Với tài sản bảo đảm | Kèm công ty sở hữu (khác công ty vay là bảo lãnh chéo), giá trị, hạn bảo hiểm | `collateral` · `owner_company_id` · `collateral_value` · `insurance_expiry` |
| Tháng đối chiếu, dư nợ theo ngân hàng | Với đối chiếu dư nợ | Dư nợ được phép bằng 0 | `period` · `bank_balance` |
| Dự án | Không | Bỏ trống là vay bổ sung vốn lưu động | `project` |
| Mục đích, số tờ trình, ghi chú | Không | | `description` · `doc_no` · `note` |

**Theo loại** – kết quả ghi vào sổ khoản vay khi hồ sơ được duyệt:

| Loại hồ sơ | Mã | Kết quả khi duyệt | Khi mở lại / hủy |
|---|---|---|---|
| Hạn mức tín dụng | `Hạn mức tín dụng` | Thêm một hạn mức vào sổ | Xoá hạn mức; bị chặn nếu đã có chứng từ hoặc hồ sơ khác dùng |
| Hợp đồng vay / khế ước | `Hợp đồng vay / khế ước` | Thêm một khoản vay, kèm dư nợ đầu kỳ nếu có khai | Như trên |
| Khai dư nợ đầu kỳ | `Khai dư nợ đầu kỳ (khoản vay có trước)` | Ghi dư nợ đầu kỳ, ngày chốt, gốc mỗi kỳ vào khoản vay | Trả lại số cũ |
| Gia hạn / cơ cấu nợ | `Gia hạn / cơ cấu nợ` | Đổi ngày đáo hạn và/hoặc lãi suất | Trả lại số cũ |
| Điều chỉnh lãi suất | `Điều chỉnh lãi suất` | Đổi lãi suất | Trả lại số cũ |
| Tài sản bảo đảm / bảo lãnh | `Tài sản bảo đảm / bảo lãnh` | Thêm tài sản bảo đảm vào khoản vay | Xoá tài sản đó |
| Đối chiếu dư nợ | `Đối chiếu dư nợ` | Lưu dư nợ trên sổ tại cuối tháng, dư nợ ngân hàng và chênh lệch. Người duyệt thấy chênh lệch ngay khi duyệt | Xoá lần đối chiếu |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Sổ khoản vay | Khi hồ sơ được duyệt bước cuối | Trang Ngân hàng và tín dụng; khoản vay được chọn khi lập chứng từ vay | `loans` |
| Dư nợ | Luôn tính lại | Dư nợ đầu kỳ + giải ngân đã ghi sổ − trả gốc đã ghi sổ | `movements()` |
| Lịch trả nợ | Khi xem khoản vay; xem trước khi lập hồ sơ | Các kỳ chưa trả: ngày, gốc, lãi dự kiến, dư nợ sau kỳ | `schedule()` · `preview()` |
| Phân loại ngắn hạn / dài hạn | Khi xem | Gốc dài hạn đến hạn trong 12 tháng tới và trong năm tài chính; dư nợ dài hạn còn lại | `split_current()` |
| Cảnh báo | Khi xem | Trên từng khoản vay và Dashboard vay (bảng Cảnh báo dưới) | `warnings()` |
| Kế hoạch trả nợ tháng, lệnh trả nợ đến kỳ | Khi xem | Từng kỳ trả gốc, lãi: đã lập lệnh chưa, đã chi chưa, công ty còn thiếu bao nhiêu tiền | `month_plan()` · `due_orders()` |
| Nhắc lập lệnh trả nợ | Mỗi sáng, kỳ còn 7 ngày trở xuống mà chưa lập lệnh | Kế toán ngân sách, KTTH công ty vay | `remind_daily()` |
| Báo quá hạn trả nợ | Mỗi sáng, kỳ đã qua mà chưa chi xong | Như trên, thêm CFO, Chủ tịch; lệnh đã duyệt đang chờ chi thì báo cả Ngân quỹ. Mỗi kỳ báo một lần | `remind_daily()` |
| Màn hình Ngân hàng và tín dụng | Khi xem | Tổng dư nợ ngắn, dài hạn, lãi suất bình quân, nợ từng ngân hàng, phải trả tháng này và 3 tháng tới, số dư từng tài khoản so với nghĩa vụ 30 ngày, nghĩa vụ 12 tháng, hạn mức, tài sản bảo đảm, bảo lãnh chéo | `overview()` |
| Vay theo dự án | Khi xem | Hạn mức, đã giải ngân, dư nợ, lãi đã trả theo dự án | `by_project()` |
| Danh sách khế ước cho phần mềm kế toán | Khi phần mềm kế toán đồng bộ | Mã, bên cho vay, số hợp đồng, khế ước, dư nợ đầu kỳ, dư nợ tại ngày | `export_for_accounting()` |
| Sổ theo khế ước (phần mềm kế toán) | Khi xem | Phát sinh TK 3411, lãi, phí và dư nợ từng khế ước; so với dư nợ TIMORI ONE | `report()` · `ledger()` |
| Cảnh báo ở Kiểm tra kế toán | Khi chạy kiểm tra | Dư nợ khế ước cuối tháng lệch TIMORI ONE; dư nợ đầu kỳ chưa xử lý | `checks()` |
| Lịch sử | Mỗi thao tác trên hồ sơ, khi khai gốc mỗi kỳ, gắn dự án, gộp tên bên cho vay | Lịch sử hồ sơ vay | `log()` |

**Cảnh báo trên khoản vay đang vay** – phần mềm tự đặt:

| Cảnh báo | Khi nào | Mã |
|---|---|---|
| Thiếu lãi suất / Lãi trên 10% | Chưa khai lãi suất / lãi suất trên 10%/năm | `warnings()` |
| Đến hạn trong 7, 30 hoặc 31–90 ngày; Quá hạn N ngày | Theo ngày đáo hạn | `warnings()` |
| Chưa đối chiếu dư nợ tháng trước | Khoản vay bắt đầu từ tháng trước trở về trước mà chưa có hồ sơ đối chiếu tháng trước | `warnings()` |
| Lệch đối chiếu | Lần đối chiếu gần nhất còn chênh lệch với ngân hàng | `warnings()` |
| Bảo hiểm tài sản bảo đảm sắp / đã hết hạn | Hạn bảo hiểm còn 30 ngày trở xuống | `warnings()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ Kế toán ngân sách được lập hồ sơ vay.
- **R2** Sổ khoản vay chỉ được ghi khi hồ sơ vay được duyệt bước cuối; dư nợ không nhập tay.
- **R3** Dư nợ bằng dư nợ đầu kỳ cộng giải ngân đã ghi sổ trừ trả gốc đã ghi sổ.
- **R4** Hồ sơ vay không làm phát sinh tiền; tiền vay, trả nợ phải qua chứng từ ở Thu Chi & Vay nợ có chọn khoản vay.
- **R5** Người lập không được tự duyệt hoặc tự trả lại hồ sơ của mình; trả lại phải ghi lý do.
- **R6** Mã khoản vay, hạn mức là duy nhất. Khế ước mới dùng lại mã của hợp đồng đã có được ghi thành mã/số khế ước (chưa có số khế ước thì mã/HS số hồ sơ).
- **R7** Không khai dư nợ đầu kỳ cho ngày đã có giải ngân hoặc trả gốc ghi sổ; số tiền nhận trước ngày chốt không được lập chứng từ giải ngân.
- **R8** Mở lại hoặc hủy hồ sơ đã duyệt phải có đề nghị ghi lý do và được Chủ tịch duyệt. Hồ sơ tạo khoản vay chỉ mở lại được khi khoản vay chưa có chứng từ hay hồ sơ nào khác dùng tới.
- **R9** Mỗi lần trả gốc chỉ thanh toán một kỳ, theo thứ tự. Trả sớm trong vòng 10 ngày trước kỳ vẫn tính cho kỳ đó.
- **R10** Lãi mỗi kỳ là số dự kiến, tính trên dư nợ thực tế từng ngày; Kế toán ngân sách lập lệnh trả lãi theo số ngân hàng báo.
- **R11** Với cách trả gốc đều, nếu có khai gốc mỗi kỳ theo khế ước thì dùng số đó; không có thì chia đều dư nợ còn lại cho số kỳ còn lại.
- **R12** Khoản vay dài hạn: phần gốc đến hạn trong 12 tháng tới (kể cả kỳ quá hạn chưa trả) là nợ dài hạn đến hạn trả.
- **R13** Mỗi kỳ trả nợ chỉ được nhắc một lần cho mỗi loại (sắp đến hạn, quá hạn).
- **R14** Chỉ Chủ tịch được gộp các tên bên cho vay bị ghi lệch về một tên; mỗi hồ sơ bị đổi tên được ghi lịch sử.
- **R15** Ở phần mềm kế toán, dư nợ đầu kỳ không tự ghi sổ. Kế toán trưởng chỉ xác nhận "đã có trong sổ" khi số dư TK 3411 chưa gắn khế ước của ngân hàng đó tại ngày chốt đủ để chứa dư nợ đầu kỳ; nếu không thì lập chứng từ số dư đầu kỳ nháp.

**Edge case**

*Hồ sơ vay*

- **E1** Khai Hợp đồng vay mà mã đã có trong sổ và trùng cả số khế ước → phần mềm báo mã đã tồn tại (R6).
- **E2** Chọn hạn mức của công ty khác cho khế ước → phần mềm chặn.
- **E3** Hồ sơ đổi lãi suất có ngày áp dụng → lãi từ ngày áp dụng trở đi tính theo lãi suất mới. ⚠ Hiện phần mềm thay lãi suất ngay khi duyệt và tính lại lãi mọi kỳ chưa trả theo lãi suất mới, không dùng ngày áp dụng.
- **E4** Gia hạn với ngày đáo hạn mới sớm hơn ngày đáo hạn cũ → phải chặn hoặc cảnh báo. ⚠ Hiện phần mềm không kiểm tra.
- **E5** Hai hồ sơ đổi lãi suất lần lượt được duyệt, sau đó mở lại hồ sơ thứ nhất → lãi suất phải giữ theo hồ sơ thứ hai. ⚠ Hiện phần mềm khôi phục lãi suất trước hồ sơ thứ nhất, làm mất thay đổi của hồ sơ thứ hai.
- **E6** Hồ sơ đối chiếu dư nợ đang chờ duyệt → người duyệt thấy ngay dư nợ trên sổ, dư nợ ngân hàng và chênh lệch.
- **E7** Kế toán ngân sách, KTTH, Kế toán trưởng nhóm, CFO, Chủ tịch sửa gốc mỗi kỳ hoặc gắn dự án cho khoản vay đã có → thay đổi được ghi vào lịch sử hồ sơ gốc. ⚠ Hiện gốc mỗi kỳ được sửa thẳng, không qua hồ sơ có tuyến duyệt như các thay đổi khác (R2).

*Lịch trả nợ và nhắc*

- **E8** Cách trả gốc "Theo lịch của ngân hàng" → lịch phải theo lịch ngân hàng. ⚠ Hiện phần mềm chưa có chỗ nhập lịch ngân hàng: coi như trả gốc một lần khi đáo hạn, không dùng gốc mỗi kỳ, chỉ đánh dấu "ước tính".
- **E9** Trả trễ kỳ tháng 9 vào cuối tháng 11 → chỉ tính trả cho kỳ tháng 9; kỳ tháng 10, 11 vẫn còn phải trả (R9).
- **E10** Chưa có chứng từ trả lãi nào trên phần mềm → coi lãi đã trả đến kỳ liền trước kỳ trả gốc gần nhất.
- **E11** Kỳ trả nợ đã có lệnh đang duyệt mà quá hạn → báo quá hạn kèm số lệnh; lệnh đã duyệt chờ chi thì báo thêm Ngân quỹ.
- **E12** Tổng các khoản đến kỳ của một công ty lớn hơn số dư tiền hiện có → phần mềm ghi rõ số còn thiếu trong lời nhắc và kế hoạch trả nợ tháng.
- **E13** Lệnh trả nợ được nhận là của một kỳ khi ngày lệnh cách ngày kỳ không quá 20 ngày. ⚠ Hiện với khoản vay trả hằng tháng, một lệnh trễ có thể được nhận cho kỳ liền sau, làm kỳ trước hiện như chưa lập lệnh.

*Phần mềm kế toán*

- **E14** Ngân hàng chưa được gắn với đối tượng kế toán → không xác nhận được dư nợ đầu kỳ; Kế toán trưởng gắn đối tượng trước (một lần cho mọi khế ước của bên cho vay đó).
- **E15** Đã xác nhận hoặc lập chứng từ dư nợ đầu kỳ → không xử lý lần hai; muốn bỏ thì chọn bỏ xử lý, bị chặn nếu chứng từ số dư đầu kỳ đã ghi sổ.
- **E16** Không kết nối được TIMORI ONE khi xem sổ theo khế ước → vẫn xem được số liệu sổ kế toán và dư nợ TIMORI ONE đã lưu lần trước, kèm thông báo lỗi.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán ngân sách | Lập, sửa, gửi hồ sơ vay; lập chứng từ giải ngân, trả nợ, lệnh trả nợ đến kỳ; khai gốc mỗi kỳ, gắn dự án; xem mọi khoản vay | `budget` |
| KTTH | Kiểm tra hồ sơ vay của công ty mình; khai gốc mỗi kỳ, gắn dự án; xem khoản vay của công ty mình; nhận nhắc trả nợ | `chief_accountant` |
| Kế toán trưởng nhóm | Duyệt hồ sơ khai dư nợ đầu kỳ; khai gốc mỗi kỳ, gắn dự án; xem khoản vay của công ty mình | `group_chief` |
| CFO | Duyệt mọi hồ sơ vay; khai gốc mỗi kỳ, gắn dự án; xem tất cả; nhận báo quá hạn | `cfo` |
| Kiểm soát nội bộ | Kiểm tra trước hồ sơ hạn mức, hợp đồng vay, gia hạn, tài sản bảo đảm; xem tất cả | `auditor` |
| Giám đốc khối | Duyệt cuối hồ sơ khai dư nợ đầu kỳ; xem khoản vay của công ty mình | `director` |
| Chủ tịch | Duyệt cuối các hồ sơ còn lại; duyệt mở lại, hủy hồ sơ; gộp tên bên cho vay; xem tất cả; nhận báo quá hạn | `chairman` |
| Ngân quỹ | Xem tất cả; nhận báo khi lệnh trả nợ đã duyệt mà quá hạn chưa chi | `treasury` |
| Kế toán viên | Chỉ xem khoản vay khi có quyền lập chứng từ Thu Chi hoặc hồ sơ vay | `staff` |
| Kế toán trưởng (phần mềm kế toán) | Gắn ngân hàng với đối tượng kế toán; xác nhận hoặc lập chứng từ dư nợ đầu kỳ của khế ước | `ktt` |
| Hành chính nhân sự, Quản lý hợp đồng, Quản trị hệ thống | Không xem khoản vay | `hr` · `contract_mgr` · `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Hồ sơ vay | Hồ sơ ghi một thay đổi về khoản vay, phải được duyệt mới có hiệu lực | `doc_loan` |
| Sổ khoản vay | Danh sách khoản vay và hạn mức đã duyệt | `loans` |
| Hạn mức tín dụng | Tổng số tiền ngân hàng cho phép vay; mỗi lần nhận nợ là một khế ước thuộc hạn mức | `kind='limit'` |
| Khế ước nhận nợ | Một lần nhận tiền vay cụ thể theo hợp đồng tín dụng hoặc hạn mức | `drawdown_no` |
| Dư nợ đầu kỳ | Dư nợ gốc tại ngày chốt của khoản vay đã có trước khi dùng phần mềm | `opening_balance` |
| Gốc mỗi kỳ | Số gốc trả mỗi kỳ theo lịch trả nợ của ngân hàng | `installment` |
| Lệnh trả nợ | Chứng từ Trả nợ gốc vay hoặc Trả lãi vay lập ở Thu Chi & Vay nợ | `doc_cashbook` |
| Nợ dài hạn đến hạn trả | Phần gốc của khoản vay dài hạn phải trả trong 12 tháng tới | `due12` |
| Bảo lãnh chéo | Tài sản bảo đảm hoặc bảo lãnh của một công ty cho khoản vay của công ty khác trong Group | `owner_company_id` |
| TSĐB | Tài sản bảo đảm | `collateral` |
| TK 3411 | Tài khoản kế toán vay ngân hàng | `3411` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ thu chi | Chứng từ giải ngân, nhận vay cá nhân, trả gốc, trả lãi, phí khoản vay chọn khoản vay trong sổ; phần mềm chặn giải ngân vượt số tiền vay và trả gốc vượt dư nợ. Luồng duyệt các chứng từ này mô tả ở tài liệu Chứng từ thu chi |
| Phần mềm kế toán | Lấy danh sách khế ước và dư nợ tại ngày để theo dõi từng khế ước trên TK 3411, gắn chứng từ vay với khế ước, đối chiếu dư nợ cuối tháng |
| Kiểm tra kế toán hằng tuần | Nhận cảnh báo dư nợ khế ước lệch và dư nợ đầu kỳ chưa xử lý từ phần mềm kế toán |
| Kế hoạch nguồn tháng | Lấy các kỳ trả gốc, lãi phải trả để lập nhu cầu tiền của tháng |
| Thấu chi & xoá quỹ âm | Số dư tài khoản dùng để báo công ty còn thiếu tiền cho kỳ trả nợ |
| Tạm ngừng kinh doanh | Công ty tạm ngừng: hồ sơ vay luôn qua Chủ tịch duyệt; kế hoạch trả nợ tháng hiện công ty đang tạm ngừng |
| Việc chờ tôi duyệt | Liệt kê hồ sơ vay đang chờ từng người duyệt |
