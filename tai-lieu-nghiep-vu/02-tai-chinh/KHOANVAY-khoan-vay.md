# Khoản vay `KHOANVAY`

> **Căn cứ:** Quy định Chủ tịch các ngày 19/11, 20/11, 25/11, 28/11, 30/11 và 10/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/modules/loan.py`, `Timori-Quan-tri-tai-chinh/app/services/loans.py`, `Timori-ke-toan-app/loans.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Kế toán ngân sách quản lý toàn bộ khoản vay và hạn mức tín dụng của các công ty trong Group. Mọi thay đổi về khoản vay (hạn mức mới, hợp đồng vay hoặc khế ước mới, gia hạn, đổi lãi suất, tài sản bảo đảm, đối chiếu dư nợ, khai dư nợ đầu kỳ) đều phải lập hồ sơ vay và được duyệt; khi duyệt xong, phần mềm tự ghi vào sổ khoản vay. Từ sổ này và các chứng từ giải ngân, trả nợ đã ghi sổ, phần mềm tính dư nợ, lập lịch trả gốc lãi, nhắc lập lệnh trả nợ và cảnh báo đến hạn. Phần mềm kế toán lấy danh sách khế ước để theo dõi từng khế ước trên tài khoản 3411 và đối chiếu dư nợ hằng tháng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán ngân sách lập hồ sơ vay, gửi"] --> B{"Duyệt theo tuyến"}
    B -- "Trả lại" --> A
    B -- "Duyệt" --> C["Khoản vay có trong sổ khoản vay"]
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

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Hạn mức tín dụng, Hợp đồng vay / khế ước, Gia hạn / cơ cấu nợ, Tài sản bảo đảm / bảo lãnh | KTTH kiểm tra → CFO → Kiểm soát nội bộ → Chủ tịch | `chk → ctl → pre → chair` |
| Điều chỉnh lãi suất, Đối chiếu dư nợ | KTTH kiểm tra → CFO → Chủ tịch | `chk → ctl → chair` |
| Khai dư nợ đầu kỳ | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → Giám đốc khối | `chk → ktt → ctl → dir` |
| Khai dư nợ đầu kỳ, công ty chưa có Kế toán trưởng nhóm | Bỏ bước Kế toán trưởng nhóm | `ktt` |
| Khai dư nợ đầu kỳ, công ty chưa có Giám đốc khối | Chủ tịch duyệt cuối thay Giám đốc khối | `dir → chair` |
| Công ty đang tạm ngừng kinh doanh | Thêm bước Chủ tịch nếu tuyến chưa có | `chair` |

## 2. Sơ đồ trạng thái

### 2.1. Hồ sơ vay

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

**Ghi chú**

- Sơ đồ vẽ tuyến dài nhất của loại hồ sơ thông thường. Khai dư nợ đầu kỳ có thêm Chờ Kế toán trưởng nhóm sau KTTH và kết thúc ở Chờ Giám đốc khối.
- Ở mọi bước đang chờ, người duyệt trả lại được; hồ sơ về Nháp để người lập sửa.
- Mở lại, hủy (cả hồ sơ đang chờ lẫn đã duyệt) đi qua đề nghị mở lại / hủy, Chủ tịch quyết định, giống chứng từ thu chi (CHUNGTU, mục 2.2).
- Mở lại hoặc hủy hồ sơ đã duyệt thì phần mềm gỡ thay đổi hồ sơ đã ghi vào sổ khoản vay (bảng Theo loại).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | Kế toán ngân sách đang soạn, hoặc hồ sơ bị trả lại | `draft` | `create` · `reject` · `reopen` |
| Chờ KTTH kiểm tra | KTTH của công ty vay kiểm tra hồ sơ | `chk` | `submit` |
| Chờ Kế toán trưởng nhóm | Chỉ có ở hồ sơ khai dư nợ đầu kỳ | `ktt` | `approve` |
| Chờ CFO duyệt | Chờ Giám đốc tài chính duyệt | `ctl` | `approve` |
| Chờ Kiểm soát nội bộ | Kiểm soát nội bộ kiểm tra trước khi trình Chủ tịch | `pre` | `approve` |
| Chờ Giám đốc khối | Bước cuối của hồ sơ khai dư nợ đầu kỳ | `dir` | `approve` |
| Chờ Chủ tịch | Bước cuối của các hồ sơ còn lại | `chair` | `approve` |
| Đã duyệt | Đã duyệt xong, sổ khoản vay đã được cập nhật | `posted` | `approve` (bước cuối) · `apply_dossier()` |
| Đã hủy | Hồ sơ bị hủy theo duyệt của Chủ tịch | `cancelled` | `cancel` |

### 2.2. Khoản vay trong sổ

```mermaid
stateDiagram-v2
    state "Chờ giải ngân" as wait
    state "Đang vay" as active
    state "Đã tất toán" as closed
    [*] --> wait: Hồ sơ vay được duyệt
    wait --> active: Giải ngân ghi sổ hoặc khai dư nợ đầu kỳ
    active --> closed: Dư nợ về 0
    closed --> [*]
```

**Ghi chú**

- Tình trạng do phần mềm tự xác định từ chứng từ, không ai chọn tay.
- Hạn mức tín dụng là tổng số tiền ngân hàng cho phép vay; mỗi lần nhận nợ là một khế ước thuộc hạn mức. Hạn mức không có vòng tình trạng trên.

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

**Quy tắc**

- **R1** Sổ khoản vay chỉ được ghi khi hồ sơ vay được duyệt bước cuối; dư nợ không nhập tay.
- **R2** Hồ sơ vay không làm phát sinh tiền. Tiền vay, trả nợ phải qua chứng từ ở Thu Chi & Vay nợ có chọn khoản vay; luồng duyệt và các kiểm tra (giải ngân không vượt số tiền vay, trả gốc không vượt dư nợ) ở CHUNGTU.
- **R3** Người lập không được tự duyệt hoặc tự trả lại hồ sơ của mình; trả lại phải ghi lý do.
- **R4** Mã khoản vay, hạn mức là duy nhất; trùng thì phần mềm báo mã đã tồn tại. Khế ước nhận nợ (một lần nhận tiền vay cụ thể theo hợp đồng tín dụng hoặc hạn mức) mới dùng lại mã của hợp đồng đã có thì được ghi thành mã/số khế ước (chưa có số khế ước thì mã/HS số hồ sơ).
- **R5** Dư nợ đầu kỳ là dư nợ gốc tại ngày chốt của khoản vay có trước khi dùng phần mềm. Không khai cho ngày đã có giải ngân hoặc trả gốc ghi sổ; số tiền nhận trước ngày chốt không được lập chứng từ giải ngân.
- **R6** Mỗi lần trả gốc chỉ thanh toán một kỳ, theo thứ tự. Lệnh trả nợ là chứng từ Trả nợ gốc vay hoặc Trả lãi vay ở Thu Chi & Vay nợ.
  - Trả sớm trong vòng 10 ngày trước kỳ vẫn tính cho kỳ đó.
  - Trả trễ: ví dụ trả kỳ tháng 9 vào cuối tháng 11 thì chỉ tính cho kỳ tháng 9; kỳ tháng 10, 11 vẫn còn phải trả.
- **R7** Lãi mỗi kỳ là số dự kiến, bằng dư nợ thực tế từng ngày × lãi suất / 365. Kế toán ngân sách lập lệnh trả lãi theo số ngân hàng báo.
- **R8** Với cách trả gốc đều: có khai gốc mỗi kỳ (số gốc trả mỗi kỳ theo lịch ngân hàng) thì dùng số đó; không có thì chia đều dư nợ còn lại cho số kỳ còn lại.
- **R9** Khoản vay dài hạn: phần gốc đến hạn trong 12 tháng tới (kể cả kỳ quá hạn chưa trả) là nợ dài hạn đến hạn trả.
- **R10** Nhắc lệnh trả nợ chạy mỗi sáng sau 6 giờ. Mỗi kỳ chỉ nhắc một lần cho mỗi loại (sắp đến hạn, quá hạn).
- **R11** Ở phần mềm kế toán:
  - Mỗi lần đồng bộ, danh sách khế ước được lấy từ TIMORI ONE và mỗi chứng từ vay được gắn với khế ước của nó trên TK 3411 (tài khoản vay ngân hàng).
  - Dư nợ đầu kỳ không tự ghi sổ. Kế toán trưởng chỉ xác nhận "đã có trong sổ" khi số dư TK 3411 chưa gắn khế ước của ngân hàng đó tại ngày chốt đủ chứa dư nợ đầu kỳ; nếu không thì lập chứng từ số dư đầu kỳ nháp.
- **R12** Kết quả dùng ở chức năng khác:
  - Kế hoạch nguồn tháng lấy các kỳ trả gốc, lãi phải trả để lập nhu cầu tiền của tháng.
  - Kế hoạch trả nợ tháng ghi rõ công ty đang tạm ngừng kinh doanh.

**Edge case**

*Hồ sơ vay*

- **E1** Hồ sơ đổi lãi suất có ngày áp dụng → lãi từ ngày áp dụng trở đi tính theo lãi suất mới. ⚠ Hiện thay lãi suất ngay khi duyệt và tính lại lãi mọi kỳ chưa trả, không dùng ngày áp dụng.
- **E2** Gia hạn với ngày đáo hạn mới sớm hơn ngày đáo hạn cũ → phải chặn hoặc cảnh báo. ⚠ Hiện không kiểm tra.
- **E3** Hai hồ sơ đổi lãi suất lần lượt được duyệt, sau đó mở lại hồ sơ thứ nhất → lãi suất phải giữ theo hồ sơ thứ hai. ⚠ Hiện khôi phục lãi suất trước hồ sơ thứ nhất, mất thay đổi của hồ sơ thứ hai.
- **E4** Sửa gốc mỗi kỳ hoặc gắn dự án cho khoản vay đã có → thay đổi được ghi vào lịch sử hồ sơ gốc. ⚠ Hiện gốc mỗi kỳ được sửa thẳng, không qua hồ sơ có tuyến duyệt như các thay đổi khác (R1).

*Lịch trả nợ và nhắc*

- **E5** Cách trả gốc "Theo lịch của ngân hàng" → lịch phải theo lịch ngân hàng. ⚠ Hiện chưa có chỗ nhập lịch ngân hàng: coi như trả gốc một lần khi đáo hạn, không dùng gốc mỗi kỳ, chỉ đánh dấu "ước tính".
- **E6** Chưa có chứng từ trả lãi nào trên phần mềm → coi lãi đã trả đến kỳ liền trước kỳ trả gốc gần nhất.
- **E7** Kỳ trả nợ đã có lệnh đang duyệt mà quá hạn → báo quá hạn kèm số lệnh; lệnh đã duyệt chờ chi thì báo thêm Ngân quỹ.
- **E8** Tổng các khoản đến kỳ của một công ty lớn hơn số dư tiền hiện có → lời nhắc và kế hoạch trả nợ tháng ghi rõ số còn thiếu.
- **E9** Lệnh trả nợ được nhận là của một kỳ khi ngày lệnh cách ngày kỳ không quá 20 ngày. ⚠ Hiện với khoản vay trả hằng tháng, một lệnh trễ có thể được nhận cho kỳ liền sau, làm kỳ trước hiện như chưa lập lệnh.

*Phần mềm kế toán*

- **E10** Ngân hàng chưa được gắn với đối tượng kế toán → không xác nhận được dư nợ đầu kỳ; Kế toán trưởng gắn đối tượng trước (một lần cho mọi khế ước của bên cho vay đó).
- **E11** Đã xác nhận hoặc lập chứng từ dư nợ đầu kỳ → không xử lý lần hai; muốn bỏ thì chọn bỏ xử lý, bị chặn nếu chứng từ số dư đầu kỳ đã ghi sổ.
- **E12** Không kết nối được TIMORI ONE khi xem sổ theo khế ước → vẫn xem được số liệu sổ kế toán và dư nợ TIMORI ONE đã lưu lần trước, kèm thông báo lỗi.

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


## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** | |
| ├ Hồ sơ vay | Lập, sửa, gửi, duyệt, trả lại, đề nghị mở lại / hủy |
| └ Hồ sơ vay › tab Đề nghị mở lại | Đồng ý, không đồng ý mở lại / hủy |
| **Tổng quan** | |
| └ Ngân hàng và tín dụng › tab Tổng quan · Lịch trả nợ · Tiền và tài khoản · Danh sách khoản vay | Xem |
| **Sổ sách (phần mềm Kế toán)** | |
| └ Khoản vay theo khế ước | Gắn đối tượng, xử lý dư nợ đầu kỳ, xem |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập hồ sơ vay, chứng từ vay | Kế toán ngân sách – vay vốn | Được giao công ty VHS | test.ktngansach |
| KTTH kiểm tra | KTTH – Phụ trách kế toán | Được giao công ty vay (VHS) | test.ktth |
| Kế toán trưởng nhóm (hồ sơ khai dư nợ đầu kỳ) | Kế toán trưởng nhóm | Được giao công ty VHS | test.kttruong |
| CFO | Giám đốc tài chính (CFO) | – | test.cfo |
| Kiểm soát nội bộ (hạn mức, hợp đồng vay, gia hạn, tài sản bảo đảm) | Kiểm soát nội bộ | – | test.ksnb |
| Giám đốc khối (bước cuối hồ sơ khai dư nợ đầu kỳ) | Giám đốc khối | Được giao công ty VHS | test.giamdoc |
| Chủ tịch (bước cuối hồ sơ còn lại, mở lại / hủy, gộp tên bên cho vay) | Chủ tịch | – | test.chutich |
| Ngân quỹ (chi lệnh trả nợ, nhận báo quá hạn) | Ngân quỹ – Thanh toán | – | test.nganquy |
| Kế toán viên chỉ xem khoản vay | Kế toán viên | Có quyền lập Thu Chi & Vay nợ hoặc Hồ sơ vay | test.ketoan |
| Kế toán trưởng ở phần mềm Kế toán | Quyền Kế toán trưởng ở phần mềm Kế toán | Công ty VHS | test.kttruong (hoặc test.ktth) |
| Người không được xem | Nhân viên HCNS | – | test.hcns |

**Kịch bản thử nhanh:**

1. **Chuẩn bị:** VHS đã có hai khoản vay trong sổ là VAY-VHS-TEST-01 (Ngân hàng TMCP Quân Đội) và VAY-VHS-TEST-02 (VPBank). Chuẩn bị một tệp PDF bất kỳ, vì hồ sơ vay luôn phải có tệp gốc.
2. Đăng nhập test.ktngansach → Nghiệp vụ › Hồ sơ vay → lập hồ sơ "Điều chỉnh lãi suất" cho VAY-VHS-TEST-01, ghi lãi suất mới và ngày áp dụng, đính kèm tệp → Gửi. Mong đợi: tuyến KTTH → CFO → Chủ tịch.
3. Lần lượt test.ktth, test.cfo, test.chutich duyệt ở Nghiệp vụ › Chứng từ chờ tôi xử lý (test.chutich nhập lại mật khẩu `Test@2026` nếu được hỏi). Mong đợi: Đã duyệt; Tổng quan › Ngân hàng và tín dụng › tab Danh sách khoản vay hiện lãi suất mới.
4. test.ktngansach lập hồ sơ "Tài sản bảo đảm / bảo lãnh" cho VAY-VHS-TEST-02, đính kèm tệp → Gửi. test.ktth, test.cfo duyệt; test.ksnb thử Trả lại không lý do → bị chặn, rồi Trả lại có lý do. Mong đợi: hồ sơ về Nháp, test.ktngansach sửa và gửi lại được.
5. test.ktngansach lập hồ sơ "Đối chiếu dư nợ" tháng 11/2026 cho VAY-VHS-TEST-02, ghi dư nợ ngân hàng khác số trên sổ → test.ktth, test.cfo thấy chênh lệch ngay khi duyệt → test.chutich duyệt. Mong đợi: khoản vay hiện cảnh báo "Lệch đối chiếu". test.hcns không thấy mục Hồ sơ vay và Ngân hàng và tín dụng.
