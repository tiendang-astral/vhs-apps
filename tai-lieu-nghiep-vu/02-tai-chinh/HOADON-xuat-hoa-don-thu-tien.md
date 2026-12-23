# Xuất hoá đơn & thu tiền `HOADON`

> **Căn cứ:** Quy định Chủ tịch ngày 30/11/2026 và 01/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/salesinv.py`, `Timori-ke-toan-app/salesplan.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Trước khi kế toán xuất hoá đơn bán hàng thật trên MISA meInvoice, TIMORI ONE lập một kế hoạch xuất hoá đơn cho từng lần xuất: bán cho ai, bao nhiêu tiền, dự kiến ngày nào, hạn thu tiền khi nào. Kế hoạch được kế toán duyệt và được phần mềm kế toán kiểm tra tồn kho, đầu vào trước khi xuất. Sau khi xuất, phần mềm tự khớp với hoá đơn thật, theo dõi tiền khách hàng trả và nhắc khi quá hạn. Kết quả là lãnh đạo thấy được kế hoạch doanh thu, hoá đơn đã xuất, số còn phải thu và tuổi nợ của từng công ty.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người phụ trách hợp đồng / kế toán lập kế hoạch, gửi"] --> B{"Duyệt theo tuyến"}
    A -. "Hủy" .-> X(["Đã hủy"])
    B -- "Trả lại" --> A
    B -- "Duyệt, còn lỗi đỏ" --> C{"Giám đốc khối xác nhận cho xuất"}
    C -- "Trả lại" --> A
    B -- "Duyệt, không còn lỗi đỏ" --> D
    C -- "Xác nhận cho xuất" --> D
    subgraph MISA["MISA meInvoice"]
        D["Kế toán tải file, xuất hoá đơn thật"]
    end
    D --> E["Khách hàng trả tiền, kế toán lập phiếu Thu tiền khách hàng"]
    E --> F(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Lập từ thẻ Thanh toán của hợp đồng bán (trên hợp đồng gọi là "đề nghị xuất hoá đơn"), từ kỳ hợp đồng định kỳ hoặc từ chỉ số điện | Giám đốc công ty → Kế toán viên tiếp nhận → KTTH → Kế toán trưởng nhóm | `ctdir → ktv → ktth → ktt` |
| Kỳ hợp đồng định kỳ có số tiền đúng số tiền kỳ đã duyệt khi ký (lệch không quá 5 đồng) | Bỏ bước Giám đốc công ty | `ktv → ktth → ktt` |
| Kế toán viên lập ở màn hình Xuất hoá đơn & thu tiền | KTTH → Kế toán trưởng nhóm | `ktth → ktt` |
| KTTH tự lập | Kế toán trưởng nhóm | `ktt` |
| Không còn bước kế toán nào (công ty không có KTTH và Kế toán trưởng nhóm, hoặc KTTH tự lập mà không có Kế toán trưởng nhóm) | CFO | `cfo` |
| Bước cuối còn lỗi đỏ | Thêm bước Giám đốc khối xác nhận (không có Giám đốc khối thì Chủ tịch) | `dir` · `chair` |

## 2. Sơ đồ trạng thái

### 2.1. Kế hoạch xuất hoá đơn

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ duyệt theo tuyến" as ktth
    state "Chờ Giám đốc khối xác nhận" as dir
    state "Bị trả lại" as returned
    state "Chờ xuất" as ready
    state "Đã xuất" as issued
    state "Đã thu đủ" as paid
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> ktth: Gửi
    ktth --> ready: Duyệt xong, không còn lỗi đỏ
    ktth --> dir: Duyệt xong, còn lỗi đỏ
    dir --> ready: Xác nhận cho xuất
    ktth --> returned: Trả lại
    returned --> ktth: Gửi lại
    ready --> issued: Khớp hoá đơn thật
    issued --> paid: Thu đủ tiền
    ready --> cancelled: Hủy
    paid --> [*]
    cancelled --> [*]
```

**Ghi chú**

- Sơ đồ gộp các bước duyệt theo tuyến vào một ô; thực tế kế hoạch lần lượt mang trạng thái của từng bước (bảng dưới).
- Ở mọi bước đang chờ, kể cả bước Giám đốc khối xác nhận, người duyệt trả lại được.
- Hủy được ở Nháp, Bị trả lại (người lập) và Chờ xuất (KTTH, Kế toán trưởng nhóm, Chủ tịch).
- Phiếu thu bị bỏ ghi sổ làm số đã thu giảm → Đã thu đủ tự quay về Đã xuất ở lần đồng bộ sau.
- Xử lý bổ sung hàng / đầu vào là vòng riêng gắn vào kế hoạch, không đổi trạng thái kế hoạch (xem 2.2).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | Người lập đang soạn; kế hoạch định kỳ do phần mềm tự lập cũng bắt đầu ở đây | `draft` | `save` · `generate()` · lập tự động từ hợp đồng |
| Chờ Giám đốc công ty | Đang chờ giám đốc phụ trách hợp đồng duyệt | `ctdir` | `submit` |
| Chờ Kế toán viên | Đang chờ kế toán viên của công ty tiếp nhận | `ktv` | `submit` · `decide` |
| Chờ KTTH | Đang chờ KTTH kiểm tra; KTTH sửa được kế hoạch ở bước này | `ktth` | `submit` · `decide` |
| Chờ Kế toán trưởng nhóm | Đang chờ Kế toán trưởng nhóm duyệt | `ktt` | `submit` · `decide` |
| Chờ CFO | Công ty không có kế toán duyệt, CFO duyệt thay | `cfo` | `submit` · `decide` |
| Chờ Giám đốc khối xác nhận | Còn lỗi đỏ, chờ Giám đốc khối xác nhận lý do cho xuất | `dir` (đánh dấu `confirm`) | `decide` (bước cuối) |
| Chờ Chủ tịch xác nhận | Như trên, khi công ty không có Giám đốc khối | `chair` (đánh dấu `confirm`) | `decide` (bước cuối) |
| Bị trả lại | Người duyệt đã trả lại; người lập sửa rồi gửi lại | `returned` | `decide` (trả lại) |
| Chờ xuất | Đã duyệt; kế toán xuất hoá đơn thật trên MISA meInvoice | `ready` | `decide` |
| Đã xuất | Phần mềm đã khớp được hoá đơn thật; đang theo dõi thu tiền | `issued` | `sync()` · `_allocate()` |
| Đã thu đủ | Tiền thu đã bằng giá trị hoá đơn | `paid` | `_allocate()` |
| Đã hủy | Kế hoạch bị hủy; không mở lại được | `cancelled` | `cancel` |

### 2.2. Xử lý bổ sung hàng / đầu vào

```mermaid
stateDiagram-v2
    state "Chờ bổ sung trong tháng" as pending
    state "Đã đủ trong tháng" as ok
    state "Quá hạn bổ sung" as overdue
    state "Đang hạch toán bổ sung" as handling
    state "Chờ hoá đơn đầu vào" as await_input
    state "Chờ duyệt điều chỉnh hoá đơn" as adj_pending
    state "Chờ lập hoá đơn điều chỉnh" as adjusting
    state "Chờ Chủ tịch duyệt gia hạn" as ext_pending
    state "Đã gia hạn" as extended
    state "Đã xử lý xong" as done
    [*] --> pending: Xác nhận cho xuất
    pending --> ok: Hết tháng đã đủ
    pending --> overdue: Hết tháng chưa đủ
    overdue --> handling: Chọn A hoặc B
    overdue --> adj_pending: Chọn C
    overdue --> ext_pending: Chọn D
    handling --> done: Đủ hàng, đầu vào (A)
    handling --> await_input: Đủ tồn kho (B)
    await_input --> done: Báo số hoá đơn mua
    adj_pending --> adjusting: Duyệt xong
    adjusting --> done: Báo số hoá đơn điều chỉnh
    ext_pending --> extended: Chủ tịch duyệt
```

**Ghi chú**

- Chỉ có ở kế hoạch được xác nhận cho xuất khi còn lỗi đỏ. Hạn bổ sung là ngày cuối tháng của kỳ xuất.
- Phần mềm kiểm tra lại hằng ngày. Quá hạn bổ sung mà hàng, đầu vào đã đủ → Đã xử lý xong.
- Đã gia hạn: đủ trong hạn gia hạn → Đã xử lý xong; hết hạn vẫn chưa đủ → về Quá hạn bổ sung, chỉ còn phương án C.
- Phương án C hoặc D không được duyệt → về Quá hạn bổ sung để KTTH chọn lại. Người không duyệt phải ghi lý do.
- Chọn phương án theo R13; quá 10 ngày làm việc chưa chọn thì báo Chủ tịch một lần.
- ⚠ Hiện hủy kế hoạch không dừng vòng này: kế hoạch Chờ xuất đã hủy vẫn bị kiểm tra cuối tháng, chuyển Quá hạn bổ sung và gửi nhắc.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ bổ sung trong tháng | Đã xác nhận cho xuất, chờ đủ hàng / đầu vào trước cuối tháng | `pending` |
| Đã đủ trong tháng | Hết tháng đã đủ, không cần xử lý | `ok` |
| Quá hạn bổ sung | Hết tháng chưa đủ, chờ KTTH chọn phương án | `overdue` |
| Đang hạch toán bổ sung | Đã chọn A hoặc B, chờ đủ hàng / đầu vào | `handling` |
| Chờ hoá đơn đầu vào | Phương án B: đã nhập kho tạm tính, chờ hoá đơn mua | `await_input` |
| Chờ duyệt điều chỉnh hoá đơn | Phương án C đang qua tuyến duyệt | `adj_pending` |
| Chờ lập hoá đơn điều chỉnh | C đã duyệt, chờ kế toán lập hoá đơn điều chỉnh / thay thế | `adjusting` |
| Chờ Chủ tịch duyệt gia hạn | Phương án D chờ Chủ tịch | `ext_pending` |
| Đã gia hạn | Chủ tịch đã duyệt gia hạn, chờ đủ trong hạn mới | `extended` |
| Đã xử lý xong | Xong theo A, B hoặc C | `done` |

**Phương án xử lý**

| Phương án | Nội dung | Mã |
|---|---|---|
| A | Đã có hàng hoặc đầu vào, chỉ chưa hạch toán: kế toán hạch toán bổ sung | `A` |
| B | Hàng đã về, nhà cung cấp chưa xuất hoá đơn: nhập kho tạm tính, chờ hoá đơn mua vào trong 30 ngày | `B` |
| C | Không giao hoặc giao thiếu: điều chỉnh giảm hoặc thay thế hoá đơn, duyệt Kế toán trưởng nhóm → Giám đốc khối → Chủ tịch | `C` |
| D | Xin gia hạn bổ sung tối đa 30 ngày từ hạn bổ sung, Chủ tịch duyệt, chỉ một lần | `D` |

## 3. Input & Output

**Input** – thông tin người lập nhập vào kế hoạch:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Không đổi được sau khi lập | `company_id` |
| Hợp đồng bán | Không | Phải là hợp đồng bán của chính công ty đó | `contract_id` |
| Đợt thanh toán | Không | Phải thuộc hợp đồng đã chọn | `term_id` |
| Tên khách hàng | Có | Tối đa 300 ký tự | `customer_name` |
| Mã số thuế khách hàng | Không | 10 hoặc 13 số; cá nhân dùng số định danh 12 số | `customer_tax` |
| Địa chỉ, email | Không | Tối đa 500 và 200 ký tự | `customer_address` · `customer_email` |
| Ngày dự kiến xuất | Có | Ngày hợp lệ; quyết định kỳ (tháng) của kế hoạch | `plan_date` · `period` |
| Hạn thanh toán | Không | Ghi số ngày sau ngày hoá đơn (0 đến 365) hoặc một ngày cụ thể | `due_days` · `due_date` |
| Hình thức thanh toán | Không | Chuyển khoản (mặc định), Tiền mặt, TM/CK, Bù trừ công nợ | `pay_method` |
| Công trình / dự án | Không | Mã công trình trong phần mềm kế toán, tối đa 50 ký tự | `project` |
| Dòng hàng hoá, dịch vụ | Có, ít nhất 1 dòng | Mỗi dòng có tên, thành tiền lớn hơn 0 (hoặc số lượng × đơn giá), thuế suất 10%, 8%, 5%, 0% hoặc không chịu thuế (mặc định 10%). Mã hàng chọn từ danh mục phần mềm kế toán; bán dịch vụ thì bỏ trống mã | `lines[]` |
| Tiền trước thuế, thuế, tổng | – | Phần mềm tự tính từ các dòng | `base` · `vat` · `total` |
| Ghi chú | Không | Tối đa 1.000 ký tự | `note` |

**Theo loại** – điểm khác nhau giữa các nguồn lập kế hoạch:

| | Lập tay | Đề nghị từ hợp đồng bán | Kỳ hợp đồng định kỳ | Xuất hoá đơn định kỳ |
|---|---|---|---|---|
| Mã nguồn | `manual` · `contract` | `contract_req` · `power` · `rooftop` | `contract_period` | `recurring` |
| Ai lập | Kế toán viên, KTTH | Người phụ trách hoặc người quản lý hợp đồng; theo chỉ số điện: người nhập số liệu kỳ | Phần mềm tự lập nháp khi đến kỳ | Phần mềm tự lập nháp từng tháng, đến hết tháng sau, theo khai báo của kế toán |
| Sửa, gửi, hủy | Người lập | Người lập hoặc người phụ trách / quản lý hợp đồng | Người phụ trách / quản lý hợp đồng | Người khai báo định kỳ |
| Qua Giám đốc công ty | Không | Có | Không, nếu đúng số tiền kỳ | Không |
| Bước Kế toán viên tiếp nhận | Không | Có | Có | Không |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Kết quả kiểm tra trước khi xuất | Khi gửi và lại ở bước duyệt cuối | Hiện trên kế hoạch: lỗi đỏ phải xác nhận, cảnh báo vàng để tham khảo | `check_json` |
| Thông báo chờ duyệt | Khi gửi và mỗi lần chuyển bước | Người duyệt của bước tiếp theo | `_notify()` |
| Thông báo kết quả | Khi duyệt xong, xác nhận cho xuất hoặc bị trả lại | Người lập | `_notify()` |
| File nhập khẩu meInvoice | Kế toán chọn các kế hoạch Chờ xuất và tải | Đúng mẫu "Hoá đơn GTGT 1 thuế suất" của MISA meInvoice, kèm trang đối chiếu số thứ tự ↔ mã kế hoạch KH-số | `meinvoice_xlsx()` |
| File mẫu Bán hàng AMIS | Như trên, nếu chọn mẫu AMIS Kế toán | 52 cột mẫu Bán hàng; tự điền tài khoản 131, 5111 hoặc 5113, 33311, 632, 1561 | `misa_xlsx()` |
| Trạng thái Đã xuất và số hoá đơn thật | Khi phần mềm khớp được hoá đơn đầu ra | Ghi lên kế hoạch, kèm chênh lệch nếu có | `inv_serial` · `inv_no` |
| Hoá đơn ngoài kế hoạch | Hoá đơn thật không khớp được kế hoạch nào | Danh sách "Ngoài kế hoạch" và cảnh báo trên Dashboard | `sinv_outside` |
| Số đã thu, hạn và số ngày quá hạn | Mỗi lần đồng bộ | Thẻ "Theo dõi thu tiền" | `paid` · `due_of()` |
| Dashboard doanh thu và phải thu | Chủ tịch, Giám đốc khối, CFO, Kiểm soát nội bộ, Kế toán trưởng nhóm mở | Kế hoạch – đã xuất tháng này, phải thu, tuổi nợ (đến 30, 31–60, 61–90, trên 90 ngày), dự báo tiền vào 3 tháng, các cảnh báo, ngoại lệ 3 tháng theo người | `summary()` |
| Thông báo quá hạn bổ sung, nhắc chọn phương án | Theo lịch kiểm tra hằng ngày | KTTH, Kế toán trưởng nhóm, Giám đốc khối; quá 10 ngày làm việc thì báo Chủ tịch | `_recheck()` |
| Lịch sử | Mỗi thao tác của người và của phần mềm | Trên kế hoạch | `sinv_events` |


## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Người lập không được tự duyệt kế hoạch của mình.
- **R2** Chỉ người duyệt của bước hiện tại được duyệt hoặc trả lại; trả lại phải ghi lý do.
- **R3** Tuyến duyệt được xác định lại mỗi lần gửi.
  - Bước Kế toán viên tiếp nhận chỉ có khi công ty có kế toán viên khác người lập. KTTH tiếp nhận thay được; khi đó bỏ bước KTTH kiểm tra.
  - Công ty chưa có KTTH hoặc Kế toán trưởng nhóm thì bỏ bước tương ứng.
  - Giám đốc công ty là giám đốc phụ trách hợp đồng; chưa gán thì là các giám đốc của công ty. Chủ tịch duyệt thay được ở bước này.
- **R4** Phần mềm kiểm tra trước khi xuất lúc gửi và lại ở bước duyệt cuối, với số liệu mới nhất (kể cả khi KTTH vừa sửa số tiền).
  - Lỗi đỏ: âm kho (bán nhiều hơn tồn kho xuất được tại ngày xuất, đã trừ phiếu xuất còn nháp), chưa có đầu vào (mặt hàng chưa từng nhập kho hoặc mua vào đến ngày xuất), mã hàng không có trong danh mục, công trình chưa có chi phí đầu vào, vượt giá trị hợp đồng, trùng đợt hoặc trùng kỳ.
  - Cảnh báo vàng (chỉ để lưu ý): bán dưới giá vốn, mã công trình không có trong phần mềm kế toán.
- **R5** Kế hoạch còn lỗi đỏ ở bước cuối:
  - Chỉ chuyển Chờ xuất khi Giám đốc khối (không có thì Chủ tịch) xác nhận và ghi lý do. Đã xác nhận thì vào Chờ xuất ngay, không kiểm tra lại.
  - Phải đủ hàng và đầu vào trước ngày cuối tháng của kỳ xuất; nếu không, xử lý theo 2.2.
- **R6** Tổng các kế hoạch đang duyệt, chờ xuất, đã xuất của một hợp đồng không được vượt giá trị hợp đồng (không tính nháp, bị trả lại, đã hủy); vượt là lỗi đỏ.
- **R7** Mỗi đợt thanh toán của hợp đồng, và mỗi tháng của một khai báo định kỳ, chỉ có một kế hoạch chưa hủy.
- **R8** Phần mềm khớp hoá đơn thật (hoá đơn đầu ra đã phát hành, lấy từ cổng thuế hoặc hoá đơn bán đã ghi sổ bên kế toán) với kế hoạch Chờ xuất:
  - Cùng người mua (cùng mã số thuế, không có thì cùng tên), ngày hoá đơn trong khoảng 20 ngày trước đến 45 ngày sau ngày dự kiến, số tiền lệch không quá 1.000 đồng.
  - Không tìm được thì nhận hoá đơn lệch không quá 10%, ghi rõ chênh lệch. Lệch quá 10% thì không khớp, nằm ở danh sách Ngoài kế hoạch.
  - Khớp tối đa 5 phút một lần cho mỗi công ty, khi mở trang và theo lịch chạy nền.
- **R9** Mỗi hoá đơn thật chỉ khớp với một kế hoạch. Cùng khách có nhiều kế hoạch gần ngày nhau thì ưu tiên số tiền gần nhất, rồi ngày sớm nhất.
- **R10** Tiền thu chỉ tính từ phiếu Thu tiền khách hàng đã ghi sổ.
  - Phiếu ghi số hoá đơn thì trừ vào đúng hoá đơn đó.
  - Phiếu chọn hợp đồng thì trừ vào các hoá đơn của hợp đồng; còn lại trừ theo tên khách hàng, hoá đơn cũ trước.
  - Phiếu ghi ngày trước ngày hoá đơn chỉ trừ được khi ghi đúng số hoá đơn.
- **R11** Hạn thanh toán bằng ngày hoá đơn thật cộng số ngày theo hợp đồng, trừ khi người lập ghi ngày cụ thể.
- **R12** Hủy phải ghi lý do, trừ khi kế hoạch còn ở Nháp. Kế hoạch đang chờ duyệt không hủy được, phải được trả lại trước. Kế hoạch đã xuất không hủy được.
- **R13** Phương án xử lý bổ sung (2.2) phải chọn trong 5 ngày làm việc sau hạn và phải ghi căn cứ. Gia hạn (D) đến ngày sau hôm nay, tối đa 30 ngày từ hạn bổ sung, chỉ một lần; đã gia hạn thì chỉ còn phương án C.
- **R14** Phương án C chỉ xong khi số hoá đơn điều chỉnh / thay thế có trên cổng thuế hoặc sổ kế toán. ⚠ Hiện phần mềm kế toán không kết nối được thì không đối chiếu, vẫn báo xong được.
- **R15** Kết quả của chức năng này được dùng ở chức năng khác:
  - Hợp đồng lấy hoá đơn đã xuất để tính đã xuất, phân bổ doanh thu theo năm; hợp đồng đã có hoá đơn không đổi được công ty ký.
  - Kế hoạch nguồn tháng lấy các khoản dự kiến thu theo kế hoạch xuất hoá đơn để lập nguồn tiền vào.
  - Đánh giá hiệu quả tính điểm lỗi cho KTTH và Giám đốc khối khi hoá đơn xác nhận cho xuất bị quá hạn bổ sung, phải điều chỉnh hoặc xin gia hạn.

**Edge case**

*Khi lập, gửi và duyệt*

- **E1** Công ty đang tạm ngừng kinh doanh vào ngày dự kiến xuất → không gửi được.
- **E2** Phần mềm kế toán chưa kết nối hoặc lỗi khi kiểm tra → phải chặn hoặc buộc xác nhận như lỗi đỏ. ⚠ Hiện chỉ ghi cảnh báo vàng "chưa kiểm tra được", kế hoạch vẫn qua thẳng Chờ xuất mà không ai kiểm tra tồn kho, đầu vào.
- **E3** Hai người cùng bấm duyệt một bước → chỉ lần đầu có hiệu lực. ⚠ Hiện có thể nhảy hai bước hoặc ghi hai dòng lịch sử.

*Khi khớp hoá đơn và thu tiền*

- **E4** Hoá đơn đã khớp bị hủy hoặc thay thế trên cổng thuế → phần mềm cảnh báo trên Dashboard và lịch sử. ⚠ Hiện kế hoạch vẫn giữ Đã xuất / Đã thu đủ với số hoá đơn cũ và vẫn tính vào doanh thu, phải thu.
- **E5** Kế toán đã tải file nhập khẩu nhưng chưa phát hành trên MISA → kế hoạch vẫn ở Chờ xuất; quá ngày dự kiến thì hiện cảnh báo "quá ngày chưa xuất".
- **E6** Kế hoạch có nhiều thuế suất → không đưa vào file meInvoice (mẫu chỉ một thuế suất), được liệt kê trong file để kế toán lập tay. Dòng chưa có mã hàng được liệt kê ở file AMIS vì AMIS bắt buộc mã hàng.

*Định kỳ*

- **E7** Khai báo định kỳ có tháng bắt đầu trong quá khứ → phần mềm lập nháp bù cho mọi tháng từ tháng bắt đầu đến hết tháng sau.
- **E8** Sửa hoặc ngừng khai báo định kỳ → chỉ áp dụng cho các tháng chưa lập; nháp đã lập giữ nguyên.
- **E9** Lịch chạy nền và người dùng mở trang cùng lúc → mỗi tháng chỉ có một nháp (R7). ⚠ Hiện có thể sinh hai nháp cùng tháng.
- **E10** Tắt kiểm tra kế toán tự động → lịch chạy nền vẫn phải chạy. ⚠ Hiện kế hoạch định kỳ, khớp hoá đơn và kiểm tra cuối tháng chỉ chạy khi có người mở trang.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người phụ trách hợp đồng bán, người quản lý hợp đồng của công ty | Lập, sửa, gửi, hủy đề nghị xuất hoá đơn ở thẻ Thanh toán của hợp đồng (Nháp, Bị trả lại) khi hợp đồng đang thực hiện hoặc đã chấm dứt; xem các đề nghị của hợp đồng | `executor_id` · `contract_mgr` |
| Kế toán viên | Lập kế hoạch, khai báo định kỳ cho công ty mình; tiếp nhận ở bước Kế toán viên; tải file nhập khẩu; chỉ xem kế hoạch mình lập hoặc của hợp đồng mình phụ trách | `staff` |
| KTTH | Như kế toán viên, xem mọi kế hoạch của công ty mình; duyệt và sửa ở bước KTTH; tiếp nhận thay kế toán viên; hủy kế hoạch Chờ xuất; chọn phương án xử lý bổ sung và báo xong | `chief_accountant` |
| Kế toán trưởng nhóm | Duyệt ở bước Kế toán trưởng nhóm và bước duyệt điều chỉnh hoá đơn; hủy kế hoạch Chờ xuất; chọn phương án xử lý bổ sung; xem Dashboard | `group_chief` |
| Giám đốc công ty | Duyệt hoặc trả lại đề nghị từ hợp đồng mình phụ trách | `director_id` |
| Giám đốc khối | Xác nhận cho xuất khi còn lỗi đỏ; duyệt điều chỉnh hoá đơn; xem kế hoạch và Dashboard của công ty mình | `director` |
| Chủ tịch | Xác nhận thay khi công ty không có Giám đốc khối; duyệt thay Giám đốc công ty; duyệt điều chỉnh hoá đơn ở bước cuối và duyệt gia hạn; hủy kế hoạch Chờ xuất; xem tất cả | `chairman` |
| CFO | Duyệt khi công ty không có kế toán duyệt; xem tất cả, xem Dashboard | `cfo` |
| Kiểm soát nội bộ | Xem tất cả, xem Dashboard | `auditor` |
| Ngân quỹ, Kế toán ngân sách | Chỉ xem kế hoạch | `treasury` · `budget` |


## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** | |
| ├ Xuất hóa đơn & thu tiền › tab Cần xử lý | Duyệt, trả lại, xác nhận cho xuất, chọn phương án bổ sung |
| ├ Xuất hóa đơn & thu tiền › tab Kế hoạch | Lập, sửa, gửi, hủy |
| ├ Xuất hóa đơn & thu tiền › tab Chờ xuất | Tải file meInvoice, AMIS |
| ├ Xuất hóa đơn & thu tiền › tab Theo dõi thu tiền | Xem |
| ├ Xuất hóa đơn & thu tiền › tab Ngoài kế hoạch | Xem |
| └ Xuất hóa đơn & thu tiền › tab Định kỳ | Khai báo định kỳ |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập tay, tải file nhập khẩu | Kế toán viên | Được giao công ty VHS | test.ketoan |
| Người phụ trách hợp đồng bán (lập đề nghị từ hợp đồng) | Phụ trách hợp đồng | Là người phụ trách của hợp đồng bán của VHS | test.phutrachhd |
| Người quản lý hợp đồng (lập, sửa, gửi đề nghị từ hợp đồng) | Quản lý hợp đồng | Là người quản lý của hợp đồng đó | test.qlhd |
| Giám đốc công ty (đề nghị từ hợp đồng) | Giám đốc khối | Là giám đốc phụ trách hợp đồng; hợp đồng chưa gán thì là giám đốc của VHS | test.giamdoc |
| Kế toán viên tiếp nhận (đề nghị từ hợp đồng) | Kế toán viên | Được giao công ty VHS; có quyền lập Thu Chi & Vay nợ hoặc Thanh toán đối tác; khác người lập | test.ketoan |
| KTTH kiểm tra, sửa, hủy kế hoạch Chờ xuất, chọn phương án bổ sung | KTTH – Phụ trách kế toán | Được giao công ty VHS | test.ktth |
| Kế toán trưởng nhóm | Kế toán trưởng nhóm | Được giao công ty VHS | test.kttruong |
| Giám đốc khối xác nhận khi còn lỗi đỏ, duyệt điều chỉnh hóa đơn | Giám đốc khối | Được giao công ty VHS | test.giamdoc |
| Chủ tịch duyệt điều chỉnh hóa đơn (bước cuối), duyệt gia hạn | Chủ tịch | – | test.chutich |
| CFO duyệt thay khi công ty không có KTTH và Kế toán trưởng nhóm | Giám đốc tài chính (CFO) | Công ty không có KTTH, Kế toán trưởng nhóm | test.ketoan.dp lập kế hoạch cho công ty DP (DP không có KTTH, Kế toán trưởng nhóm); test.cfo duyệt thay |
| Chủ tịch xác nhận thay khi công ty không có Giám đốc khối | Chủ tịch | Công ty không có Giám đốc khối | Kế hoạch của công ty MPN (lập bằng test.ketoan.mpn; MPN chưa giao Giám đốc); test.chutich xác nhận thay |
| Người chỉ xem | Ngân quỹ – Thanh toán, Kế toán ngân sách, Kiểm soát nội bộ | – | test.nganquy, test.ktngansach, test.ksnb |

**Kịch bản thử nhanh:**

1. **Chuẩn bị:** ở máy local VHS chưa có hợp đồng nào, nên kịch bản dưới thử luồng lập tay. Muốn thử luồng từ hợp đồng, trước hết lập một hợp đồng bán của VHS đã duyệt ký với người phụ trách test.phutrachhd, người quản lý test.qlhd, giám đốc test.giamdoc (xem tài liệu Quản lý hợp đồng).
2. Đăng nhập test.ketoan → Nghiệp vụ › Xuất hóa đơn & thu tiền › tab Kế hoạch → lập kế hoạch cho VHS: tên khách hàng bất kỳ, ngày dự kiến xuất trong tháng này, một dòng dịch vụ không mã hàng, 10.000.000 đồng, thuế 10% → Gửi. Mong đợi: Chờ KTTH, kết quả kiểm tra hiện trên kế hoạch.
3. test.ktth vào tab Cần xử lý → thử Trả lại không ghi lý do → bị chặn; Duyệt. Sau đó test.kttruong duyệt. Mong đợi: Chờ xuất nếu không còn lỗi đỏ; nếu còn lỗi đỏ thì sang Chờ Giám đốc khối xác nhận, test.giamdoc xác nhận kèm lý do → Chờ xuất.
4. test.ketoan vào tab Chờ xuất → chọn kế hoạch → tải file nhập khẩu meInvoice. Mong đợi: tệp Excel đúng mẫu "Hoá đơn GTGT 1 thuế suất", có trang đối chiếu số thứ tự với mã kế hoạch.
5. test.ktth hủy kế hoạch ở Chờ xuất, ghi lý do. Mong đợi: Đã hủy. Bước Đã xuất và Đã thu đủ cần hóa đơn thật trên phần mềm Kế toán nên không thử được với dữ liệu local hiện có.
