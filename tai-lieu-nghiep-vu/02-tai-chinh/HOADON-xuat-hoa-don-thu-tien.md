# Xuất hoá đơn & thu tiền `HOADON`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 30/11/2026 và 01/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/salesinv.py`, `Timori-ke-toan-app/salesplan.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Trước khi kế toán xuất hoá đơn bán hàng thật trên MISA meInvoice, TIMORI ONE lập một kế hoạch xuất hoá đơn cho từng lần xuất: bán cho ai, bao nhiêu tiền, dự kiến ngày nào, hạn thu tiền khi nào. Kế hoạch được kế toán duyệt và được phần mềm kế toán kiểm tra tồn kho, đầu vào trước khi xuất. Sau khi xuất, phần mềm tự khớp với hoá đơn thật, theo dõi tiền khách hàng trả và nhắc khi quá hạn. Kết quả là lãnh đạo thấy được kế hoạch doanh thu, hoá đơn đã xuất, số còn phải thu và tuổi nợ của từng công ty.

**Yêu cầu kỹ thuật:** Phần mềm tự khớp hoá đơn thật và tiền thu tối đa 5 phút một lần cho mỗi công ty (khi mở trang và theo lịch chạy nền). Cần kết nối phần mềm kế toán để kiểm tra tồn kho, đầu vào và lấy hoá đơn đầu ra. Chưa có số liệu về khối lượng kế hoạch.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người phụ trách hợp đồng / kế toán lập kế hoạch, gửi"] --> B{"Duyệt theo tuyến"}
    B -- "Trả lại" --> A
    B -- "Còn cảnh báo đỏ" --> C{"Giám đốc khối xác nhận cho xuất"}
    C -- "Trả lại" --> A
    B -- "Duyệt xong" --> D
    C -- "Xác nhận, ghi lý do" --> D
    subgraph MISA["MISA meInvoice"]
        D["Kế toán tải file, xuất hoá đơn thật"]
    end
    D --> E["Khách hàng trả tiền, kế toán lập phiếu Thu tiền khách hàng"]
    E --> F(["Kết thúc"])
```

Người phụ trách hợp đồng bán, kế toán viên hoặc KTTH lập kế hoạch xuất hoá đơn và gửi duyệt. Kế hoạch đi qua các bước kế toán theo tuyến (bảng dưới). Ở bước cuối, phần mềm kiểm tra lại; nếu còn cảnh báo đỏ (âm kho, chưa có đầu vào, vượt giá trị hợp đồng…), kế hoạch phải được Giám đốc khối xác nhận kèm lý do mới được xuất. Khi kế hoạch ở "Chờ xuất", kế toán tải file nhập khẩu và phát hành hoá đơn thật trên MISA meInvoice. Phần mềm tự nhận ra hoá đơn thật đã phát hành, chuyển kế hoạch sang "Đã xuất", rồi trừ dần tiền khách trả qua phiếu Thu tiền khách hàng cho đến khi "Đã thu đủ".

Nếu kế hoạch được xác nhận cho xuất khi chưa đủ hàng hoặc đầu vào, đến hết tháng của kỳ xuất mà vẫn chưa đủ thì kế toán phải chọn phương án xử lý (mục 2, phần Xử lý bổ sung).

**Tuyến duyệt**

Tuyến duyệt phụ thuộc vào nguồn lập kế hoạch và người có mặt ở công ty:

| Nguồn lập | Các bước duyệt | Mã |
|---|---|---|
| Lập từ thẻ Thanh toán của hợp đồng bán, từ kỳ hợp đồng định kỳ hoặc từ chỉ số điện | Giám đốc công ty → Kế toán viên tiếp nhận → KTTH → Kế toán trưởng nhóm | `ctdir → ktv → ktth → ktt` |
| Kỳ hợp đồng định kỳ có số tiền đúng số tiền kỳ đã duyệt khi ký (lệch không quá 5 đồng) | Bỏ bước Giám đốc công ty | `ktv → ktth → ktt` |
| Kế toán viên lập ở màn hình Xuất hoá đơn & thu tiền | KTTH → Kế toán trưởng nhóm | `ktth → ktt` |
| KTTH tự lập | Kế toán trưởng nhóm | `ktt` |
| Công ty không có KTTH và Kế toán trưởng nhóm | CFO | `cfo` |
| Bước cuối còn cảnh báo đỏ | Thêm bước Giám đốc khối xác nhận (không có Giám đốc khối thì Chủ tịch) | `dir` · `chair` |

- Bước Kế toán viên tiếp nhận chỉ có khi công ty có kế toán viên khác người lập. KTTH có thể tiếp nhận thay kế toán viên; khi đó bước KTTH kiểm tra được bỏ qua.
- Công ty chưa có KTTH hoặc chưa có Kế toán trưởng nhóm thì bỏ bước tương ứng.
- Giám đốc công ty là giám đốc phụ trách hợp đồng; chưa gán thì là các giám đốc của công ty. Chủ tịch duyệt thay được ở bước này.

## 2. Sơ đồ trạng thái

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

Sơ đồ gộp các bước duyệt theo tuyến vào một ô; thực tế kế hoạch lần lượt mang trạng thái của từng bước (bảng dưới). Ở mọi bước đang chờ, người duyệt có thể trả lại. Người lập có thể hủy khi kế hoạch ở Nháp hoặc Bị trả lại; KTTH, Kế toán trưởng nhóm, Chủ tịch hủy được cả kế hoạch Chờ xuất. Nếu phiếu thu bị bỏ ghi sổ làm số đã thu giảm, kế hoạch Đã thu đủ tự quay về Đã xuất.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | Người lập đang soạn; kế hoạch định kỳ do phần mềm tự lập cũng bắt đầu ở đây | `draft` |
| Chờ Giám đốc công ty | Đang chờ giám đốc phụ trách hợp đồng duyệt | `ctdir` |
| Chờ Kế toán viên | Đang chờ kế toán viên của công ty tiếp nhận | `ktv` |
| Chờ KTTH | Đang chờ KTTH kiểm tra; KTTH sửa được kế hoạch ở bước này | `ktth` |
| Chờ Kế toán trưởng nhóm | Đang chờ Kế toán trưởng nhóm duyệt | `ktt` |
| Chờ CFO | Công ty không có kế toán duyệt, CFO duyệt thay | `cfo` |
| Chờ Giám đốc khối xác nhận | Còn cảnh báo đỏ, chờ Giám đốc khối xác nhận lý do cho xuất | `dir` (đánh dấu `confirm`) |
| Chờ Chủ tịch xác nhận | Như trên, khi công ty không có Giám đốc khối | `chair` (đánh dấu `confirm`) |
| Bị trả lại | Người duyệt đã trả lại; người lập sửa rồi gửi lại | `returned` |
| Chờ xuất | Đã duyệt; kế toán xuất hoá đơn thật trên MISA meInvoice | `ready` |
| Đã xuất | Phần mềm đã khớp được hoá đơn thật; đang theo dõi thu tiền | `issued` |
| Đã thu đủ | Tiền thu đã bằng giá trị hoá đơn | `paid` |
| Đã hủy | Kế hoạch bị hủy; không mở lại được | `cancelled` |

**Xử lý bổ sung hàng / đầu vào** – vòng trạng thái riêng, chỉ có ở kế hoạch đã được Giám đốc khối xác nhận cho xuất khi còn cảnh báo đỏ:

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

Khi đang Quá hạn bổ sung mà hàng, đầu vào đã đủ, phần mềm tự chuyển Đã xử lý xong. Đã gia hạn mà đủ trong hạn gia hạn thì cũng xong; hết hạn gia hạn vẫn chưa đủ thì quay về Quá hạn bổ sung và chỉ còn phương án C. Khi phương án C hoặc D không được duyệt, kế hoạch quay về Quá hạn bổ sung để KTTH chọn lại.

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

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Người lập không được tự duyệt kế hoạch của mình.
- **R2** Chỉ người duyệt của bước hiện tại mới được duyệt hoặc trả lại; trả lại phải ghi lý do.
- **R3** Chỉ người lập (với kế hoạch từ hợp đồng: cả người phụ trách và người quản lý hợp đồng) được sửa và gửi, khi kế hoạch ở Nháp hoặc Bị trả lại. KTTH được sửa khi kế hoạch đang chờ mình kiểm tra.
- **R4** Tuyến duyệt được xác định lại mỗi lần gửi.
- **R5** Phần mềm kiểm tra trước khi xuất ở cả lúc gửi và bước duyệt cuối. Lỗi đỏ gồm: âm kho, chưa có đầu vào, mã hàng không có trong danh mục, công trình chưa có chi phí đầu vào, vượt giá trị hợp đồng, trùng đợt hoặc trùng kỳ. Cảnh báo vàng gồm: bán dưới giá vốn, mã công trình không có trong phần mềm kế toán.
- **R6** Kế hoạch còn lỗi đỏ ở bước cuối chỉ được chuyển Chờ xuất khi Giám đốc khối (không có thì Chủ tịch) xác nhận và ghi lý do.
- **R7** Kế hoạch được xác nhận cho xuất khi còn lỗi đỏ phải đủ hàng và đầu vào trước ngày cuối tháng của kỳ xuất.
- **R8** Tổng các kế hoạch đang duyệt, chờ xuất, đã xuất của một hợp đồng không được vượt giá trị hợp đồng (không tính nháp, bị trả lại, đã hủy); nếu vượt là lỗi đỏ.
- **R9** Mỗi đợt thanh toán của hợp đồng, và mỗi tháng của một khai báo định kỳ, chỉ có một kế hoạch chưa hủy.
- **R10** Phần mềm khớp hoá đơn thật với kế hoạch Chờ xuất khi cùng người mua (cùng mã số thuế, không có thì cùng tên), ngày hoá đơn trong khoảng 20 ngày trước đến 45 ngày sau ngày dự kiến, và số tiền lệch không quá 1.000 đồng. Không tìm được thì nhận hoá đơn lệch không quá 10%, ghi rõ chênh lệch.
- **R11** Mỗi hoá đơn thật chỉ khớp với một kế hoạch.
- **R12** Tiền thu chỉ tính từ phiếu Thu tiền khách hàng đã ghi sổ. Phiếu ghi số hoá đơn thì trừ vào đúng hoá đơn đó; phiếu chọn hợp đồng thì trừ vào các hoá đơn của hợp đồng; còn lại trừ theo tên khách hàng, hoá đơn cũ trước.
- **R13** Hạn thanh toán bằng ngày hoá đơn thật cộng số ngày theo hợp đồng, trừ khi người lập ghi ngày cụ thể.
- **R14** Hủy kế hoạch phải ghi lý do, trừ khi kế hoạch còn ở Nháp. Kế hoạch đã xuất không hủy được.
- **R15** Phương án xử lý bổ sung phải chọn trong 5 ngày làm việc sau hạn và phải ghi căn cứ. Đã gia hạn một lần thì chỉ còn phương án C.
- **R16** Phương án C chỉ xong khi số hoá đơn điều chỉnh / thay thế có trên cổng thuế hoặc sổ kế toán.
- **R17** Mọi thao tác trên kế hoạch đều được ghi vào lịch sử.

**Edge case**

*Khi lập, gửi và duyệt*

- **E1** Công ty đang tạm ngừng kinh doanh vào ngày dự kiến xuất → phần mềm chặn gửi.
- **E2** Phần mềm kế toán chưa kết nối hoặc lỗi khi kiểm tra → phải chặn hoặc buộc xác nhận như lỗi đỏ (R5). ⚠ Hiện phần mềm chỉ ghi cảnh báo vàng "chưa kiểm tra được", nên kế hoạch vẫn qua thẳng Chờ xuất mà không ai kiểm tra tồn kho, đầu vào.
- **E3** KTTH sửa số tiền khi đang kiểm tra → bước cuối kiểm tra lại với số mới (R5).
- **E4** Kế hoạch đang chờ duyệt mà người lập muốn hủy → phải nhờ người duyệt trả lại rồi mới hủy được (R14).
- **E5** Hai người cùng bấm duyệt một bước → chỉ lần đầu có hiệu lực. ⚠ Hiện phần mềm chưa chặn trường hợp này nên có thể nhảy hai bước hoặc ghi hai dòng lịch sử.
- **E6** Giám đốc khối đã xác nhận cho xuất → kế hoạch vào Chờ xuất ngay, không kiểm tra lại (R6).

*Khi khớp hoá đơn và thu tiền*

- **E7** Cùng khách có hai kế hoạch gần ngày nhau → mỗi hoá đơn thật chỉ khớp một kế hoạch, ưu tiên số tiền gần nhất rồi ngày sớm nhất (R11).
- **E8** Hoá đơn thật khác hẳn số tiền kế hoạch (lệch quá 10%) → không khớp, nằm ở danh sách Ngoài kế hoạch (R10).
- **E9** Hoá đơn đã khớp bị hủy hoặc thay thế trên cổng thuế → phần mềm cảnh báo trên Dashboard và lịch sử. ⚠ Hiện kế hoạch vẫn giữ Đã xuất / Đã thu đủ với số hoá đơn cũ và vẫn tính vào doanh thu, phải thu.
- **E10** Phiếu thu ghi ngày trước ngày hoá đơn → chỉ trừ được khi phiếu ghi đúng số hoá đơn (R12).
- **E11** Kế toán bỏ ghi sổ một phiếu thu → lần đồng bộ sau tính lại, kế hoạch có thể quay từ Đã thu đủ về Đã xuất.
- **E12** Kế toán đã tải file nhập khẩu nhưng chưa phát hành trên MISA → kế hoạch vẫn ở Chờ xuất; quá ngày dự kiến thì hiện cảnh báo "quá ngày chưa xuất".
- **E13** Kế hoạch có nhiều thuế suất → không đưa vào file meInvoice (mẫu chỉ một thuế suất), được liệt kê trong file để kế toán lập tay. Dòng chưa có mã hàng được liệt kê ở file AMIS vì AMIS bắt buộc mã hàng.

*Định kỳ và xử lý bổ sung*

- **E14** Khai báo định kỳ có tháng bắt đầu trong quá khứ → phần mềm lập nháp bù cho mọi tháng từ tháng bắt đầu đến hết tháng sau.
- **E15** Sửa hoặc ngừng khai báo định kỳ → chỉ áp dụng cho các tháng chưa lập; nháp đã lập giữ nguyên.
- **E16** Lịch chạy nền và người dùng mở trang cùng lúc → mỗi tháng chỉ có một nháp (R9). ⚠ Hiện việc lập nháp không có khoá và cơ sở dữ liệu không chặn trùng, nên có thể sinh hai nháp cùng tháng.
- **E17** Hết tháng, hàng đã đủ trước khi KTTH chọn phương án → phần mềm tự chuyển Đã xử lý xong.
- **E18** Quá hạn chọn phương án → nhắc hằng ngày KTTH, Kế toán trưởng nhóm, Giám đốc khối; quá 10 ngày làm việc → báo Chủ tịch một lần (R15).
- **E19** Gia hạn đến ngày quá 30 ngày từ hạn bổ sung hoặc không sau hôm nay → phần mềm chặn.
- **E20** Lịch chạy nền chỉ hoạt động khi bật kiểm tra kế toán tự động. ⚠ Hiện nếu tắt chức năng này, kế hoạch định kỳ, khớp hoá đơn và kiểm tra cuối tháng chỉ chạy khi có người mở trang.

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

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Kế hoạch xuất hoá đơn | Bản ghi một lần xuất hoá đơn dự kiến, trên màn hình hợp đồng gọi là "đề nghị xuất hoá đơn" | `sinv_plans` |
| Lỗi đỏ, cảnh báo vàng | Kết quả kiểm tra trước khi xuất; lỗi đỏ phải được xác nhận mới xuất, cảnh báo vàng chỉ để lưu ý | `level='err'` · `level='warn'` |
| Âm kho | Số lượng bán lớn hơn tồn kho có thể xuất tại ngày xuất, đã trừ các phiếu xuất còn nháp | `neg` |
| Chưa có đầu vào | Mặt hàng chưa từng được nhập kho hoặc mua vào đến ngày xuất | `noinput` |
| Hoá đơn thật | Hoá đơn đầu ra đã phát hành, lấy từ cổng thuế hoặc hoá đơn bán đã ghi sổ bên kế toán | `out-invoices` |
| Hoá đơn ngoài kế hoạch | Hoá đơn thật không khớp được với kế hoạch nào | `sinv_outside` |
| Quá hạn bổ sung | Đã hết tháng của kỳ xuất mà vẫn chưa đủ hàng hoặc đầu vào cho hoá đơn đã xác nhận cho xuất | `overdue` |
| Tuổi nợ | Số ngày đã quá hạn thanh toán của phần tiền còn phải thu | `overdue_days` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| MST | Mã số thuế | `customer_tax` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Phần mềm kế toán | Cung cấp danh mục hàng hoá, công trình để chọn; kiểm tra tồn kho, đầu vào, giá vốn, chi phí công trình trước khi xuất; cung cấp hoá đơn đầu ra thật (quét cổng thuế và hoá đơn bán đã ghi sổ) để khớp |
| Quản lý hợp đồng | Người phụ trách hợp đồng bán lập đề nghị xuất hoá đơn theo đợt thanh toán; kỳ hợp đồng định kỳ tự lập nháp; giá trị hợp đồng dùng để chặn xuất vượt. Ngược lại, hợp đồng lấy hoá đơn đã xuất để tính đã xuất, phân bổ doanh thu theo năm và không cho đổi công ty ký của hợp đồng đã có hoá đơn |
| Kỳ sản lượng hợp đồng điện | Sau khi chỉ số điện được xác nhận, lập đề nghị xuất hoá đơn tiền điện của kỳ |
| Chứng từ thu chi | Phiếu Thu tiền khách hàng đã ghi sổ là căn cứ tính tiền đã thu |
| Xuất hoá đơn điện tử (EasyInvoice) | Đẩy hoá đơn nháp sang phần mềm hoá đơn điện tử; mô tả ở tài liệu riêng |
| Kế hoạch nguồn tháng | Lấy các khoản dự kiến thu theo kế hoạch xuất hoá đơn để lập nguồn tiền vào của tháng |
| Việc chờ tôi duyệt | Liệt kê kế hoạch đang chờ từng người duyệt, kể cả duyệt điều chỉnh hoá đơn và gia hạn |
| Đánh giá hiệu quả | Tính điểm lỗi cho KTTH và Giám đốc khối khi hoá đơn xác nhận cho xuất bị quá hạn bổ sung, phải điều chỉnh hoặc xin gia hạn |
| Tạm ngừng kinh doanh | Chặn gửi kế hoạch khi công ty đang tạm ngừng |
