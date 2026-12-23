# Chứng từ thu chi `CHUNGTU`

> **Căn cứ:** Mô hình Tài chính – Kế toán TIMORI GROUP (v06) và các quyết định của Chủ tịch ghi trong mã nguồn; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/workflow.py`, `app/modules/*.py`, `app/permissions.py`, `app/services/docfiles.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Mọi khoản tiền vào, tiền ra trên tài khoản ngân hàng và quỹ tiền mặt của các công ty trong Group đều đi qua một chứng từ trên TIMORI ONE. Kế toán lập chứng từ (hoặc phần mềm tự lập từ đề nghị, hợp đồng, bảng lương, sao kê), chứng từ đi qua các cấp duyệt theo số tiền và tính chất khoản, Ngân quỹ chi tiền và phần mềm ghi sổ quỹ. Sau đó Kiểm soát nội bộ hậu kiểm; chứng từ sai chỉ sửa hoặc hủy được khi Chủ tịch đồng ý. Chứng từ đã ghi sổ được phần mềm kế toán lấy về để hạch toán. Năm phân hệ dùng chung luồng này: Thu Chi & Vay nợ, Thanh toán đối tác, Quỹ TM & tạm ứng, Thanh toán lương và Hồ sơ vay.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph NG["Đề nghị / Hợp đồng / Bảng lương / Sao kê"]
        S["Phần mềm lập sẵn chứng từ từ hồ sơ đã duyệt"]
    end
    A["Kế toán lập, đính kèm chứng từ gốc, gửi"] --> B{"Duyệt theo tuyến"}
    S --> B
    B -- "Trả lại" --> A
    B -- "Đồng ý, có tiền ra" --> C["Ngân quỹ chi, ghi số UNC"]
    B -- "Đồng ý, không có tiền ra" --> H
    C --> H["KSNB hậu kiểm"]
    H --> F(["Kết thúc"])
    H -- "Phát hiện sai" --> R["Người liên quan đề nghị mở lại / hủy"]
    R --> G{"Chủ tịch"}
    G -- "Đồng ý mở lại" --> A
    G -- "Đồng ý hủy" --> X(["Đã hủy"])
    G -- "Không đồng ý" --> F
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Khoản chi đến N | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → Giám đốc nhóm → Ngân quỹ chi | `chk → ktt → ctl → dir → pay` |
| Khoản chi trên N | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → KSNB (Kiểm soát nội bộ) kiểm tra trước → Giám đốc nhóm → Chủ tịch → Ngân quỹ chi | `chk → ktt → ctl → pre → dir → chair → pay` |
| Giao dịch đặc biệt (xem bảng Theo loại) | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → KSNB kiểm tra trước → Chủ tịch → Ngân quỹ chi nếu có tiền ra. Giám đốc nhóm không duyệt | `chk → ktt → ctl → pre → chair (→ pay)` |
| Khoản thu đến N / trên N | Như khoản chi cùng mức, không có bước Ngân quỹ chi | `chk → ktt → ctl → dir` · `… → pre → dir → chair` |
| Không phát sinh tiền (Quyết toán tạm ứng) | KTTH kiểm tra → Kế toán trưởng nhóm | `chk → ktt` |
| Khoản vay ở Thu Chi & Vay nợ, Hồ sơ vay | Tuyến riêng, xem bảng Theo loại | – |
| Công ty chưa có Kế toán trưởng nhóm | Bỏ bước Kế toán trưởng nhóm | `ktt` |
| Công ty chưa có tài khoản Giám đốc nhóm | Chủ tịch duyệt thay ở bước Giám đốc nhóm (khoản đến N) hoặc bỏ bước Giám đốc nhóm (khoản trên N) | `dir → chair` |
| KTTH là người lập (lập thay kế toán viên vắng) | Bỏ bước KTTH kiểm tra; Kế toán trưởng nhóm kiểm tra đầu tiên, chưa có thì CFO | `is_proxy()` |
| Chứng từ lập sẵn từ đề nghị hoặc hợp đồng, công ty có Kế toán viên | Thêm bước Kế toán viên tiếp nhận trước KTTH. Nếu chính Kế toán viên lập đề nghị thì không thêm | `ktv` |
| KTTH tiếp nhận thay ở bước Kế toán viên | Bỏ luôn bước KTTH kiểm tra | `ktv` |
| Ngày chứng từ thuộc thời gian công ty tạm ngừng kinh doanh | Thêm bước Chủ tịch (trước Ngân quỹ chi) nếu tuyến chưa có | `suspension.route_note()` |

## 2. Sơ đồ trạng thái

### 2.1. Chứng từ

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ KTTH kiểm tra" as chk
    state "Chờ CFO duyệt" as ctl
    state "Chờ Giám đốc nhóm" as dir
    state "Chờ Ngân quỹ chi" as pay
    state "Đã ghi sổ" as posted
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> chk: Gửi
    chk --> ctl: Duyệt
    ctl --> dir: Duyệt
    dir --> pay: Duyệt
    pay --> posted: Chi, ghi sổ
    dir --> posted: Duyệt (khoản thu)
    chk --> draft: Trả lại
    posted --> draft: Mở lại
    posted --> cancelled: Hủy
    draft --> [*]: Xóa
    cancelled --> [*]
```

**Ghi chú**

- Sơ đồ vẽ tuyến thường gặp của khoản đến N. Tùy tuyến, chứng từ còn qua Chờ Kế toán viên tiếp nhận, Chờ Kế toán trưởng duyệt, Chờ KSNB kiểm tra, Chờ Chủ tịch.
- Ở mọi trạng thái chờ, người giữ bước trả lại được về Nháp.
- Chứng từ lập sẵn từ đề nghị hoặc bảng lương bị trả lại → Đã hủy (E13).
- Chứng từ đang chờ cũng mở lại về Nháp hoặc hủy được khi Chủ tịch đồng ý (xem 2.2).
- Nháp chưa gửi thì người lập xóa hẳn được.
- Hậu kiểm là dấu trên chứng từ Đã ghi sổ, không phải trạng thái riêng. Chỉ KSNB đánh dấu, chỉ với chứng từ đã ghi sổ.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | Người lập đang soạn, hoặc chứng từ bị trả lại, hoặc đã được mở lại | `draft` | `create` · `reject` · `reopen` |
| Chờ Kế toán viên tiếp nhận | Chứng từ lập sẵn từ đề nghị / hợp đồng chờ kế toán viên kiểm tra hồ sơ | `ktv` | `submit` |
| Chờ KTTH kiểm tra | Chờ KTTH (hoặc kế toán viên lương với bảng lương) kiểm tra hồ sơ | `chk` | `submit` · `approve` |
| Chờ Kế toán trưởng duyệt | Chờ Kế toán trưởng nhóm phụ trách công ty | `ktt` | `submit` · `approve` |
| Chờ CFO duyệt | Chờ Giám đốc tài chính | `ctl` | `submit` · `approve` |
| Chờ KSNB kiểm tra | Khoản trên N hoặc giao dịch đặc biệt chờ Kiểm soát nội bộ kiểm tra trước | `pre` | `approve` |
| Chờ Giám đốc nhóm | Chờ Giám đốc nhóm của công ty | `dir` | `approve` |
| Chờ Chủ tịch | Chờ Chủ tịch duyệt | `chair` | `approve` |
| Chờ Ngân quỹ chi | Đã duyệt xong, chờ Ngân quỹ chi tiền và ghi số UNC | `pay` | `approve` |
| Đã ghi sổ | Đã chi / thu và đã ghi vào sổ quỹ | `posted` | `approve` (bước cuối) |
| Đã hủy | Chứng từ bị hủy; không mở lại được | `cancelled` | `cancel` · `reject` (chứng từ lập sẵn từ đề nghị, bảng lương) |

### 2.2. Đề nghị mở lại / hủy

```mermaid
stateDiagram-v2
    state "Chờ Chủ tịch" as wait
    state "Đồng ý" as ok
    state "Không đồng ý" as no
    state "Bị bỏ" as drop
    [*] --> wait: Gửi đề nghị mở lại hoặc hủy
    wait --> ok: Chủ tịch đồng ý
    wait --> no: Chủ tịch không đồng ý
    wait --> drop: Chứng từ được ghi sổ hoặc gửi lại trước khi trả lời
    ok --> [*]
    no --> [*]
    drop --> [*]
```

**Ghi chú**

- Gửi được khi chứng từ đang chờ duyệt hoặc đã ghi sổ, và chưa có đề nghị khác đang chờ. Người gửi: người lập, người đã duyệt, người giữ bước hiện tại hoặc Chủ tịch.
- Chọn một trong hai: mở lại (về Nháp để sửa) hoặc hủy. Phải ghi lý do và nguyên nhân sai (R13).
- Chủ tịch tự gửi thì thực hiện ngay, không qua Chờ Chủ tịch.
- Đồng ý: Chủ tịch xác nhận hoặc sửa nguyên nhân, chứng từ về Nháp hoặc Đã hủy ngay (R14).
- Không đồng ý: chứng từ giữ nguyên trạng thái.
- Bị bỏ khi chứng từ đang chờ được duyệt tới ghi sổ, hoặc được gửi lại.
- ⚠ Hiện chứng từ bị trả lại thì đề nghị đang chờ vẫn treo. Chứng từ về Nháp: Chủ tịch đồng ý mở lại sẽ báo lỗi. Chứng từ lập sẵn đã chuyển Đã hủy: Chủ tịch đồng ý mở lại sẽ đưa chứng từ đã hủy về Nháp.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Chủ tịch | Đã gửi loại đề nghị (mở lại / hủy), lý do và nguyên nhân, chờ Chủ tịch | `reopen_requested` = 1 · `reopen_kind` |
| Đồng ý | Chứng từ về Nháp (mở lại) hoặc Đã hủy (hủy) | `approve_reopen` |
| Không đồng ý | Chứng từ giữ nguyên, Chủ tịch ghi lý do | `deny_reopen` |
| Bị bỏ | Đơn hết hiệu lực, không cần trả lời | `reopen_requested` về 0 |

## 3. Input & Output

**Input** – thông tin chung người lập nhập vào chứng từ (trường riêng của từng phân hệ ở bảng Theo loại):

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày chứng từ | Có | Ngày hợp lệ. Nếu thuộc thời gian công ty tạm ngừng kinh doanh thì chỉ lập được các khoản bắt buộc | `doc_date` |
| Loại | Có (trừ Thanh toán đối tác, Thanh toán lương) | Chọn trong danh sách loại của phân hệ | `kind` |
| Tài khoản công ty | Có | Tài khoản ngân hàng hoặc quỹ tiền mặt của công ty, đang dùng (không tạm khóa, không đóng) | `account_id` · `from_account_id` · `to_account_id` |
| Số tiền | Có | Lớn hơn 0. Thanh toán lương tự tính thực lĩnh | `amount` |
| Đối tượng / Đối tác / Nhân viên | Tùy loại | Khi bật đồng bộ danh mục: phải có trong danh mục của phần mềm kế toán và đang dùng | `counterparty` · `partner` · `person` · `employee` |
| Người đề nghị | Khi là khoản chi phải có chứng từ gốc | Người hoặc bộ phận đề xuất khoản chi, không phải người lập. Tạm ứng bỏ trống thì lấy tên nhân viên nhận tạm ứng | `requested_by` |
| Nội dung | Có ở Thanh toán đối tác | – | `description` |
| Hạng mục | Không | Bỏ trống thì tự gán theo loại. Không chọn mới được hạng mục đã ngừng dùng | `category_id` |
| Giao dịch đặc biệt | Không | Bảo lãnh, Bên liên quan, NCC mới, Ngoại tệ – nhập thiết bị, Khác (Chủ tịch duyệt) | `special_type` |
| Số chứng từ | Không | Ngân quỹ ghi số UNC khi chi; nếu ô này trống, số UNC được ghi vào đây | `doc_no` |
| Ghi chú | Không | – | `note` |
| Tệp chứng từ gốc | Khi gửi, với các khoản ở dòng "Tệp gốc bắt buộc" bảng Theo loại | Ảnh, PDF, Excel, Word, XML, TXT, ZIP / RAR / 7Z; mỗi tệp tối đa 10 MB; phân loại: giấy đề nghị, hóa đơn, hợp đồng, bảng kê, chứng từ ngân hàng, khác | `doc_files` |

**Theo loại** – điểm khác nhau giữa năm phân hệ:

| | Thu Chi & Vay nợ | Thanh toán đối tác | Quỹ TM & tạm ứng | Thanh toán lương | Hồ sơ vay |
|---|---|---|---|---|---|
| Mã phân hệ | `cashbook` | `partner_payment` | `cash_fund` | `payroll` | `loan` |
| Dùng cho | Thu, chi trực tiếp trên tài khoản: vay nợ, thu khách hàng, góp vốn, ký quỹ, thuế, BHXH, phí ngân hàng… (11 loại thu, 14 loại chi) | Trả nhà cung cấp, nhà thầu, kể cả tạm ứng / trả trước | Tạm ứng quỹ, tạm ứng nhân viên, tạm ứng lương, chi tiền mặt nhỏ, hoàn ứng, quyết toán, hoàn quỹ về ngân hàng, chuyển nội bộ | Chi lương một kỳ | Mọi thay đổi về khoản vay: hạn mức, hợp đồng / khế ước, gia hạn, lãi suất, tài sản bảo đảm, đối chiếu dư nợ, khai dư nợ đầu kỳ. Không phát sinh tiền |
| Người lập | Kế toán viên có quyền; KTTH lập thay; Kế toán ngân sách chỉ lập 5 loại liên quan vay; người đối chiếu sao kê lập từ dòng sao kê | Kế toán viên có quyền; KTTH lập thay. Thực tế phần lớn do phần mềm lập từ đề nghị hoặc hợp đồng (R6) | Kế toán viên có quyền; KTTH lập thay | Phần mềm lập từ Bảng lương (TIMORI ONE hoặc phần mềm kế toán). Khi chưa đồng bộ danh mục: Nhân sự có quyền lập tay hoặc nhập Excel | Chỉ Kế toán ngân sách |
| Thông tin bắt buộc thêm | Đối tượng với vay, tạm ứng, hoàn ứng (phải là nhân viên). Khoản vay đã duyệt với giải ngân, trả gốc, trả lãi, phí vay; loại phí với phí vay. Hợp đồng với thu tiền khách hàng khi khách đang có hợp đồng bán | Đối tác, nội dung | Tài khoản chi ra / nhận vào theo loại (ví dụ tạm ứng quỹ: ngân hàng → quỹ). Người nhận / nộp với tạm ứng, chi NCC nhỏ, hoàn ứng, quyết toán; công ty với quyết toán | Kỳ lương, nhân viên, công ty hạch toán, lương + phụ cấp, ngày và tài khoản chi trả | Theo loại hồ sơ: mã khoản vay, bên cho vay, ngày đáo hạn, số tiền, kỳ hạn, cách trả gốc; khoản vay đã duyệt với hồ sơ thay đổi |
| Kiểm tra khi lưu / gửi | Giải ngân không vượt số được duyệt (tính cả chứng từ đang chờ); trả gốc không vượt dư nợ còn lại; trả lãi chỉ khi đã giải ngân; tài khoản cùng công ty vay. Hợp đồng phải đã duyệt ký, cùng công ty, đúng bên ký; thu / hoàn tiền khách hàng chỉ gắn hợp đồng bán. Nhận góp vốn: người góp phải có trong danh sách cổ đông của Hồ sơ pháp lý | – | Hai tài khoản không trùng nhau, đúng loại ngân hàng / quỹ. Quyết toán không vượt dư tạm ứng đã ghi sổ của người đó | Thực lĩnh lớn hơn 0. Nhập Excel: tối đa 3.000 dòng, tệp tối đa 5 MB; không trùng công ty – kỳ – nhân viên, có dòng lỗi thì không nhập dòng nào | Mã khoản vay không trùng; đáo hạn sau ngày hiệu lực; lãi suất 0–40%/năm; ngày trả lãi 1–31; hạn mức đúng công ty; ngày chốt dư nợ không sau hôm nay và trước mọi giải ngân / trả gốc đã ghi sổ |
| Tệp gốc bắt buộc | Mọi khoản chi (trừ phí ngân hàng, lập từ sao kê); giải ngân / nhận vay (khế ước); nhận góp vốn (biên bản, nghị quyết). Khoản thu thường không bắt buộc | Luôn bắt buộc; tệp của đề nghị thanh toán hợp đồng được tính | Tạm ứng nhân viên, chi NCC nhỏ, quyết toán. Chuyển tiền giữa tài khoản không bắt buộc | Chỉ bảng lương nhập tay | Luôn bắt buộc |
| Phải lập từ đề nghị (R6) | Tạm ứng NV (chuyển khoản), Tạm ứng lương (chuyển khoản), Chi khác | Mọi khoản, trừ khoản lập từ hợp đồng | Tạm ứng nhân viên, Tạm ứng lương, Chi tiền mặt NCC nhỏ, Quyết toán tạm ứng | – | – |
| Giao dịch đặc biệt tự nhận | Giải ngân, nhận vay cá nhân, nhận góp vốn, cho vay / góp vốn / đầu tư ra ngoài, trả cổ tức | Đối tác là công ty trong Group; lần thanh toán đầu cho nhà cung cấp mới được khai báo theo đề nghị của Quản lý hợp đồng | Chuyển tiền giữa hai pháp nhân | – | – |
| Ngưỡng | N | N; riêng tạm ứng / trả trước dùng ngưỡng riêng | N | Ngưỡng riêng | Không xét ngưỡng |
| Tuyến riêng | Giải ngân: KTTH → (KT trưởng nhóm) → CFO → Chủ tịch. Trả nợ: KTTH → (KT trưởng nhóm) → CFO → (Giám đốc nhóm) → Chủ tịch → Ngân quỹ. Trả trước hạn toàn bộ khế ước: thêm KSNB, bỏ Giám đốc nhóm. Tạm ứng lương từ đề nghị: chỉ Ngân quỹ duyệt chi. Lập từ sao kê: xem SAOKE | – | Tạm ứng lương từ đề nghị: chỉ Ngân quỹ duyệt chi | Bước kiểm tra do KTTH hoặc kế toán viên lương | **Khác hẳn các phân hệ còn lại:** không có bước Ngân quỹ, không thêm bước Kế toán trưởng nhóm. Hạn mức, hợp đồng vay, gia hạn, tài sản bảo đảm: KTTH → CFO → KSNB → Chủ tịch. Đổi lãi suất, đối chiếu dư nợ: KTTH → CFO → Chủ tịch. Khai dư nợ đầu kỳ: KTTH → (KT trưởng nhóm) → CFO → Giám đốc nhóm (chưa có thì Chủ tịch) |
| Kết quả khi ghi sổ | Một bút toán thu hoặc chi trên tài khoản; dư nợ khoản vay tự cập nhật | Một bút toán chi | Hai bút toán với loại chuyển tiền; quyết toán không có bút toán, chỉ giảm dư tạm ứng | Một bút toán chi bằng tổng thực lĩnh; mỗi bước báo về phần mềm kế toán | Không có bút toán; sổ khoản vay được cập nhật, mở lại thì hoàn lại |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Tuyến duyệt và ghi chú lý do | Khi gửi | Ghi trên chứng từ; người lập xem được ai đang và sẽ giữ từng bước | `route` · `route_note` |
| Thông báo chờ duyệt | Khi gửi và mỗi khi sang bước mới | Mọi người đang có quyền giữ bước đó (email / Zalo) | `_notify_doc()` |
| Thông báo bị trả lại / đã ghi sổ | Khi trả lại; khi ghi sổ (kèm số UNC) | Người lập | `_notify_doc()` |
| Bút toán sổ quỹ | Khi ghi sổ; xóa khi mở lại hoặc hủy | Sổ quỹ chi tiết, số dư tài khoản, dashboard | `ledger_entries` |
| Chứng từ nháp ở phần mềm kế toán | Vài phút sau khi ghi sổ | Phần mềm kế toán tự lấy về, lập phiếu thu / chi hoặc báo có / báo nợ nháp; một số loại được tự ghi sổ | `fundsync.mjs` |
| Thông báo đề nghị mở lại / hủy | Khi có đề nghị | Chủ tịch | `_notify_reopen()` |
| Lịch sử | Mỗi thao tác, kể cả đính kèm tệp, nhắc duyệt, chọn tài khoản | Trên chứng từ | `doc_events` |
| Bản ghi lần gửi và nguyên nhân sai | Mỗi lần gửi; mỗi đề nghị mở lại / hủy | Dùng cho đánh giá hiệu quả, điểm lỗi | `perfeng.snapshot()` · `correction_causes` |


## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Người lập không được tự duyệt hoặc tự trả lại chứng từ của mình.
- **R2** Mỗi người chỉ được duyệt một bước trên cùng một chứng từ.
- **R3** Chỉ người có quyền ở bước hiện tại, trong phạm vi công ty được giao, mới được duyệt hoặc trả lại.
- **R4** Tuyến duyệt được lập lại mỗi lần gửi và giữ nguyên cho đến khi chứng từ duyệt xong.
- **R5** Ngưỡng N là mức tiền mà khoản vượt quá phải qua KSNB và Chủ tịch.
  - Khai báo theo nhóm công ty, mặc định 200 triệu đồng. Áp dụng cho cả khoản thu và khoản chi, theo nhóm công ty của chứng từ.
  - Lương và tạm ứng / trả trước cho đối tác dùng ngưỡng riêng thay cho N, mặc định 200 triệu đồng.
- **R6** Các khoản ở dòng "Phải lập từ đề nghị" (bảng Theo loại) phải đi từ Đề nghị tạm ứng / thanh toán hoặc từ hợp đồng. Lập tay thì không gửi được; phần mềm hiện nút mở Đề nghị tạm ứng / thanh toán. ⚠ Hiện hướng dẫn ở Thanh toán lương vẫn ghi "BHXH / thuế khấu trừ khi nộp Nhà nước → lập ở Thanh toán đối tác", trong khi mọi Thanh toán đối tác lập tay đều bị chặn khi gửi.
- **R7** Chứng từ thuộc diện bắt buộc chứng từ gốc (tệp đính kèm làm căn cứ):
  - Chưa có tệp thì không gửi được; phần mềm nói rõ cần loại tệp nào.
  - Đang duyệt mà thiếu tệp thì không bước nào duyệt được.
- **R8** Khoản chi thuộc diện bắt buộc chứng từ gốc phải ghi Người đề nghị mới gửi được.
- **R9** Ngân quỹ phải ghi số UNC (ủy nhiệm chi) hoặc mã giao dịch ngân hàng khi xác nhận đã chi. Số UNC dùng để khớp sao kê.
- **R10** Chứng từ chỉ được ghi sổ khi vẫn hợp lệ và không làm tài khoản bị âm ở ngày chứng từ hay bất kỳ ngày nào sau đó. Bị âm thì phần mềm chặn và cho biết số thiếu, trừ khi có thấu chi được duyệt đủ số thiếu (QUYAM).
- **R11** Bút toán chỉ được tạo khi ghi sổ; trả lại chứng từ không ảnh hưởng sổ quỹ.
- **R12** Trả lại, không đồng ý mở lại / hủy phải ghi lý do.
- **R13** Chứng từ đã gửi chỉ sửa hoặc hủy được qua đề nghị mở lại / hủy (xem 2.2), có lý do và nguyên nhân sai.
  - Nguyên nhân "Lập trùng" phải có chứng từ cùng loại, cùng đối tượng, cùng số tiền còn hiệu lực.
  - Nguyên nhân "Do bên ngoài" hoặc "Thay đổi nghiệp vụ" phải ghi bằng chứng.
- **R14** Mở lại xóa bút toán, xóa các dấu duyệt và dấu hậu kiểm, đưa chứng từ về Nháp. Hủy xóa bút toán và không mở lại được.
- **R15** Sau khi gửi, tệp đính kèm không xóa được; người lập và người giữ bước hiện tại vẫn bổ sung được cho đến khi ghi sổ.
- **R16** Chứng từ phần mềm lập sẵn đi vào cùng luồng duyệt:
  - Đề nghị tạm ứng / thanh toán duyệt xong → chứng từ ở Thu Chi, Quỹ TM hoặc Thanh toán đối tác.
  - Đề nghị thanh toán hợp đồng → chứng từ Thanh toán đối tác. Tiền thu, tiền cọc theo hợp đồng được theo dõi trên hợp đồng.
  - Bảng lương đã kiểm tra → chứng từ Thanh toán lương; kết quả từng bước được báo lại.
  - Dòng sao kê ngân hàng → chứng từ Thu Chi (SAOKE).
- **R17** Phiếu Thu tiền khách hàng ghi sổ xong được tính ngay vào tiền đã thu ở Xuất hóa đơn & thu tiền.
- **R18** Mỗi chứng từ chờ duyệt được nhắc tối đa 1 lần trong 4 giờ.
- **R19** Danh sách hiện 200 chứng từ mỗi trang.

**Edge case**

*Khi lập và gửi*

- **E1** Đối tượng chưa có trong danh mục của phần mềm kế toán (khi bật đồng bộ) → phần mềm chặn và gợi ý các tên gần giống.
- **E2** Công ty đang tạm ngừng kinh doanh → chỉ lập được các khoản bắt buộc (trả gốc, lãi vay, phí ngân hàng, nộp thuế, BHXH, thu hồi công nợ…) và bảng lương; mỗi khoản thêm bước Chủ tịch duyệt.
- **E3** Hạng mục đã ngừng dùng → không chọn mới được khi Nháp; chứng từ đã gửi không bị ảnh hưởng.
- **E4** Giải ngân vượt số tiền vay được duyệt, hoặc trả gốc vượt dư nợ còn lại (tính cả chứng từ đang chờ duyệt) → phần mềm chặn và cho biết số còn được giải ngân / dư nợ còn lại.
- **E5** Thu tiền khách hàng đang có hợp đồng bán còn thực hiện mà không chọn hợp đồng → phần mềm chặn và nêu hợp đồng cần chọn.
- **E6** Nhập bảng lương từ Excel có dòng lỗi hoặc trùng kỳ lương → phần mềm báo từng dòng và không nhập dòng nào.

*Khi duyệt và ghi sổ*

- **E7** Chứng từ lập sẵn từ đề nghị chưa có ai chọn tài khoản chi → ở bước của kế toán hoặc Ngân quỹ, người duyệt phải chọn một tài khoản của công ty còn đủ tiền. Không tài khoản nào đủ tiền thì bị chặn, chờ tiền về hoặc trả lại.
- **E8** Hai người cùng bấm duyệt một bước một lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện cả hai lần đều được ghi nhận; ở bước cuối, ghi sổ và thông báo có thể chạy hai lần.
- **E9** Khoản có bước Chủ tịch (trên N hoặc đặc biệt) → chứng từ được đánh dấu "Trên ngưỡng N / đặc biệt"; người duyệt phải nhập lại mật khẩu. ⚠ Hiện chỉ màn hình hỏi mật khẩu; duyệt hàng loạt thì không cần mật khẩu.
- **E10** Chứng từ có cảnh báo đỏ về hóa đơn / người bán (theo phần mềm kế toán) → người duyệt phải ghi lý do vẫn duyệt, ít nhất 10 ký tự. Bước Ngân quỹ chi không áp dụng.
- **E11** Đến bước cuối mà chứng từ không còn hợp lệ (ví dụ tài khoản vừa bị khóa) → không ghi sổ được; phần mềm hướng dẫn trả lại hoặc đề nghị mở lại.
- **E12** Sau khi gửi, người giữ một bước bị khóa tài khoản hoặc rời công ty → tuyến không tự đổi; chứng từ nằm chờ đến khi có người mới cùng vai trò, hoặc Chủ tịch mở lại. Chứng từ chưa gửi thì tuyến tự tính lại khi gửi (R4).
- **E13** Trả lại chứng từ lập sẵn:
  - Từ đề nghị → chứng từ bị hủy, đề nghị về Bị trả lại để người đề nghị sửa (PAYREQ-R9).
  - Từ bảng lương → chứng từ bị hủy, HCNS sửa bảng lương và gửi lại.

*Sau khi ghi sổ*

- **E14** Mở lại hoặc hủy chứng từ mà phần mềm kế toán đã lấy về → lần đồng bộ sau, phần mềm kế toán đánh dấu chứng từ "không còn ở trạng thái đã ghi sổ" để kế toán xem xét hủy nháp, hoặc kiểm tra nếu bên kế toán đã ghi sổ.
- **E15** Mở lại hoặc hủy chứng từ đã khớp sao kê → lần đối chiếu sau tự bỏ khớp, dòng sao kê về Chưa khớp (xem SAOKE mục 2).
- **E16** Người lập sửa chứng từ đã gửi → bị chặn. ⚠ Hiện thông báo vẫn ghi "cần Quản trị hệ thống mở lại", trong khi chỉ Chủ tịch được mở lại.

*Danh sách và tệp*

- **E17** Có hơn 1.000 chứng từ đang chờ trong một phân hệ → mục Chờ tôi duyệt vẫn phải hiện đủ chứng từ đến lượt người dùng. ⚠ Hiện chỉ xét 1.000 chứng từ cũ nhất mỗi phân hệ, chứng từ mới hơn có thể không hiện.
- **E18** Tệp giả dạng (ví dụ tệp .exe đổi đuôi thành .pdf) → phải bị từ chối. ⚠ Hiện chưa phát hiện được.

## 5. Phân quyền

Mỗi vai trò làm được những việc sau; ngoài vai trò có phạm vi toàn tập đoàn, người dùng chỉ thấy chứng từ của công ty được giao.

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Lập, sửa, xóa, gửi chứng từ ở phân hệ được giao quyền lập (Nháp). Tiếp nhận chứng từ lập sẵn từ đề nghị / hợp đồng ở bước Kế toán viên. Xem chứng từ của phân hệ mình | `staff` · `<phân hệ>.create` |
| Kế toán viên lương | Duyệt bước kiểm tra của Thanh toán lương thay KTTH | `payroll.approve` |
| KTTH | Kiểm tra hồ sơ ở bước KTTH; lập thay hoặc nhận xử lý thay chứng từ Nháp của kế toán viên vắng (Thu Chi, Thanh toán đối tác, Quỹ TM); tiếp nhận thay Kế toán viên; chọn tài khoản chi; bổ sung tệp | `chief_accountant` |
| Kế toán trưởng nhóm | Duyệt bước Kế toán trưởng; với tuyến cũ chưa có bước này, kiểm soát thay CFO ở khoản đến N | `group_chief` |
| CFO | Duyệt bước CFO ở mọi công ty | `cfo` |
| Kiểm soát nội bộ | Kiểm tra trước khoản trên N / đặc biệt; hậu kiểm chứng từ đã ghi sổ; xem tất cả | `auditor` |
| Giám đốc nhóm | Duyệt bước Giám đốc nhóm của công ty mình | `director` |
| Chủ tịch | Duyệt bước Chủ tịch; đồng ý hoặc không đồng ý mở lại / hủy; tự mở lại / hủy; xem tất cả | `chairman` |
| Ngân quỹ | Chi tiền và xác nhận số UNC ở bước Ngân quỹ chi; chọn tài khoản chi; xem tất cả | `treasury` |
| Kế toán ngân sách | Lập Hồ sơ vay; ở Thu Chi & Vay nợ chỉ lập và xem 5 loại liên quan vay; không duyệt | `budget` |
| Hành chính nhân sự | Chỉ xem Thanh toán lương của công ty mình; lập tay khi có quyền và chưa đồng bộ danh mục | `hr` · `hr_head` |
| Người lập, người đã duyệt, người giữ bước | Đề nghị mở lại / hủy chứng từ đang chờ hoặc đã ghi sổ | – |
| Người khác trong tuyến | Chỉ xem chứng từ đang hiện trên Theo dõi luồng duyệt | – |
| Quản trị hệ thống, Nhân viên, tài khoản chỉ dùng hợp đồng | Không xem được chứng từ | `admin` · `employee` · `contract_mgr` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** | |
| ├ Thu Chi & Vay nợ | Lập, sửa, gửi, duyệt, trả lại, đề nghị mở lại / hủy |
| ├ Thanh toán đối tác | Lập, sửa, gửi, duyệt, trả lại, đề nghị mở lại / hủy |
| ├ Quỹ TM & tạm ứng | Lập, sửa, gửi, duyệt, trả lại, đề nghị mở lại / hủy |
| ├ Thanh toán lương | Lập, nhập Excel, duyệt, trả lại, xem |
| ├ Mỗi phân hệ trên › tab Đề nghị mở lại | Đồng ý, không đồng ý mở lại / hủy |
| ├ Mỗi phân hệ trên › tab Chờ hậu kiểm | Hậu kiểm |
| └ Chứng từ chờ tôi xử lý | Duyệt, trả lại, chi và ghi số UNC |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập chứng từ | Kế toán viên | Được giao công ty VHS; có quyền lập ở phân hệ cần thử (Thu Chi & Vay nợ, Thanh toán đối tác, Quỹ TM & tạm ứng, Thanh toán lương) | test.ketoan |
| KTTH kiểm tra, lập thay, tiếp nhận thay | KTTH – Phụ trách kế toán | Được giao công ty VHS | test.ktth |
| Kế toán trưởng nhóm | Kế toán trưởng nhóm | Được giao công ty VHS | test.kttruong |
| CFO | Giám đốc tài chính (CFO) | Duyệt ở mọi công ty | test.cfo |
| KSNB kiểm tra trước, hậu kiểm | Kiểm soát nội bộ | – | test.ksnb |
| Giám đốc nhóm | Giám đốc khối | Được giao công ty VHS | test.giamdoc |
| Chủ tịch (khoản trên N, giao dịch đặc biệt, quyết định mở lại / hủy) | Chủ tịch | Màn hình hỏi lại mật khẩu khi duyệt khoản trên N | test.chutich |
| Ngân quỹ chi, ghi số UNC | Ngân quỹ – Thanh toán | – | test.nganquy |
| Người lập chứng từ vay, Hồ sơ vay | Kế toán ngân sách – vay vốn | Được giao công ty VHS | test.ktngansach |
| Người chỉ xem Thanh toán lương | Nhân viên HCNS | Được giao công ty VHS | test.hcns |
| Kế toán kiểm tra chứng từ nháp ở phần mềm Kế toán | Kế toán viên ở phần mềm Kế toán | Công ty VHS | test.ketoan |
| Người không được xem chứng từ | Quản trị hệ thống, Nhân viên | – | test.it, test.nhanvien |
| Người lập ở công ty thiếu Kế toán trưởng nhóm hoặc Giám đốc nhóm (tuyến rút gọn) | Kế toán viên, KTTH | Công ty không có Kế toán trưởng nhóm, hoặc không có Giám đốc nhóm | test.ketoan.mpn (lập), test.ktth.mpn (KTTH) – công ty MPN không có Kế toán trưởng nhóm và chưa giao Giám đốc |

**Kịch bản thử nhanh:**

1. **Chuẩn bị:** nhóm GROUP VHS chưa khai ngưỡng N nên dùng mức mặc định 200 triệu đồng (xem ở Hệ thống › Dữ liệu khai báo › tab Nhóm công ty). Tài khoản VP-VHS-358 hiện chỉ còn khoảng 1,7 triệu đồng, nên khoản chi thử phải nhỏ hơn số dư này, nếu không Ngân quỹ sẽ bị chặn (xem tài liệu Thấu chi & xóa quỹ âm). Chuẩn bị một tệp PDF bất kỳ làm chứng từ gốc.
2. **Dưới N:** đăng nhập test.ketoan → Nghiệp vụ › Thu Chi & Vay nợ → lập chứng từ loại "Nộp thuế, phí, lệ phí", tài khoản VP-VHS-358, 500.000 đồng, ghi Người đề nghị, đính kèm tệp PDF → Gửi duyệt. Mong đợi: Chờ KTTH kiểm tra, tuyến hiện KTTH → Kế toán trưởng nhóm → CFO → Giám đốc nhóm → Ngân quỹ. Thử gửi khi chưa đính kèm tệp → bị chặn.
3. Lần lượt test.ktth, test.kttruong, test.cfo, test.giamdoc vào Nghiệp vụ › Chứng từ chờ tôi xử lý → Duyệt (thử test.ktth bấm Trả lại mà không ghi lý do → bị chặn). Sau đó test.nganquy ghi một số UNC bất kỳ → xác nhận đã chi. Mong đợi: Đã ghi sổ, số dư VP-VHS-358 giảm 500.000 đồng, test.ketoan nhận thông báo; test.ksnb thấy chứng từ ở tab Chờ hậu kiểm và bấm Đã hậu kiểm được.
4. **Trên N:** test.ketoan lập chứng từ loại "Thu khác", tài khoản VP-VHS-358, 250.000.000 đồng → Gửi duyệt. Mong đợi: nhãn "Trên ngưỡng N / đặc biệt", tuyến KTTH → Kế toán trưởng nhóm → CFO → KSNB → Giám đốc nhóm → Chủ tịch, không có bước Ngân quỹ.
5. Lần lượt test.ktth, test.kttruong, test.cfo, test.ksnb, test.giamdoc, test.chutich duyệt; test.chutich nhập lại mật khẩu `Test@2026` khi được hỏi. Mong đợi: Đã ghi sổ ngay sau bước Chủ tịch.
6. **Hủy:** test.ketoan mở khoản thu ở bước 4 → Đề nghị hủy, ghi lý do và nguyên nhân → test.chutich vào Thu Chi & Vay nợ › tab Đề nghị mở lại → đồng ý hủy. Mong đợi: Đã hủy, bút toán bị xóa, số dư tài khoản trở lại như trước bước 4.
