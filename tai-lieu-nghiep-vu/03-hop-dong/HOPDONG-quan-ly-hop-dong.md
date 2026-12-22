# Quản lý hợp đồng `HOPDONG`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Chỉ đạo của Chủ tịch ghi trong mã nguồn (23/11, 01/12, 10/12, 16/12, 17/12 và 18/12/2026); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/contracts.py`, `contract_alloc.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Bộ phận Quản lý hợp đồng dùng chung cho mọi công ty trong TIMORI Group quản lý trọn vòng đời một hợp đồng mua hoặc bán trên phần mềm: lập hồ sơ, lựa chọn đối tác theo giá trị gói, Pháp chế rà soát, trình duyệt ký, theo dõi thực hiện, nghiệm thu, nộp hồ sơ thanh toán, tạm dừng hoặc chấm dứt, tất toán và lưu trữ hồ sơ. Hợp đồng đã duyệt ký được chuyển sang phần mềm kế toán; khoản thanh toán của hợp đồng mua được chuyển thành chứng từ Thanh toán đối tác để kế toán duyệt chi.

**Yêu cầu kỹ thuật:** Mỗi tệp đính kèm tối đa 8 MB. Mỗi hợp đồng tối đa 40 đợt thanh toán. Việc định kỳ chạy mỗi ngày một lần sau 6 giờ sáng (lập đề nghị kỳ, nhắc hạn). Danh sách hợp đồng hiện tối đa 1.000 hợp đồng cập nhật gần nhất khi không tìm theo từ khóa. Chưa có số liệu về khối lượng hợp đồng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người phụ trách / QLHĐ lập hồ sơ, lấy báo giá, chọn đối tác"] --> B{"Duyệt ký theo tuyến"}
    B -- "Trả lại" --> A
    B -- "Duyệt xong" --> C["QLHĐ lưu bản hợp đồng đã ký"]
    subgraph TD1["Tiến độ thực hiện hợp đồng"]
        D["Người phụ trách cập nhật tiến độ"]
    end
    C --> D
    D --> E["Người phụ trách lập và xác nhận nghiệm thu"]
    E --> F["Người phụ trách lập đề nghị thanh toán"]
    F --> G{"Giám đốc công ty"}
    G -- "Trả lại" --> F
    subgraph KT["Thanh toán đối tác"]
        H{"Tuyến duyệt chi của kế toán"}
    end
    G -- "Đồng ý" --> H
    H --> I["QLHĐ xác nhận đã thực hiện xong"]
    I --> J["QLHĐ tất toán hợp đồng"]
    J --> K(["Kết thúc"])
```

Người phụ trách hợp đồng (hoặc Người quản lý hợp đồng – QLHĐ) lập hồ sơ, nhập báo giá của các đơn vị, chọn đơn vị và đính kèm dự thảo. Khi trình duyệt ký, hồ sơ đi qua các bước trong bảng Tuyến duyệt; người duyệt ở bất kỳ bước nào đều có thể trả lại để sửa. Duyệt xong, hợp đồng chuyển sang Đang thực hiện và QLHĐ lưu bản scan hợp đồng đã ký. Trong khi thực hiện, người phụ trách cập nhật tiến độ, chủ trì nghiệm thu và lập đề nghị thanh toán; Giám đốc công ty duyệt rồi phần mềm chuyển sang tuyến duyệt chi của kế toán. Với hợp đồng bán, người phụ trách lập đề nghị xuất hoá đơn thay cho đề nghị thanh toán. Khi công việc xong, QLHĐ xác nhận Đã thực hiện xong rồi tất toán để đóng hợp đồng.

**Lựa chọn đối tác (hợp đồng mua)**

Hình thức lựa chọn phụ thuộc vào giá trị gói gồm thuế. N là ngưỡng thẩm quyền của nhóm công ty (mặc định 200 triệu đồng):

| Giá trị gói gồm thuế | Hình thức được phép | Mã |
|---|---|---|
| Dưới 50 triệu | Lấy ít nhất 1 báo giá; hoặc đàm phán trực tiếp; hoặc chỉ định | `quotes` · `CT_QUOTE_MIN` |
| Từ 50 triệu đến dưới N | Lấy ít nhất 3 báo giá đạt kỹ thuật; hoặc Giám đốc / Chủ tịch đàm phán trực tiếp; hoặc chỉ định | `quotes` · `dir_nego` · `chair_nego` |
| Từ N trở lên | Đấu thầu (ít nhất 3 hồ sơ dự thầu kèm hồ sơ năng lực và biên bản đánh giá); hoặc Giám đốc / Chủ tịch đàm phán trực tiếp; hoặc chỉ định | `bidding` |
| Chỉ định (mọi giá trị) | Ghi lý do chỉ định; Chủ tịch duyệt | `direct` |

- Hợp đồng bán / cung cấp dùng Đàm phán thương mại, Giám đốc hoặc Chủ tịch đàm phán, hoặc chỉ định; không dùng lấy báo giá hay đấu thầu.

**Tuyến duyệt ký**

Tuyến được xác định khi trình, theo giá trị gồm thuế và người trình:

| Bước | Có khi nào | Mã |
|---|---|---|
| Pháp chế rà soát | Giá trị gồm thuế trên 50 triệu và công ty có tài khoản Pháp chế | `legal` · `CT_LEGAL_MIN` |
| Bên còn lại kiểm tra hồ sơ | Người phụ trách trình thì QLHĐ kiểm tra; QLHĐ (hoặc người khác) trình thì người phụ trách xác nhận | `mgr` · `exec` |
| Giám đốc phụ trách | Công ty có Giám đốc (Giám đốc được gán cho hợp đồng, nếu không thì Giám đốc của công ty) | `dir` |
| Chủ tịch | Giá trị trên N; Chủ tịch đàm phán; chỉ định; đối tác là công ty trong hệ thống; vượt dự toán gói thầu; hoặc công ty chưa có Giám đốc | `chair` |

- Nhà cung cấp nằm trong danh sách hạn chế: Giám đốc hoặc Chủ tịch phải ghi ý kiến chấp thuận khi duyệt.
- Phụ lục đi theo tuyến tương tự; Chủ tịch duyệt khi phần điều chỉnh trên N, hợp đồng sau điều chỉnh vượt N, tăng giá trị hợp đồng đã trên N, bên liên quan, hoặc công ty chưa có Giám đốc.

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Soạn thảo" as draft
    state "Chờ Pháp chế rà soát" as legal
    state "Chờ Giám đốc duyệt" as dir
    state "Chờ Chủ tịch duyệt" as chair
    state "Đang thực hiện" as active
    state "Tạm dừng" as suspended
    state "Đã hủy / chấm dứt" as terminated
    state "Đã thực hiện xong" as completed
    state "Hoàn thành" as closed
    state "Hủy hồ sơ" as cancelled
    [*] --> draft: Lập
    draft --> legal: Trình duyệt ký
    legal --> dir: Đạt
    dir --> chair: Đồng ý
    chair --> active: Duyệt ký
    active --> suspended: Tạm dừng
    active --> terminated: Chấm dứt
    active --> completed: Xác nhận xong
    completed --> closed: Tất toán
    terminated --> closed: Tất toán
    draft --> cancelled: Hủy
    closed --> [*]
```

Sơ đồ vẽ tuyến dài nhất. Hồ sơ chuyển thẳng tới bước đầu tiên của tuyến; bước kiểm tra hồ sơ (Chờ người phụ trách xác nhận hoặc Chờ QLHĐ kiểm tra) nằm sau Pháp chế và trước Giám đốc. Bước cuối cùng của tuyến duyệt thì hợp đồng chuyển Đang thực hiện. Ở mọi bước chờ duyệt, người duyệt trả lại hoặc người trình rút lại thì hồ sơ về Soạn thảo và các ý kiến duyệt trước bị xoá. Tạm dừng có thể Tiếp tục thực hiện (về Đang thực hiện) hoặc Chấm dứt. Đã thực hiện xong có thể Mở lại thực hiện. Hồ sơ đang soạn thảo chưa từng trình thì xoá hẳn; đã từng trình thì chuyển Hủy hồ sơ để giữ lịch sử.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Soạn thảo | Đang lập hồ sơ; được lưu nháp khi chưa nhập đủ | `draft` |
| Chờ Pháp chế rà soát | Pháp chế đang rà soát theo danh mục kiểm tra | `legal` |
| Chờ người phụ trách xác nhận | QLHĐ đã trình, chờ người phụ trách xác nhận hồ sơ | `exec` |
| Chờ Quản lý hợp đồng kiểm tra | Người phụ trách đã trình, chờ QLHĐ kiểm tra | `mgr` |
| Chờ Giám đốc duyệt | Chờ Giám đốc phụ trách duyệt ký | `dir` |
| Chờ Chủ tịch duyệt | Chờ Chủ tịch duyệt ký | `chair` |
| Đang thực hiện | Đã duyệt ký, đang thực hiện; được lập phụ lục, nghiệm thu, thanh toán | `active` |
| Tạm dừng | Tạm dừng giữa chừng, đã ghi lý do và cách xử lý quyền, nghĩa vụ | `suspended` |
| Đã hủy / chấm dứt | Chấm dứt giữa chừng, đã ghi lý do và cách xử lý | `terminated` |
| Đã thực hiện xong | Công việc xong, đã nghiệm thu; chờ tất toán | `completed` |
| Hoàn thành | Đã tất toán: không còn thanh toán dở dang, việc tồn đọng; đã đánh giá đối tác | `closed` |
| Hủy hồ sơ | Hồ sơ đã từng trình nhưng bị hủy khi đang soạn thảo | `cancelled` |

**Các hồ sơ đi kèm hợp đồng** – mỗi loại có trạng thái riêng, gắn với một hợp đồng:

| Hồ sơ | Các trạng thái | Mã |
|---|---|---|
| Đề nghị thanh toán (hợp đồng mua) | Nháp → Chờ Giám đốc công ty duyệt (hoặc Chờ người phụ trách xác nhận đã nhận dịch vụ, với kỳ của hợp đồng định kỳ) → Đang duyệt ở kế toán → Đã chi; Bị trả lại; Đã hủy. Trạng thái Đang duyệt ở kế toán tự cập nhật theo chứng từ Thanh toán đối tác | `contract_payments.status`: `draft`, `dir`, `exec`, `acc`, `paid`, `returned`, `cancelled` (`mgr` chỉ còn ở đề nghị gửi trước 23/11/2026) |
| Phụ lục | Soạn thảo → các bước duyệt như hợp đồng → Đã duyệt – có hiệu lực; Đã hủy | `contract_appendices.status` |
| Nghiệm thu | Chờ xác nhận → Đã xác nhận; Đã hủy | `contract_acceptances.status` |
| Bảo lãnh | Chờ Giám đốc duyệt / Bị trả lại (chỉ bảo lãnh của khách hàng mua điện do người phụ trách nộp) → Đang hiệu lực → Đã trả lại / Đã yêu cầu ngân hàng thanh toán / Đã hết hạn | `contract_guarantees.status` |
| Đính chính thông tin về tiền | Chờ QLHĐ kiểm tra → Chờ Giám đốc công ty → (Chờ Kế toán trưởng / CFO) → Đã duyệt; Không duyệt; Đã hủy | `contract_corrections.status`, `step` |
| Đề xuất điều chỉnh khối lượng × đơn giá | Chờ Giám đốc duyệt → Đã duyệt / Không duyệt / Đã rút | `contract_alloc_requests.status` |
| Kỳ của hợp đồng định kỳ | Chưa đến kỳ → Đã lập đề nghị thanh toán (hoặc đề nghị xuất hoá đơn) → Đã thanh toán / đã thu | `contract_periods.status` |

## 3. Input & Output

**Input** – thông tin chính của hồ sơ hợp đồng:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty ký | Có | Công ty người lập được giao, không đang tạm ngừng kinh doanh | `company_id` |
| Loại hợp đồng | Có | Một trong 27 loại; loại quyết định chiều mặc định (mua hoặc bán) | `ctype` |
| Chiều | Có | Mua / thuê / chi tiền, hoặc Bán / cung cấp / thu tiền | `direction` |
| Tên / nội dung | Có | Tối đa 300 ký tự | `title` |
| Số hợp đồng | Không | Tối đa 60 ký tự; không trùng trong cùng công ty | `code` |
| Đối tác | Khi trình | Phải có trong danh mục của phần mềm kế toán khi đã kết nối (xem R6) | `partner` |
| Giá trị trước thuế | Khi trình | Số không âm. Hợp đồng theo đơn giá tự tính từ bảng khối lượng × đơn giá; hợp đồng điện tự tính từ sản lượng × đơn giá | `value` |
| Thuế suất GTGT | Có | 0, 5, 8, 10% hoặc Không chịu thuế; mặc định 10% | `vat_rate` |
| Cách tính giá | Không | Trọn gói (mặc định) hoặc Theo đơn giá: bảng hạng mục, đơn giá, khối lượng dự kiến từng năm của thời hạn | `pricing` · `unit_lines` |
| Ngày ký, bắt đầu, kết thúc, hết bảo hành | Không | Ngày kết thúc không trước ngày bắt đầu | `sign_date` · `start_date` · `end_date` · `warranty_until` |
| Hình thức lựa chọn, thuyết minh | Có | Xem bảng Lựa chọn đối tác; thuyết minh tối đa 2.000 ký tự | `method` · `method_note` |
| Người phụ trách hợp đồng | Khi trình | Tài khoản đang hoạt động, không phải vai trò QLHĐ | `executor_id` |
| Giám đốc phụ trách | Không | Phải là tài khoản Giám đốc | `director_id` |
| QLHĐ theo dõi hồ sơ | Không | QLHĐ được giao công ty; bỏ trống thì phần mềm chọn | `manager_id` |
| Tỷ lệ tạm ứng, giữ lại bảo hành | Không | Tạm ứng 0–100%, nhưng hợp đồng mua tối đa 20% khi trình; giữ lại 0–20% | `advance_pct` · `retention_pct` |
| Đợt thanh toán | Không | Tối đa 40 đợt: tên, số tiền, hạn, điều kiện | `terms` |
| Gói thầu, giải trình vượt dự toán | Không | Gói thầu cùng công ty, chưa đóng | `package_id` · `budget_note` |
| Mẫu hợp đồng | Không | Mẫu đang dùng do Pháp chế ban hành | `template_id` |
| Hợp đồng định kỳ | Không | Khi chọn: chu kỳ (tháng / quý / năm), số tiền mỗi kỳ gồm thuế, ngày đến hạn kỳ đầu, ngày kết thúc, % điều chỉnh giá sau mỗi bao nhiêu tháng (0–50% / 1–120 tháng), số ngày lập trước (0–60, mặc định 7), người lập đề nghị kỳ | `recurring` · `cycle` · `period_amount` · `first_due` · `escalation_pct` · `auto_days` · `period_maker` |
| Ngày nhắc gia hạn | Không | 0–365 ngày trước ngày kết thúc; mặc định 60 (định kỳ) hoặc 30 | `renew_notice_days` |
| Tệp hồ sơ | Dự thảo khi trình | Mỗi tệp tối đa 8 MB. Tài liệu kèm theo và tệp loại Khác phải ghi diễn giải; chứng từ quan trọng phải ghi nội dung và ngày văn bản | `contract_files` |

**Theo loại** – điểm khác nhau giữa hợp đồng mua, hợp đồng bán và hợp đồng điện:

| | Hợp đồng mua | Hợp đồng bán | Hợp đồng điện (mua bán điện, điện áp mái) |
|---|---|---|---|
| Mã chiều / loại | `buy` | `sell` | `ppa` · `rooftop` (chiều bán) |
| Lựa chọn đối tác | Theo bảng Lựa chọn đối tác | Đàm phán thương mại | Đàm phán thương mại |
| Đối tác khi trình | Đơn vị được chọn phải là nhà cung cấp chính thức trong danh mục kế toán; chưa có thì gửi đề nghị kế toán khai báo | Khách hàng phải có trong danh mục kế toán | Như hợp đồng bán |
| Thông tin bắt buộc thêm | – | – | Thẻ Thông số điện / Thông số điện áp mái đủ các ô bắt buộc, không có lỗi kiểm tra |
| Giá trị | Nhập | Nhập | Không bắt buộc; ước tính bằng tiền điện tháng × số tháng hiệu lực |
| Nghiệm thu bắt buộc | Mặc định bắt buộc, trừ nhóm Thuê – cho thuê, Năng lượng, Đầu tư và loại thuê dịch vụ, khoán, nguyên tắc, NDA, và hợp đồng định kỳ | Không | Không |
| Tiền đi / tiền về | Đề nghị thanh toán → Thanh toán đối tác | Đề nghị xuất hoá đơn → Xuất hoá đơn & thu tiền | Đề nghị xuất hoá đơn theo kỳ sản lượng (SANLUONG) |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Tuyến duyệt và ghi chú tuyến | Khi trình duyệt ký, trình phụ lục | Ghi trên hồ sơ; người duyệt bước đầu nhận thông báo | `route` · `route_note` |
| Thông báo chờ duyệt, bị trả lại, đã duyệt | Mỗi lần chuyển bước | Người duyệt bước tiếp; người trình, QLHĐ, người phụ trách | `notify_contract()` |
| Lịch các kỳ | Khi hợp đồng định kỳ được duyệt ký, khi phụ lục đổi ngày kết thúc / số tiền kỳ, khi đính chính số tiền kỳ | Bảng kỳ của hợp đồng | `gen_periods()` |
| Đề nghị thanh toán / xuất hoá đơn nháp của kỳ | Trước ngày đến hạn kỳ theo số ngày lập trước | Kế toán công ty hoặc người phụ trách hoàn thiện | `raise_period()` |
| Chứng từ Thanh toán đối tác | Khi Giám đốc công ty duyệt đề nghị thanh toán (hoặc kỳ đúng lịch đã được người phụ trách xác nhận) | Thanh toán đối tác, mang mã hợp đồng; người lập là người lập đề nghị | `_to_accounting()` |
| Hợp đồng ở phần mềm kế toán | Khi duyệt ký và mỗi lần thông tin đã đồng bộ thay đổi | Phân hệ Hợp đồng của phần mềm kế toán; lỗi thì giữ lại gửi lần sau | `push_pending()` |
| Đề nghị khai báo đối tác mới | Khi người phụ trách / QLHĐ đề nghị | Phần mềm kế toán | `partner_requests` |
| Các bước tiến độ ký | Khi lập hồ sơ: 6 bước (mời báo giá 5, đánh giá 2, thương thảo 4, Pháp chế 2, trình ký 2, ký và lưu bản ký 2 ngày làm việc) | Thẻ Tiến độ; nhắc hằng ngày khi quá hạn | `contract_stages` |
| Cảnh báo | Khi xem hợp đồng | Bảo lãnh sắp / đã hết hạn, tạm ứng chưa thu hồi thiếu bảo lãnh, đến hạn hoàn trả giữ lại bảo hành, sắp hết hạn hợp đồng | `guarantee_alerts()` · `renewal_alert()` |
| Giá trị theo năm | Khi xem hợp đồng và trên báo cáo | Thẻ Giá trị theo năm, Dashboard hợp đồng theo năm, thống kê đối tác | `contract_alloc.allocate()` |
| Bộ hồ sơ lưu trữ | Khi tải | Tệp nén chia theo nhóm (hợp đồng, chứng từ kèm theo, phụ lục, lựa chọn đối tác, hồ sơ điện, nghiệm thu, bảo lãnh, thanh toán, tạm dừng / thanh lý, khác) kèm mục lục | `archive_zip()` |
| Lịch sử | Mỗi thao tác | Thẻ Lịch sử: ai làm, lúc nào, ghi chú | `contract_events` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

*Lập hồ sơ và trình ký*

- **R1** Chỉ Người phụ trách hợp đồng hoặc QLHĐ của công ty được lập, sửa, trình hồ sơ; người phụ trách tự lập thì chính mình là người phụ trách.
- **R2** Hồ sơ chỉ sửa trực tiếp khi đang Soạn thảo; báo giá, hồ sơ lựa chọn và dự thảo được chốt khi trình.
- **R3** Khi trình phải đủ: người phụ trách, đối tác, giá trị (trừ hợp đồng điện), dự thảo đính kèm, thông tin định kỳ (nếu có), hình thức lựa chọn đúng bảng Lựa chọn đối tác.
- **R4** Lấy báo giá hoặc đấu thầu: mỗi báo giá phải có tệp gốc; đơn vị được chọn phải đạt kỹ thuật, trùng đối tác của hợp đồng; không chọn giá thấp nhất thì phải ghi thuyết minh.
- **R5** Đàm phán trực tiếp phải có biên bản đàm phán; Giám đốc đàm phán thì phải gán Giám đốc phụ trách; chỉ định phải ghi lý do.
- **R6** Đối tác phải có trong danh mục của phần mềm kế toán trước khi trình; tên đối tác được thay bằng đúng tên trong danh mục khi khớp theo mã số thuế hoặc khác hoa thường.
- **R7** Hợp đồng gắn gói thầu: gói phải đã được phê duyệt, cùng công ty; vượt dự toán phải ghi giải trình và Chủ tịch duyệt.
- **R8** Tuyến duyệt được xác định lại mỗi lần trình (bảng Tuyến duyệt).
- **R9** Người trình không tự duyệt; mỗi người chỉ duyệt một bước trên cùng hợp đồng hoặc cùng phụ lục.
- **R10** Trả lại hoặc rút lại phải ghi lý do; hồ sơ về Soạn thảo và các ý kiến duyệt đã có bị xoá.
- **R11** Pháp chế kết luận bằng danh mục 10 mục kiểm tra; còn mục "Có vấn đề" thì không được kết luận Đạt; Đạt có điều kiện và Không đạt phải ghi ý kiến; Không đạt trả hồ sơ về Soạn thảo.

*Sau khi ký*

- **R12** Chỉ QLHĐ lưu bản hợp đồng / phụ lục đã ký, và chỉ sau khi duyệt ký.
- **R13** Sửa thông tin hợp đồng đã ký chia bốn nhóm: tên, số, ngày, bảo hành, dự án, ghi chú, tên và hạn đợt thanh toán sửa ngay và báo QLHĐ; thông tin về tiền (giá trị, thuế suất, đối tác, mã số thuế, số tiền các đợt, số tiền kỳ, đơn giá và sản lượng điện) phải lập đính chính; người phụ trách, công ty ký, loại, chiều do QLHĐ đổi kèm lý do; thay đổi thực chất với đối tác phải lập phụ lục.
- **R14** Đính chính phải có lý do và bản scan hợp đồng đã ký; đi qua QLHĐ kiểm tra → Giám đốc công ty, thêm Kế toán trưởng nhóm / CFO / Chủ tịch xác nhận khi hợp đồng đã có hoá đơn hoặc thanh toán; mỗi hợp đồng chỉ một đính chính chờ duyệt.
- **R15** Không đổi công ty ký khi hợp đồng đã có hoá đơn hoặc thanh toán.
- **R16** Phụ lục chỉ lập cho hợp đồng đang hiệu lực, mỗi lần một phụ lục chưa duyệt xong, phải thay đổi ít nhất một nội dung và phải đính kèm dự thảo khi trình.
- **R17** Giá trị sau phụ lục hoặc đính chính không được thấp hơn số đã / đang thanh toán và giá trị đã nghiệm thu.
- **R18** Phụ lục có hiệu lực thì phần mềm cập nhật giá trị, ngày kết thúc, hạn bảo hành, đợt thanh toán, số tiền kỳ; phụ lục gia hạn tạo đề xuất dời các hạng mục tiến độ.
- **R19** Hợp đồng đã trình: đổi bảng khối lượng × đơn giá phải gửi đề xuất điều chỉnh có lý do, Giám đốc công ty (chưa có thì Chủ tịch) duyệt.

*Nghiệm thu và thanh toán*

- **R20** Lũy kế nghiệm thu (trước thuế) không vượt giá trị hợp đồng.
- **R21** Nghiệm thu chỉ được xác nhận khi mọi thành phần mời phối hợp đã xác nhận và đã đính kèm biên bản đã ký; người phụ trách xác nhận (chưa gán người phụ trách thì QLHĐ).
- **R22** Đề nghị thanh toán chỉ lập cho hợp đồng mua đã duyệt ký, phải có chứng từ chứng minh và bản scan hợp đồng / phụ lục đã ký.
- **R23** Tổng đề nghị thanh toán không vượt giá trị hợp đồng gồm thuế.
- **R24** Tạm ứng lũy kế không vượt tỷ lệ tạm ứng của hợp đồng và không quá 20%; tạm ứng lũy kế từ 40 triệu phải có bảo lãnh tạm ứng còn hiệu lực bằng ít nhất số đó.
- **R25** Hợp đồng bắt buộc nghiệm thu: số thanh toán không vượt "còn được thanh toán" = giá trị đã nghiệm thu gồm thuế trừ phần giữ lại bảo hành, trừ tạm ứng và các khoản đã / đang thanh toán.
- **R26** Đợt thanh toán gắn hạng mục tiến độ chỉ được đề nghị khi hạng mục đã xong (và đã nghiệm thu nếu bắt buộc); phạt chậm tiến độ còn lại phải được khấu trừ hoặc ghi lý do không khấu trừ (TIENDO).
- **R27** Quyết toán chỉ một lần, khi mọi hạng mục đã xong và đã có nghiệm thu (nếu bắt buộc).
- **R28** Hoàn trả giữ lại bảo hành không vượt số đang giữ và chỉ khi đã hết hạn bảo hành hoặc có bảo lãnh bảo hành thay thế.
- **R29** Đề nghị thanh toán phải được Giám đốc công ty duyệt (chưa có Giám đốc thì Chủ tịch) trước khi sang kế toán; người lập không tự duyệt. Riêng kỳ của hợp đồng định kỳ: người phụ trách xác nhận đã nhận hàng / dịch vụ; đúng số tiền kỳ, loại Thanh toán, không khấu trừ thì đi thẳng kế toán, lệch thì qua Giám đốc.
- **R30** Kế toán trả lại chứng từ Thanh toán đối tác thì đề nghị thanh toán về Bị trả lại kèm lý do.

*Kết thúc và lưu trữ*

- **R31** Chỉ QLHĐ chuyển trạng thái thực hiện; tạm dừng và chấm dứt phải ghi lý do và cách xử lý quyền, nghĩa vụ hai bên, có thể giao việc cho từng bộ phận.
- **R32** Xác nhận Đã thực hiện xong khi: đủ bản scan đã ký, mọi hạng mục tiến độ đã xong, không còn nghiệm thu chờ xác nhận, và (hợp đồng mua) có nghiệm thu đã xác nhận hoặc biên bản nghiệm thu đính kèm.
- **R33** Tất toán khi: không còn đề nghị thanh toán đang xử lý, việc giao chưa xong, phụ lục chưa duyệt xong, nghiệm thu chưa xác nhận; hợp đồng mua đã có đánh giá đối tác; tạm ứng chưa thu hồi hoặc phần chưa thanh toán vượt phần giữ lại bảo hành thì phải ghi chú tất toán.
- **R34** Tệp đã tải không xoá trực tiếp: người đề nghị ghi lý do, Giám đốc công ty hoặc Chủ tịch duyệt; tệp đã xoá vẫn được lưu ở mục Tệp đã xoá.
- **R35** Đánh giá đối tác chấm 1–5 sao theo 5 tiêu chí; có tiêu chí từ 3 sao trở xuống thì phải nêu điểm chưa đạt.
- **R36** Mọi thao tác đều ghi vào lịch sử hợp đồng.

*Phân bổ giá trị theo năm* – tổng giá trị toàn thời hạn dùng cho duyệt ký, ngưỡng thẩm quyền, bảo lãnh, tạm ứng; doanh số / chi phí từng năm dùng giá trị thuộc năm, phân bổ theo thứ tự ưu tiên:

- **R37** Hợp đồng điện: theo tiền điện các kỳ đã nhập; chưa có kỳ nào thì ước tính sản lượng dự kiến × đơn giá × số tháng, chia đều theo ngày.
- **R38** Hợp đồng theo đơn giá: theo bảng khối lượng từng năm × đơn giá.
- **R39** Hợp đồng định kỳ: cộng số tiền các kỳ theo năm của kỳ (bỏ kỳ đã bỏ qua); chưa lập lịch thì tính theo số tiền kỳ × chu kỳ từ ngày bắt đầu.
- **R40** Nhóm Xây dựng, Thương mại: theo ngày dự kiến các hạng mục tiến độ, tỷ lệ theo giá trị hạng mục, nếu không có thì theo tỷ trọng, nếu không có thì chia đều số hạng mục.
- **R41** Thời hạn trên 12 tháng: chia đều theo số ngày thuộc từng năm, phần lẻ dồn năm cuối.
- **R42** Còn lại: toàn bộ vào năm ký. Số trước thuế bằng phần phân bổ chia cho (1 + thuế suất).

**Edge case**

*Khi lập và trình*

- **E1** Lưu hồ sơ khi chưa nhập đủ giá trị, người phụ trách, thông tin định kỳ → vẫn lưu nháp được, phần mềm liệt kê ô còn thiếu; khi trình thì chặn (R3).
- **E2** Gói từ N trở lên mà chọn lấy báo giá → phần mềm chặn, yêu cầu đấu thầu hoặc đàm phán trực tiếp.
- **E3** Đơn vị được chọn mới là đơn vị báo giá, chưa có trong danh mục kế toán → phần mềm chặn trình và hướng dẫn gửi đề nghị khai báo nhà cung cấp chính thức; đang chờ thì báo đang chờ kế toán (R6).
- **E4** Công ty chưa có tài khoản Pháp chế mà hợp đồng trên 50 triệu → phần mềm bỏ bước Pháp chế và ghi chú trên tuyến.
- **E5** Công ty chưa có QLHĐ khác ngoài người trình → bỏ bước kiểm tra hồ sơ và ghi chú.
- **E6** Nhà cung cấp trong danh sách hạn chế → Giám đốc / Chủ tịch duyệt mà không ghi ý kiến thì bị chặn.
- **E7** Hai người cùng có quyền ở một bước (ví dụ hai Giám đốc của công ty khi hợp đồng chưa gán Giám đốc) bấm duyệt cùng lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện phần mềm kiểm tra trạng thái rồi mới ghi, không khoá bản ghi, nên khi chạy trên PostgreSQL hai lần bấm có thể cùng được ghi nhận, lập lịch kỳ hai lần.
- **E8** Công ty đang tạm ngừng kinh doanh → không lập hồ sơ mới; chứng từ thanh toán của công ty cũng bị chặn khi lập.

*Sau khi ký*

- **E9** Sửa giá trị hợp đồng đã ký mà không ghi lý do, hoặc chưa có bản scan đã ký → phần mềm chặn (R14).
- **E10** Đính chính làm giá trị gồm thuế thấp hơn số đã thanh toán → khi áp dụng, phần mềm chặn (R17).
- **E11** Phụ lục gia hạn có hiệu lực → phần mềm đề xuất dời các hạng mục chưa xong; QLHĐ hoặc người phụ trách áp dụng hay bỏ qua ở thẻ Tiến độ (R18).
- **E12** Xoá đợt thanh toán đã có đề nghị thanh toán → phần mềm chặn.
- **E13** Giám đốc / Chủ tịch tự đề nghị xoá tệp hoặc tự đề xuất điều chỉnh khối lượng × đơn giá → có hiệu lực ngay (R19, R34).

*Nghiệm thu và thanh toán*

- **E14** Thành phần nghiệm thu chưa đồng ý → phải ghi tồn tại; người phụ trách không chốt được nghiệm thu cho đến khi người đó xác nhận (R21).
- **E15** Hủy nghiệm thu đã xác nhận mà các khoản thanh toán đã / đang duyệt dựa trên nó → phần mềm chặn.
- **E16** Tạm ứng vượt mức hoặc thiếu bảo lãnh tạm ứng → phần mềm chặn khi gửi và khi Giám đốc duyệt, nêu rõ số đang có (R24).
- **E17** Người phụ trách vắng (chưa gán, nghỉ việc, đang nghỉ phép đã duyệt) đúng kỳ của hợp đồng định kỳ → QLHĐ xác nhận đã nhận dịch vụ thay.
- **E18** Muốn hủy đề nghị đang duyệt ở kế toán → phần mềm chặn, hướng dẫn đề nghị Quản trị hệ thống hủy chứng từ.
- **E19** Trả lại bảo lãnh tạm ứng khi còn tạm ứng chưa thu hồi → phần mềm chặn.

*Kết thúc, lưu trữ và kết nối*

- **E20** Xác nhận Đã thực hiện xong khi còn hạng mục chưa xong → phần mềm chặn (R32). ⚠ Hiện gọi thẳng vào phần mềm với tuỳ chọn bỏ qua thì vẫn xác nhận được (không có nút trên màn hình).
- **E21** Tệp bị đổi đuôi hoặc là tệp chạy được → phải bị từ chối. ⚠ Hiện phần mềm chỉ kiểm tra dung lượng, không kiểm tra loại tệp.
- **E22** Phần mềm kế toán chưa kết nối hoặc lỗi khi gửi hợp đồng → hợp đồng được giữ lại và gửi ở lần đồng bộ sau. ⚠ Hiện nếu hợp đồng được sửa đúng lúc đang gửi, phần mềm vẫn đánh dấu đã gửi nên thay đổi đó không được gửi lại.
- **E23** Có hơn 1.000 hợp đồng → danh sách phải hiện đủ hợp đồng người dùng được xem. ⚠ Hiện chỉ hiện 1.000 hợp đồng cập nhật gần nhất; hợp đồng cũ hơn chỉ thấy khi tìm theo từ khóa.
- **E24** Hợp đồng mua bán điện đã chạy hơn 24 tháng → giá trị theo năm phải tính đủ mọi kỳ đã nhập. ⚠ Hiện phần phân bổ chỉ lấy 24 kỳ gần nhất, các năm cũ hơn bị thiếu (R37).
- **E25** Tổng các kỳ định kỳ khác tổng giá trị hợp đồng → phần mềm vẫn phân bổ theo kỳ và hiện cảnh báo chênh lệch (R39).

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người phụ trách hợp đồng | Lập, sửa, trình hồ sơ mình phụ trách; quản lý báo giá; lập phụ lục, nghiệm thu, đề nghị thanh toán / xuất hoá đơn; xác nhận nghiệm thu và đã nhận dịch vụ; đề nghị đính chính, đề nghị đổi thông tin quản lý; đánh giá đối tác. Chỉ xem hợp đồng mình phụ trách hoặc tự lập | `executor` |
| Người quản lý hợp đồng | Như người phụ trách, cho mọi hợp đồng của công ty được giao; thêm: lưu bản đã ký, chuyển trạng thái thực hiện, giao việc, đổi người phụ trách / công ty / loại / chiều, cập nhật sổ bảo lãnh, lập kế hoạch gói thầu, điều chỉnh tiến độ ký | `contract_mgr` |
| Pháp chế | Kết luận rà soát hợp đồng / phụ lục ở bước Pháp chế; đính kèm ý kiến; ban hành mẫu hợp đồng. Xem hợp đồng công ty được giao | `legal` |
| Giám đốc | Duyệt ký ở bước Giám đốc; duyệt đề nghị thanh toán, đính chính, đề xuất khối lượng, xoá tệp, bảo lãnh của khách hàng, gói thầu đến N; quản lý danh sách hạn chế; xem thống kê đối tác, dashboard. Xem hợp đồng công ty được giao | `director` |
| Chủ tịch | Duyệt ký ở bước Chủ tịch (và bước Giám đốc khi công ty chưa có Giám đốc); được duyệt mọi việc của Giám đốc công ty (đề nghị thanh toán, đính chính, xoá tệp, bảo lãnh…); duyệt gói thầu trên N; xác nhận đính chính; ban hành mẫu; xem tất cả | `chairman` |
| Kế toán trưởng nhóm, CFO | Xác nhận đính chính khi hợp đồng đã có hoá đơn / thanh toán. CFO xem tất cả | `group_chief` · `cfo` |
| Kế toán viên, KTTH | Lập và gửi đề nghị kỳ của hợp đồng định kỳ (khi được chọn là người lập); làm việc giao cho Kế toán. Xem hợp đồng công ty được giao | `staff` · `chief_accountant` |
| Kiểm soát nội bộ | Xem tất cả | `auditor` |
| Thành viên nghiệm thu, người được giao bước / hạng mục | Xác nhận hoặc chưa đồng ý nghiệm thu; xem hợp đồng liên quan | – |
| Người duyệt chi ở Thanh toán đối tác | Xem chứng từ đính kèm của đề nghị thanh toán; trả lại chứng từ | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| QLHĐ | Người quản lý hợp đồng: bộ phận dùng chung, mỗi người được giao một số công ty | `contract_mgr` |
| Người phụ trách hợp đồng | Người thực hiện công việc (dự án, kỹ thuật, kinh doanh): soạn dự thảo, nghiệm thu, lập đề nghị thanh toán | `executor_id` |
| Giám đốc công ty / Giám đốc phụ trách | Giám đốc được gán cho hợp đồng; chưa gán thì Giám đốc của công ty ký | `director_id` · `people_ids(…, 'dir')` |
| Ngưỡng N | Ngưỡng thẩm quyền của nhóm công ty; mặc định 200 triệu đồng | `threshold_n` · `APPROVAL_THRESHOLD` |
| Giá trị gồm thuế | Giá trị trước thuế cộng thuế GTGT | `total_of()` |
| Bên liên quan | Đối tác là một công ty trong hệ thống TIMORI | `is_group_company_name()` |
| Danh sách hạn chế | Nhà cung cấp Giám đốc / Chủ tịch đưa vào vì chất lượng kém; phần mềm gợi ý khi đánh giá dưới 2,5 sao, từng bị chấm dứt hoặc có từ 3 điểm chưa đạt | `supplier_restrictions` |
| Đính chính | Sửa sai sót nhập liệu về tiền cho khớp bản đã ký, không phải thay đổi với đối tác | `contract_corrections` |
| Phụ lục | Thay đổi thực chất đã thoả thuận với đối tác (giá trị, thời hạn, đợt thanh toán…) | `contract_appendices` |
| Giữ lại bảo hành | Phần trăm giá trị nghiệm thu giữ lại đến hết bảo hành | `retention_pct` |
| Còn được thanh toán | Số tối đa được đề nghị thanh toán tiếp theo nghiệm thu | `money_state()['payable_now']` |
| Hợp đồng định kỳ | Hợp đồng thu / chi theo kỳ (thuê kho, dịch vụ, điện…) với lịch kỳ tự lập | `recurring` |
| Tất toán | Đóng hợp đồng sau khi xong hoặc chấm dứt; trên màn hình là "Hoàn thành" | `close` → `closed` |
| Chứng từ quan trọng kèm theo | Cam kết, chấp thuận, công văn, biên bản làm việc… không nằm trong hợp đồng; có thể đặt hạn theo dõi | `ev_*` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Tiến độ thực hiện hợp đồng (TIENDO) | Kế hoạch hạng mục, đổi hạn có duyệt, phạt chậm; cho biết hạng mục nào xong để thanh toán đợt gắn hạng mục và số phạt phải khấu trừ |
| Kỳ sản lượng hợp đồng điện (SANLUONG) | Nhập chỉ số điện từng kỳ và lập đề nghị xuất hoá đơn cho hợp đồng mua bán điện và điện áp mái; cung cấp tiền điện để phân bổ giá trị theo năm |
| Chứng từ thu chi – Thanh toán đối tác | Nhận chứng từ do đề nghị thanh toán hợp đồng tự lập, duyệt chi theo ngưỡng; báo lại khi trả lại hoặc đã ghi sổ |
| Xuất hoá đơn & thu tiền | Nhận đề nghị xuất hoá đơn của hợp đồng bán, đi tuyến Giám đốc công ty → Kế toán viên → KTTH → Kế toán trưởng nhóm; trả lại tình trạng đã xuất, đã thu |
| Đề nghị tạm ứng / thanh toán (PAYREQ) | Chặn lập thanh toán ngoài hợp đồng cho nhà cung cấp đang có hợp đồng mua còn hiệu lực |
| Phần mềm kế toán – Hợp đồng | Nhận hợp đồng đã duyệt ký (hợp đồng ký từ 15/11/2026 chỉ lập ở đây), khoá các trường gốc; theo dõi nghiệm thu – hoá đơn – thanh toán và trả số liệu thực hiện về thẻ Tổng quan. Tài liệu riêng ở nhóm 08 |
| Phần mềm kế toán – Danh mục đối tượng | Cung cấp danh mục khách hàng, nhà cung cấp; nhận đề nghị khai báo đối tác mới |
| Tạm ngừng kinh doanh | Chặn lập hợp đồng và chứng từ của công ty đang tạm ngừng |
| Nghỉ phép | Cho biết người phụ trách đang nghỉ phép để chuyển việc xác nhận cho QLHĐ |
| Dashboard hợp đồng, Dashboard hợp đồng theo năm, Thống kê đối tác | Lấy số liệu và giá trị phân bổ theo năm từ nghiệp vụ này; chỉ là báo cáo |
| Việc chờ tôi duyệt, Theo dõi luồng duyệt | Hiện các hồ sơ, phụ lục, đề nghị, đính chính đang chờ từng người |
