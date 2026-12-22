# Chứng từ thu chi `CHUNGTU`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Mô hình Tài chính – Kế toán TIMORI GROUP (v06) và các quyết định của Chủ tịch ghi trong mã nguồn; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/workflow.py`, `app/modules/*.py`, `app/permissions.py`, `app/services/docfiles.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Mọi khoản tiền vào, tiền ra trên tài khoản ngân hàng và quỹ tiền mặt của các công ty trong Group đều đi qua một chứng từ trên TIMORI ONE. Kế toán lập chứng từ (hoặc phần mềm tự lập từ đề nghị, hợp đồng, bảng lương, sao kê), chứng từ đi qua các cấp duyệt theo số tiền và tính chất khoản, Ngân quỹ chi tiền và phần mềm ghi sổ quỹ. Sau đó Kiểm soát nội bộ hậu kiểm; chứng từ sai chỉ sửa hoặc hủy được khi Chủ tịch đồng ý. Chứng từ đã ghi sổ được phần mềm kế toán lấy về để hạch toán. Năm phân hệ dùng chung luồng này: Thu Chi & Vay nợ, Thanh toán đối tác, Quỹ TM & tạm ứng, Thanh toán lương và Hồ sơ vay.

**Yêu cầu kỹ thuật:** Mỗi tệp đính kèm không quá 10 MB. Nhập bảng lương từ Excel tối đa 3.000 dòng, tệp tối đa 5 MB. Ngưỡng N khai báo theo từng nhóm công ty, mặc định 200 triệu đồng; ngưỡng riêng cho lương và tạm ứng / trả trước đối tác mặc định 200 triệu đồng. Mỗi trang danh sách hiện 200 chứng từ. Mỗi chứng từ chờ duyệt được nhắc tối đa 1 lần trong 4 giờ. Chưa có số liệu về khối lượng chứng từ.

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
    B -- "Duyệt xong, có tiền ra" --> C["Ngân quỹ chi, ghi số UNC"]
    B -- "Duyệt xong, không có tiền ra" --> H
    C --> H["KSNB hậu kiểm"]
    H --> F(["Kết thúc"])
    H -- "Phát hiện sai" --> R["Người liên quan đề nghị mở lại / hủy"]
    R --> G{"Chủ tịch duyệt"}
    G -- "Đồng ý mở lại" --> A
    G -- "Đồng ý hủy / Không đồng ý" --> F
```

Kế toán viên lập chứng từ ở một trong năm phân hệ, đính kèm chứng từ gốc rồi gửi đi duyệt. Khi gửi, phần mềm lập tuyến duyệt cho riêng chứng từ đó (bảng dưới). Chứng từ lần lượt qua từng bước; người giữ bước có thể đồng ý hoặc trả lại cho người lập sửa. Với khoản có tiền ra, bước cuối là Ngân quỹ chi tiền trên ngân hàng hoặc quỹ và ghi số UNC; khi Ngân quỹ xác nhận, phần mềm ghi sổ. Khoản không có tiền ra được ghi sổ ngay khi bước duyệt cuối đồng ý. Sau khi ghi sổ, Kiểm soát nội bộ hậu kiểm. Nếu phát hiện sai, người lập, người đã duyệt hoặc người đang giữ bước đề nghị mở lại hoặc hủy; chỉ Chủ tịch quyết định.

Nhiều chứng từ không do kế toán lập tay mà được phần mềm lập sẵn: từ Đề nghị tạm ứng / thanh toán, từ đề nghị thanh toán hợp đồng, từ bảng lương, từ dòng sao kê ngân hàng. Các chứng từ này đi vào cùng luồng duyệt.

**Tuyến duyệt**

Tuyến duyệt phụ thuộc vào số tiền so với ngưỡng N, tính chất khoản và tổ chức của công ty. Các tuyến cơ bản:

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Khoản chi đến N | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → Giám đốc nhóm → Ngân quỹ chi | `chk → ktt → ctl → dir → pay` |
| Khoản chi trên N | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → KSNB kiểm tra trước → Giám đốc nhóm → Chủ tịch → Ngân quỹ chi | `chk → ktt → ctl → pre → dir → chair → pay` |
| Giao dịch đặc biệt (xem bảng Theo loại) | KTTH kiểm tra → Kế toán trưởng nhóm → CFO → KSNB kiểm tra trước → Chủ tịch → Ngân quỹ chi nếu có tiền ra. Giám đốc nhóm không duyệt | `chk → ktt → ctl → pre → chair (→ pay)` |
| Khoản thu đến N / trên N | Như khoản chi cùng mức, không có bước Ngân quỹ chi | `chk → ktt → ctl → dir` · `… → pre → dir → chair` |
| Không phát sinh tiền (Quyết toán tạm ứng) | KTTH kiểm tra → Kế toán trưởng nhóm | `chk → ktt` |

Tuyến cơ bản được điều chỉnh như sau:

| Điều kiện | Điều chỉnh | Mã |
|---|---|---|
| Công ty chưa có Kế toán trưởng nhóm | Bỏ bước Kế toán trưởng nhóm | `ktt` |
| Công ty chưa có tài khoản Giám đốc nhóm | Chủ tịch duyệt thay ở bước Giám đốc nhóm (khoản đến N) hoặc bỏ bước Giám đốc nhóm (khoản trên N) | `dir → chair` |
| KTTH là người lập (lập thay kế toán viên vắng) | Bỏ bước KTTH kiểm tra; Kế toán trưởng nhóm kiểm tra đầu tiên, chưa có thì CFO | `is_proxy()` |
| Chứng từ lập sẵn từ đề nghị hoặc hợp đồng, công ty có Kế toán viên | Thêm bước Kế toán viên tiếp nhận trước KTTH. Nếu chính Kế toán viên lập đề nghị thì không thêm | `ktv` |
| KTTH tiếp nhận thay ở bước Kế toán viên | Bỏ luôn bước KTTH kiểm tra | `ktv` |
| Ngày chứng từ thuộc thời gian công ty tạm ngừng kinh doanh | Thêm bước Chủ tịch (trước Ngân quỹ chi) nếu tuyến chưa có | `suspension.route_note()` |

- Lương và tạm ứng / trả trước cho đối tác dùng ngưỡng riêng thay cho N.
- Thu Chi & Vay nợ và Hồ sơ vay có các tuyến riêng cho khoản vay; xem bảng Theo loại.
- Khoản qua bước Chủ tịch được đánh dấu "Trên ngưỡng N / đặc biệt"; người duyệt phải nhập lại mật khẩu khi duyệt (xem E13).

## 2. Sơ đồ trạng thái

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

Sơ đồ thể hiện tuyến thường gặp của khoản đến N. Trạng thái chờ của chứng từ chính là bước đang chờ trong tuyến, nên chứng từ có thể đi qua các trạng thái Chờ Kế toán viên, Chờ Kế toán trưởng, Chờ KSNB, Chờ Chủ tịch tùy tuyến. Ở mọi trạng thái chờ, người giữ bước có thể trả lại về Nháp. Chứng từ đang chờ cũng có thể được mở lại về Nháp hoặc hủy khi Chủ tịch đồng ý. Chứng từ lập sẵn từ đề nghị hoặc từ bảng lương, khi bị trả lại, chuyển thẳng sang Đã hủy (xem E20). Hậu kiểm và đề nghị mở lại / hủy là dấu đánh trên chứng từ, không phải trạng thái riêng.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | Người lập đang soạn, hoặc chứng từ bị trả lại, hoặc đã được mở lại | `draft` |
| Chờ Kế toán viên tiếp nhận | Chứng từ lập sẵn từ đề nghị / hợp đồng chờ kế toán viên kiểm tra hồ sơ | `ktv` |
| Chờ KTTH kiểm tra | Chờ KTTH (hoặc kế toán viên lương với bảng lương) kiểm tra hồ sơ | `chk` |
| Chờ Kế toán trưởng duyệt | Chờ Kế toán trưởng nhóm phụ trách công ty | `ktt` |
| Chờ CFO duyệt | Chờ Giám đốc tài chính | `ctl` |
| Chờ KSNB kiểm tra | Khoản trên N hoặc giao dịch đặc biệt chờ Kiểm soát nội bộ kiểm tra trước | `pre` |
| Chờ Giám đốc nhóm | Chờ Giám đốc nhóm của công ty | `dir` |
| Chờ Chủ tịch | Chờ Chủ tịch duyệt | `chair` |
| Chờ Ngân quỹ chi | Đã duyệt xong, chờ Ngân quỹ chi tiền và ghi số UNC | `pay` |
| Đã ghi sổ | Đã chi / thu và đã ghi vào sổ quỹ | `posted` |
| Đã hủy | Chứng từ bị hủy; không mở lại được | `cancelled` |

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
| Người lập | Kế toán viên có quyền; KTTH lập thay; Kế toán ngân sách chỉ lập 5 loại liên quan vay; người đối chiếu sao kê lập từ dòng sao kê | Kế toán viên có quyền; KTTH lập thay. Thực tế phần lớn do phần mềm lập từ đề nghị hoặc hợp đồng (R16) | Kế toán viên có quyền; KTTH lập thay | Phần mềm lập từ Bảng lương (TIMORI ONE hoặc phần mềm kế toán). Khi chưa đồng bộ danh mục: Nhân sự có quyền lập tay hoặc nhập Excel | Chỉ Kế toán ngân sách |
| Thông tin bắt buộc thêm | Đối tượng với vay, tạm ứng, hoàn ứng (phải là nhân viên). Khoản vay đã duyệt với giải ngân, trả gốc, trả lãi, phí vay; loại phí với phí vay. Hợp đồng với thu tiền khách hàng khi khách đang có hợp đồng bán | Đối tác, nội dung | Tài khoản chi ra / nhận vào theo loại (ví dụ tạm ứng quỹ: ngân hàng → quỹ). Người nhận / nộp với tạm ứng, chi NCC nhỏ, hoàn ứng, quyết toán; công ty với quyết toán | Kỳ lương, nhân viên, công ty hạch toán, lương + phụ cấp, ngày và tài khoản chi trả | Theo loại hồ sơ: mã khoản vay, bên cho vay, ngày đáo hạn, số tiền, kỳ hạn, cách trả gốc; khoản vay đã duyệt với hồ sơ thay đổi |
| Kiểm tra khi lưu / gửi | Giải ngân không vượt số được duyệt (tính cả chứng từ đang chờ); trả gốc không vượt dư nợ còn lại; trả lãi chỉ khi đã giải ngân; tài khoản cùng công ty vay. Hợp đồng phải đã duyệt ký, cùng công ty, đúng bên ký; thu / hoàn tiền khách hàng chỉ gắn hợp đồng bán. Nhận góp vốn: người góp phải có trong danh sách cổ đông của Hồ sơ pháp lý | – | Hai tài khoản không trùng nhau, đúng loại ngân hàng / quỹ. Quyết toán không vượt dư tạm ứng đã ghi sổ của người đó | Thực lĩnh lớn hơn 0. Nhập Excel: không trùng công ty – kỳ – nhân viên, có dòng lỗi thì không nhập dòng nào | Mã khoản vay không trùng; đáo hạn sau ngày hiệu lực; lãi suất 0–40%/năm; ngày trả lãi 1–31; hạn mức đúng công ty; ngày chốt dư nợ không sau hôm nay và trước mọi giải ngân / trả gốc đã ghi sổ |
| Tệp gốc bắt buộc | Mọi khoản chi (trừ phí ngân hàng, lập từ sao kê); giải ngân / nhận vay (khế ước); nhận góp vốn (biên bản, nghị quyết). Khoản thu thường không bắt buộc | Luôn bắt buộc; tệp của đề nghị thanh toán hợp đồng được tính | Tạm ứng nhân viên, chi NCC nhỏ, quyết toán. Chuyển tiền giữa tài khoản không bắt buộc | Chỉ bảng lương nhập tay | Luôn bắt buộc |
| Phải lập từ đề nghị (R16) | Tạm ứng NV (chuyển khoản), Tạm ứng lương (chuyển khoản), Chi khác | Mọi khoản, trừ khoản lập từ hợp đồng | Tạm ứng nhân viên, Tạm ứng lương, Chi tiền mặt NCC nhỏ, Quyết toán tạm ứng | – | – |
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

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Người lập không được tự duyệt hoặc tự trả lại chứng từ của mình.
- **R2** Mỗi người chỉ được duyệt một bước trên cùng một chứng từ.
- **R3** Chỉ người có quyền ở bước hiện tại, trong phạm vi công ty được giao, mới được duyệt hoặc trả lại.
- **R4** Chỉ người lập được sửa, xóa và gửi chứng từ, và chỉ khi chứng từ ở trạng thái Nháp.
- **R5** Tuyến duyệt được lập lại mỗi lần gửi và giữ nguyên cho đến khi chứng từ duyệt xong.
- **R6** Ngưỡng N áp dụng cho cả khoản thu và khoản chi, theo nhóm công ty của chứng từ.
- **R7** Chứng từ thuộc diện bắt buộc chứng từ gốc không gửi được khi chưa có tệp, và đang duyệt mà thiếu tệp thì không bước nào duyệt được.
- **R8** Khoản chi thuộc diện bắt buộc chứng từ gốc phải ghi Người đề nghị.
- **R9** Ngân quỹ phải ghi số UNC hoặc mã giao dịch ngân hàng khi xác nhận đã chi.
- **R10** Chứng từ chỉ được ghi sổ khi vẫn hợp lệ và không làm tài khoản bị âm ở ngày chứng từ hay bất kỳ ngày nào sau đó, trừ khi có thấu chi được duyệt đủ số thiếu (QUYAM).
- **R11** Bút toán chỉ được tạo khi ghi sổ; trả lại chứng từ không ảnh hưởng sổ quỹ.
- **R12** Chứng từ đã gửi chỉ sửa hoặc hủy được qua đề nghị mở lại / hủy có lý do và nguyên nhân, và chỉ Chủ tịch được đồng ý. Chủ tịch tự đề nghị thì thực hiện ngay.
- **R13** Mở lại xóa bút toán, xóa các dấu duyệt và dấu hậu kiểm, đưa chứng từ về Nháp. Hủy xóa bút toán và không mở lại được.
- **R14** Chỉ Kiểm soát nội bộ được hậu kiểm, và chỉ với chứng từ đã ghi sổ.
- **R15** Sau khi gửi, tệp đính kèm không xóa được; người lập và người giữ bước hiện tại vẫn bổ sung được cho đến khi ghi sổ.
- **R16** Các khoản ở dòng "Phải lập từ đề nghị" (bảng Theo loại) phải đi từ Đề nghị tạm ứng / thanh toán hoặc từ hợp đồng; lập tay sẽ không gửi được.
- **R17** Trả lại, không đồng ý mở lại / hủy phải ghi lý do.
- **R18** Mọi thao tác trên chứng từ đều được ghi vào lịch sử.
- **R19** Quản trị hệ thống không xem, không lập, không duyệt chứng từ.

**Edge case**

*Khi lập và gửi*

- **E1** Kế toán lập tay một khoản thuộc diện phải lập từ đề nghị → phần mềm chặn khi gửi và hiện nút mở Đề nghị tạm ứng / thanh toán (R16). ⚠ Hiện hướng dẫn ở Thanh toán lương vẫn ghi "BHXH / thuế khấu trừ khi nộp Nhà nước → lập ở Thanh toán đối tác", trong khi mọi Thanh toán đối tác lập tay đều bị chặn khi gửi.
- **E2** Gửi khi chưa có tệp chứng từ gốc → phần mềm chặn và nói rõ cần loại tệp nào; chứng từ đang duyệt mà thiếu tệp thì nút Duyệt bị ẩn và phần mềm cũng chặn nếu gọi thẳng (R7).
- **E3** Khoản chi chưa ghi Người đề nghị → phần mềm chặn khi gửi (R8).
- **E4** Đối tượng chưa có trong danh mục của phần mềm kế toán (khi bật đồng bộ) → phần mềm chặn và gợi ý các tên gần giống.
- **E5** Công ty đang tạm ngừng kinh doanh → chỉ lập được các khoản bắt buộc (trả gốc, lãi vay, phí ngân hàng, nộp thuế, BHXH, thu hồi công nợ…) và bảng lương; mỗi khoản thêm bước Chủ tịch duyệt.
- **E6** Hạng mục đã ngừng dùng → không chọn mới được khi Nháp; chứng từ đã gửi không bị ảnh hưởng.
- **E7** Giải ngân vượt số tiền vay được duyệt, hoặc trả gốc vượt dư nợ còn lại (tính cả chứng từ đang chờ duyệt) → phần mềm chặn và cho biết số còn được giải ngân / dư nợ còn lại.
- **E8** Thu tiền khách hàng đang có hợp đồng bán còn thực hiện mà không chọn hợp đồng → phần mềm chặn và nêu hợp đồng cần chọn.
- **E9** Nhập bảng lương từ Excel có dòng lỗi hoặc trùng kỳ lương → phần mềm báo từng dòng và không nhập dòng nào.

*Khi duyệt và ghi sổ*

- **E10** Trả lại mà không ghi lý do → phần mềm chặn (R17).
- **E11** Chứng từ lập sẵn từ đề nghị chưa có ai chọn tài khoản chi → ở bước của kế toán hoặc Ngân quỹ, người duyệt phải chọn một tài khoản của công ty còn đủ tiền; không tài khoản nào đủ tiền thì phần mềm chặn, chờ tiền về hoặc trả lại.
- **E12** Hai người cùng bấm duyệt một bước một lúc → chỉ lần bấm đầu có hiệu lực. ⚠ Hiện phần mềm không khóa chứng từ khi duyệt, nên cả hai lần đều được ghi nhận; ở bước cuối, việc ghi sổ, thông báo và các xử lý sau ghi sổ có thể chạy hai lần.
- **E13** Duyệt khoản có bước Chủ tịch (trên N hoặc đặc biệt) → người duyệt phải nhập lại mật khẩu. ⚠ Hiện chỉ màn hình hỏi mật khẩu; máy chủ không kiểm tra, nên duyệt hàng loạt hoặc gọi thẳng vào phần mềm thì không cần mật khẩu.
- **E14** Chứng từ có cảnh báo đỏ về hóa đơn / người bán (theo phần mềm kế toán) → người duyệt phải ghi lý do vẫn duyệt, ít nhất 10 ký tự; bước Ngân quỹ chi không áp dụng.
- **E15** Ghi sổ làm tài khoản bị âm → phần mềm chặn và cho biết số thiếu; muốn chi phải có thấu chi được duyệt (R10, QUYAM).
- **E16** Đến bước cuối mà chứng từ không còn hợp lệ (ví dụ tài khoản vừa bị khóa) → phần mềm chặn ghi sổ, hướng dẫn trả lại hoặc đề nghị mở lại.
- **E17** Sau khi gửi, người giữ một bước của tuyến bị khóa tài khoản hoặc rời công ty → tuyến không tự đổi; chứng từ nằm chờ cho đến khi có người mới cùng vai trò, hoặc Chủ tịch mở lại. Chứng từ chưa gửi thì tuyến tự tính lại khi gửi (R5).
- **E18** Trả lại chứng từ lập sẵn từ đề nghị → chứng từ bị hủy, đề nghị về Bị trả lại để người đề nghị sửa (PAYREQ-R9). Trả lại chứng từ lương lập từ bảng lương → chứng từ bị hủy, HCNS sửa bảng lương và gửi lại.

*Sau khi ghi sổ*

- **E19** Mở lại hoặc hủy chứng từ mà phần mềm kế toán đã lấy về → lần đồng bộ sau, phần mềm kế toán đánh dấu chứng từ "không còn ở trạng thái đã ghi sổ" để kế toán xem xét hủy nháp, hoặc kiểm tra nếu bên kế toán đã ghi sổ.
- **E20** Mở lại hoặc hủy chứng từ đã khớp sao kê → lần đối chiếu sau tự gỡ khớp, dòng sao kê về Chưa khớp (SAOKE-R11).
- **E21** Đề nghị mở lại / hủy chọn nguyên nhân "Lập trùng" mà không có chứng từ cùng loại, cùng đối tượng, cùng số tiền còn hiệu lực → phần mềm chặn. Chọn nguyên nhân "Do bên ngoài" hoặc "Thay đổi nghiệp vụ" phải ghi bằng chứng.
- **E22** Người lập sửa chứng từ đã gửi → phần mềm chặn. ⚠ Hiện thông báo lỗi vẫn ghi "cần Quản trị hệ thống mở lại", trong khi chỉ Chủ tịch được mở lại.

*Danh sách và tệp*

- **E23** Có hơn 1.000 chứng từ đang chờ trong một phân hệ → mục "Chờ tôi duyệt" vẫn phải hiện đủ chứng từ đến lượt người dùng. ⚠ Hiện phần mềm chỉ lấy 1.000 chứng từ cũ nhất của mỗi phân hệ rồi mới lọc theo quyền, nên chứng từ mới hơn có thể không hiện.
- **E24** Tệp bị đổi đuôi (ví dụ tệp .exe đổi thành .pdf) → phải bị từ chối dựa trên nội dung tệp. ⚠ Hiện phần mềm chỉ kiểm tra đuôi tệp.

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

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Ngưỡng N | Mức tiền mà khoản vượt quá phải qua KSNB và Chủ tịch; khai báo theo nhóm công ty | `threshold_n` · `APPROVAL_THRESHOLD` |
| Ngưỡng riêng | Ngưỡng thay cho N với lương và tạm ứng / trả trước đối tác | `PAYROLL_ADVANCE_THRESHOLD` |
| Tuyến duyệt | Các bước duyệt mà một chứng từ phải đi qua, lập khi gửi | `route` |
| Giao dịch đặc biệt | Khoản luôn qua KSNB và Chủ tịch, không qua Giám đốc nhóm, bất kể số tiền | `special()` |
| KTV | Kế toán viên của công ty | `staff` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| CFO | Giám đốc tài chính | `cfo` |
| KSNB | Kiểm soát nội bộ | `auditor` |
| Lập thay | KTTH tự lập hoặc nhận xử lý thay chứng từ của kế toán viên vắng | `is_proxy()` · `takeover` |
| UNC | Ủy nhiệm chi – lệnh chuyển tiền trên ngân hàng; số UNC dùng để khớp sao kê | `doc_no` |
| Ghi sổ | Ghi chứng từ vào sổ quỹ; từ đó số dư tài khoản thay đổi | `posted` · `ledger_entries` |
| Hậu kiểm | KSNB kiểm tra lại chứng từ đã ghi sổ | `audited_at` |
| Mở lại | Đưa chứng từ đã gửi hoặc đã ghi sổ về Nháp để sửa, có Chủ tịch đồng ý | `reopen` |
| Chứng từ gốc | Tệp đính kèm làm căn cứ: giấy đề nghị, hóa đơn, hợp đồng, bảng kê, chứng từ ngân hàng | `doc_files` |
| Dư tạm ứng | Số tiền tạm ứng một người còn nợ công ty | `outstanding_advance()` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Đề nghị tạm ứng / thanh toán | Khi đề nghị duyệt xong, phần mềm lập sẵn chứng từ ở Thu Chi, Quỹ TM hoặc Thanh toán đối tác. Kế toán trả lại chứng từ thì đề nghị về Bị trả lại |
| Quản lý hợp đồng | Đề nghị thanh toán hợp đồng thành chứng từ Thanh toán đối tác; tiền thu, tiền cọc theo hợp đồng được theo dõi trên hợp đồng |
| Bảng lương | Bảng lương đã kiểm tra thành chứng từ Thanh toán lương; kết quả từng bước được báo lại |
| Khoản vay | Hồ sơ vay duyệt xong tạo hoặc cập nhật khoản vay; chứng từ giải ngân, trả nợ cập nhật dư nợ |
| Đối chiếu sao kê ngân hàng | Lập chứng từ Thu Chi từ dòng sao kê; khớp chứng từ đã ghi sổ với sao kê |
| Thấu chi & xóa quỹ âm | Cho phép ghi sổ khi tài khoản thiếu tiền nếu thấu chi được duyệt |
| Tạm ngừng kinh doanh | Giới hạn loại chứng từ được lập và thêm bước Chủ tịch |
| Hồ sơ pháp lý công ty | Cung cấp danh sách cổ đông để kiểm tra phiếu Nhận góp vốn |
| Xuất hóa đơn & thu tiền | Phiếu Thu tiền khách hàng ghi sổ được tính ngay vào tiền đã thu |
| Phần mềm kế toán | Cung cấp danh mục đối tượng, nhân viên và cảnh báo hóa đơn / người bán. Lấy chứng từ đã ghi sổ về lập phiếu kế toán; báo lại khi chứng từ bị mở lại hoặc hủy |
| Đánh giá hiệu quả & dấu hiệu né lỗi | Nhận bản ghi mỗi lần gửi và nguyên nhân mỗi lần mở lại / hủy để tính điểm lỗi |
| Việc chờ tôi duyệt, Theo dõi luồng duyệt | Hiện chứng từ đang chờ từng người, ai đang giữ bước, chờ bao lâu, và cho nhắc duyệt |
