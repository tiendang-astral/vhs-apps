# Giá thành công trình, dự án `GIATHANH`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Thông tư 99/2025/TT-BTC; mã nguồn `Timori-ke-toan-app/costing.mjs` (kiểm thử `test-gia-thanh.mjs`) · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Cuối mỗi tháng, phần mềm kế toán gom chi phí sản xuất, kinh doanh (TK 621, 622, 623, 627) về từng công trình, dự án hoặc lệnh sản xuất, phân bổ phần chi phí chung chưa gắn công trình, rồi kết chuyển sang giá vốn (TK 632) hoặc nhập kho thành phẩm (TK 155) theo phương pháp đã chọn cho từng công trình. Kế toán viên xem bản tính trước, Kế toán trưởng bấm tính và ghi sổ. Kết quả là một chứng từ giá thành của tháng, bảng tính giá thành và bảng theo dõi chi phí, dở dang, lãi gộp, mức dùng dự toán của từng công trình. Bước này phải làm xong trước khi kết chuyển xác định kết quả kinh doanh.

**Yêu cầu kỹ thuật:** Kỳ tính là tháng dương lịch; mỗi công ty mỗi tháng có một lần tính còn hiệu lực. Số tiền tính bằng đồng, làm tròn đến đồng; phần lẻ khi chia được dồn vào dòng cuối để tổng luôn khớp. Chưa có số liệu về số công trình hay khối lượng chứng từ mỗi tháng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán khai báo công trình, dự án và thiết lập giá thành"] --> B
    subgraph CT["Chứng từ, Lương, Kho, Tài sản cố định"]
        B["Kế toán ghi sổ chi phí trong tháng, gắn mã công trình"]
    end
    B --> C["Kế toán viên xem bản tính trước, nhập % nghiệm thu và sản lượng"]
    C --> D{"Kế toán trưởng kiểm tra"}
    D -- "Cần sửa số liệu" --> B
    D -- "Đồng ý" --> E["Kế toán trưởng bấm Tính giá thành và ghi sổ"]
    E --> F["Kế toán trưởng bỏ ghi sổ, hủy chứng từ giá thành để tính lại"]
    F --> C
    subgraph KC["Kết chuyển và khóa sổ"]
        G["Kế toán trưởng kiểm tra số liệu, kết chuyển kết quả kinh doanh, khóa sổ"]
    end
    E --> G
    G --> H(["Kết thúc"])
```

Kế toán khai báo công trình, dự án ở Danh mục, sau đó thiết lập cho từng mã: loại, phương pháp kết chuyển giá vốn, dự toán, ngày hoàn thành; với xưởng sản xuất thì khai báo thêm thành phẩm, hệ số, công đoạn và sản phẩm phụ. Trong tháng, kế toán ghi sổ chi phí (lương, xuất vật tư, khấu hao, chi phí khác) vào các TK chi phí sản xuất, gắn mã công trình khi chi phí thuộc rõ một công trình.

Cuối tháng, kế toán viên mở màn hình Giá thành công trình, dự án, chọn tháng và tiêu thức phân bổ chi phí chung, nhập % nghiệm thu cho công trình tính theo tỷ lệ và nhập sản lượng hoàn thành, dở dang cho lệnh sản xuất. Phần mềm hiện bản tính trước cùng các lưu ý. Kế toán trưởng kiểm tra rồi bấm "Tính giá thành & ghi sổ"; phần mềm lập ngay một chứng từ giá thành đã ghi sổ. Muốn tính lại, Kế toán trưởng bỏ ghi sổ và hủy chứng từ đó rồi tính lại. Sau đó tháng được chuyển sang bước kiểm tra số liệu, kết chuyển kết quả kinh doanh và khóa sổ.

Trình tự cuối tháng mà phần mềm hướng dẫn: ghi sổ đủ chứng từ → tính giá xuất kho → trích khấu hao, lương, phân bổ, dự phòng → **tính giá thành** → kiểm tra số liệu → kết chuyển kết quả kinh doanh → lập báo cáo tài chính → khóa sổ.

## 2. Sơ đồ trạng thái

Đối tượng có trạng thái là **chứng từ giá thành của tháng**.

```mermaid
stateDiagram-v2
    state "Đã ghi sổ" as posted
    state "Nháp" as draft
    state "Đã hủy" as cancelled
    [*] --> posted: Kế toán trưởng tính giá thành
    posted --> draft: Bỏ ghi sổ
    draft --> posted: Ghi sổ lại
    draft --> cancelled: Hủy
    cancelled --> [*]
```

Chứng từ giá thành được lập ở trạng thái Đã ghi sổ ngay, không qua Nháp. Khi đã hủy, chứng từ không khôi phục được; muốn có lại số liệu thì tính lại tháng đó. Chừng nào chứng từ của tháng còn ở Đã ghi sổ hoặc Nháp, tháng đó được coi là đã tính và không tính lần thứ hai được (R1).

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Đã ghi sổ | Kết quả tính giá thành đã vào sổ sách; số dư TK 154, 155, 632 đã thay đổi | `posted` |
| Nháp | Kế toán trưởng đã bỏ ghi sổ, thường để chuẩn bị hủy và tính lại; bút toán tạm thời không có trong sổ | `draft` |
| Đã hủy | Kết quả tính tháng đó không còn hiệu lực; tháng được tính lại | `cancelled` |

Mỗi công trình, dự án còn có trạng thái riêng là Đang làm hoặc Hoàn thành (xem bảng Input), dùng để quyết định kết chuyển giá vốn với phương pháp Hoàn thành bàn giao.

## 3. Input & Output

**Input – thiết lập giá thành cho từng công trình, dự án** (mã và tên công trình khai báo trước ở Danh mục):

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Loại | Có | Xây lắp, Dịch vụ, Sản xuất hoặc Khác. Mặc định Xây lắp | `kind` |
| Phương pháp kết chuyển | Có | Một trong năm phương pháp ở bảng Theo loại. Mặc định Hoàn thành bàn giao | `method` |
| Trạng thái | Có | Đang làm hoặc Hoàn thành | `status` |
| Ngày hoàn thành, bàn giao | Khi trạng thái là Hoàn thành | Ngày hợp lệ; chuyển về Đang làm thì ngày này bị xóa | `done_date` |
| Dự toán | Không | Số tiền không âm; dùng để cảnh báo chi phí lũy kế vượt dự toán | `budget` |
| Giá trị hợp đồng | Không | Số tiền không âm; hiện chỉ lưu để theo dõi, không dùng khi tính | `contract_value` |
| Thành phẩm và hệ số | Với phương pháp Sản xuất | Mặt hàng thuộc công ty. Hệ số lớn hơn 0, bỏ trống là 1. Một thành phẩm hệ số 1 là phương pháp giản đơn; nhiều thành phẩm là hệ số hoặc tỷ lệ (nhập giá thành định mức vào ô hệ số) | `production.items` |
| Quy trình sản xuất | Với phương pháp Sản xuất | Một công đoạn, phân bước tuần tự hoặc phân bước song song (xem bảng thứ hai dưới đây). Mặc định Một công đoạn | `production.process` |
| Công đoạn trước | Với quy trình phân bước | Các mã công trình cùng công ty, có phương pháp Công đoạn, khác chính mã đang thiết lập; theo thứ tự công đoạn | `production.stages` |
| Đánh giá dở dang cuối kỳ | Không | Không có dở dang (mặc định), Theo chi phí nguyên vật liệu trực tiếp, Theo sản lượng hoàn thành tương đương, hoặc Nhập giá trị dở dang theo kiểm kê | `production.wip_method` |
| Sản phẩm phụ và đơn giá ước tính | Không | Mặt hàng thuộc công ty; đơn giá không âm | `production.byproducts` |

**Input – khi tính giá thành tháng:**

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tháng | Có | Dạng năm-tháng; mọi bút toán ghi ngày cuối tháng | `period` |
| Tiêu thức phân bổ chi phí chung | Có | Chi phí trực tiếp (mặc định), Chi phí nguyên vật liệu trực tiếp, Chi phí nhân công trực tiếp, hoặc Doanh thu trong kỳ | `basis` |
| % nghiệm thu | Với công trình theo % nghiệm thu | Từ 0 đến 100; bỏ trống là 0 | `percents` |
| Sản lượng hoàn thành | Với lệnh sản xuất | Số lượng từng thành phẩm; hệ số, đơn giá sản phẩm phụ không nhập thì lấy theo thiết lập | `production[].items` |
| Dở dang cuối kỳ | Với lệnh sản xuất có dở dang | Số lượng dở dang và % hoàn thành (0–100), hoặc giá trị dở dang theo kiểm kê (không vượt tổng chi phí) | `wip_qty` · `wip_pct` · `wip_value` |
| Sản lượng từng công đoạn | Với quy trình phân bước | Tuần tự: số bán thành phẩm chuyển sang công đoạn sau và dở dang tại công đoạn. Song song: dở dang tại công đoạn | `stage_inputs` |
| Sản phẩm phụ thu hồi | Không | Số lượng và đơn giá ước tính | `production[].byproducts` |

**Theo loại** – năm phương pháp kết chuyển của công trình, dự án:

| | Dịch vụ | Hoàn thành bàn giao | Theo % nghiệm thu | Sản xuất | Công đoạn |
|---|---|---|---|---|---|
| Mã phương pháp | `service` | `completion` | `percent` | `product` | `stage` |
| Dùng cho | Vận hành, bảo trì, hợp đồng dịch vụ | Công trình xây lắp ghi nhận khi bàn giao | Công trình xây lắp ghi nhận theo khối lượng nghiệm thu | Lệnh sản xuất, mã thành phẩm cuối | Các công đoạn trước của quy trình phân bước |
| Thông tin cần thêm | – | Trạng thái Hoàn thành và ngày hoàn thành | % nghiệm thu nhập khi tính | Thành phẩm, sản lượng, dở dang | Phải được gắn vào một lệnh sản xuất |
| Kết quả mỗi tháng | Toàn bộ chi phí đang có trên 154 chuyển sang 632 | Chuyển toàn bộ sang 632 khi ngày hoàn thành không muộn hơn cuối tháng; trước đó để dở dang | Chuyển sang 632 đúng % đã nhập của chi phí đang có | Nhập kho 155 từng thành phẩm (và sản phẩm phụ vào kho của mặt hàng), phần còn lại để dở dang | Chuyển chi phí sang công đoạn sau hoặc sang thành phẩm; không ghi giá vốn |

**Theo quy trình sản xuất** – cách chuyển chi phí giữa các công đoạn của một lệnh sản xuất:

| | Một công đoạn | Phân bước tuần tự | Phân bước song song |
|---|---|---|---|
| Mã quy trình | `simple` | `sequential` | `parallel` |
| Cách tính | Tính thẳng giá thành thành phẩm | Tính giá thành bán thành phẩm từng công đoạn, chuyển lần lượt vào khoản mục "chi phí công đoạn trước" của công đoạn sau | Tính phần chi phí của từng công đoạn nằm trong thành phẩm hoàn thành rồi cộng lại; không tính giá thành bán thành phẩm |
| Sản lượng cần nhập ở công đoạn | – | Số bán thành phẩm chuyển đi, dở dang tại công đoạn | Dở dang tại công đoạn |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Bản tính trước | Mỗi lần mở màn hình hoặc đổi tháng, tiêu thức, số nhập | Màn hình Giá thành công trình, dự án; không ghi gì vào sổ. Tháng đã tính thì hiện kết quả đã lưu | `GET /api/costing/preview` |
| Chứng từ giá thành | Khi Kế toán trưởng bấm tính | Sổ kế toán, ở trạng thái Đã ghi sổ, số dạng GT[năm]-[5 chữ số]. Gồm các bút toán: Nợ 154 từng công trình / Có 621, 622, 623, 627; Nợ 154 / Có 627 phần phân bổ chi phí chung; Nợ 632 / Có 154 phần giá vốn; Nợ 155 (và TK kho của sản phẩm phụ) / Có 154 phần nhập kho, kèm số lượng và giá thành đơn vị; Nợ 154 công đoạn sau / Có 154 công đoạn trước | `vouchers` loại `GT` |
| Bản lưu kết quả tính | Cùng lúc lập chứng từ | Lưu chi tiết từng công trình, phần phân bổ, % nghiệm thu, khoản mục dở dang để làm dở dang đầu kỳ tháng sau và để xem lại | `costing_runs` |
| Thẻ tính giá thành | Với mỗi lệnh sản xuất | Theo khoản mục: dở dang đầu kỳ, phát sinh, dở dang cuối kỳ, tổng giá thành, trừ sản phẩm phụ, giá thành sản phẩm chính và giá thành đơn vị từng thành phẩm; có bảng từng công đoạn với quy trình phân bước | `el` · `products` · `stages_detail` |
| Lưu ý khi tính | Trong bản tính trước và sau khi ghi sổ | Màn hình Giá thành; không chặn việc tính (xem Edge case) | `warnings` |
| Bảng theo dõi công trình, dự án | Theo kỳ bất kỳ | Dở dang đầu kỳ, chi phí từng TK, nhận và chuyển công đoạn, nhập kho, kết chuyển giá vốn, dở dang cuối kỳ, doanh thu, lãi gộp, % dự toán đã dùng; xuất CSV và in được | `GET /api/costing/report` |
| Kết quả kiểm tra số liệu | Khi xem Kiểm tra số liệu | Năm điểm kiểm tra ở mục 4 (E19–E23); cũng được gửi sang TIMORI ONE | `checks()` |
| Nhật ký | Mỗi lần tính và mỗi lần sửa thiết lập công trình | Ai làm, lúc nào, trước và sau | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Mỗi công ty mỗi tháng chỉ có một lần tính giá thành còn hiệu lực; muốn tính lại phải bỏ ghi sổ và hủy chứng từ giá thành của tháng đó trước.
- **R2** Chỉ Kế toán trưởng (hoặc Quản trị) được tính và ghi sổ giá thành.
- **R3** Phần mềm chỉ lấy chứng từ đã ghi sổ đến ngày cuối tháng; chứng từ nháp và đã hủy không được tính.
- **R4** Chi phí trên TK 621, 622, 623, 627 có gắn mã công trình được kết chuyển toàn bộ số dư vào TK 154 của đúng công trình đó.
- **R5** Chi phí chung không gắn công trình được phân bổ hết cho các công trình có số liệu tiêu thức lớn hơn 0, theo tỷ trọng số liệu đó; phần lẻ dồn vào công trình cuối.
- **R6** Tiêu thức Doanh thu chỉ lấy doanh thu phát sinh trong tháng, không tính bút toán kết chuyển.
- **R7** Số dư 154 của công trình được chuyển sang giá vốn theo phương pháp của công trình (bảng Theo loại).
- **R8** % nghiệm thu áp dụng trên toàn bộ chi phí đang có của công trình trong tháng (dở dang hiện có cộng phát sinh và phần phân bổ), không phải trên dự toán hay giá trị hợp đồng.
- **R9** Giá vốn ghi vào TK 632 có cùng đuôi với TK doanh thu ghi nhiều nhất của công trình (ví dụ doanh thu 51134 thì giá vốn 63234); không có TK tương ứng thì dùng TK giá vốn mặc định.
- **R10** Giá thành lệnh sản xuất bằng dở dang đầu kỳ cộng chi phí trong kỳ, trừ dở dang cuối kỳ và giá trị sản phẩm phụ; phần còn lại chia cho các thành phẩm theo sản lượng nhân hệ số.
- **R11** Khi đánh giá dở dang, nguyên vật liệu và chi phí công đoạn trước được tính đủ cho sản phẩm dở dang; nhân công, máy thi công và chi phí chung chỉ tính theo % hoàn thành.
- **R12** Dở dang đầu kỳ theo khoản mục lấy từ lần tính gần nhất trước đó; nếu lệch với số dư 154 thì chia lại theo tỷ lệ cũ, nếu chưa từng tính thì coi toàn bộ là nguyên vật liệu.
- **R13** Giá trị sản phẩm phụ được trừ khỏi tổng giá thành theo tỷ trọng từng khoản mục.
- **R14** Chứng từ giá thành do phần mềm lập: không được lập hay sửa tay, và không khôi phục được sau khi hủy.
- **R15** Không tính được giá thành cho tháng mà ngày cuối tháng thuộc kỳ đã khóa sổ.
- **R16** Kết chuyển kết quả kinh doanh không đụng tới TK 621, 622, 623, 627; số dư các TK này chỉ được xử lý qua tính giá thành.
- **R17** Công trình chuyển sang Hoàn thành phải có ngày hoàn thành, bàn giao.
- **R18** Mọi lần tính giá thành và mọi lần sửa thiết lập công trình đều được ghi vào nhật ký.

**Edge case**

*Khi tính giá thành*

- **E1** Tháng đã có chứng từ giá thành còn hiệu lực mà bấm tính lại → phần mềm chặn và cho biết số chứng từ cần hủy trước (R1).
- **E2** Kế toán viên gọi lệnh tính → phần mềm chặn; trên màn hình, kế toán viên chỉ thấy bản tính trước và nhắc báo Kế toán trưởng (R2).
- **E3** Tháng không có chi phí sản xuất cần kết chuyển hay giá vốn cần ghi → phần mềm chặn và báo không có gì để tính.
- **E4** Có chi phí chung nhưng tiêu thức đã chọn không có số liệu (ví dụ chọn Doanh thu mà tháng chưa có doanh thu) → phần mềm chặn, cho biết số tiền chưa phân bổ và gợi ý chọn tiêu thức khác hoặc gắn mã công trình (R5).
- **E5** Hệ thống tài khoản của công ty thiếu TK 154 hoặc 632 → phần mềm chặn.
- **E6** Ngày cuối tháng thuộc kỳ đã khóa sổ → phần mềm chặn và hướng dẫn đề nghị mở lại kỳ (R15).
- **E7** Công ty chưa được Chủ tịch duyệt khai báo hoặc bị từ chối → phần mềm chặn mọi thao tác ghi, kể cả tính giá thành.
- **E8** Công ty đang tạm ngừng kinh doanh trong tháng → vẫn tính được, vì chỉ Kế toán trưởng được chạy nghiệp vụ tự động trong thời gian ngừng.

*Lưu ý hiện trong bản tính, không chặn*

- **E9** TK chi phí của một công trình có số dư Có (ví dụ ghi giảm chi phí lớn hơn chi phí) → phần mềm không kết chuyển khoản đó và nhắc kiểm tra bút toán; số dư này còn lại trên TK chi phí (E19).
- **E10** Chi phí chung có số dư Có → không phân bổ và có lưu ý.
- **E11** Công trình Hoàn thành bàn giao đã đánh dấu Hoàn thành nhưng ngày hoàn thành sau cuối tháng → chưa kết chuyển giá vốn, có lưu ý.
- **E12** Công trình theo % nghiệm thu có doanh thu trong tháng nhưng chưa nhập % → không kết chuyển giá vốn, có lưu ý.
- **E13** Mã có phương pháp Công đoạn nhưng chưa gắn vào lệnh sản xuất nào → chi phí để dở dang, có lưu ý.
- **E14** Lệnh sản xuất chưa nhập sản lượng hoàn thành, hoặc công đoạn tuần tự chưa nhập số bán thành phẩm chuyển đi → toàn bộ chi phí để dở dang, có lưu ý.
- **E15** Chọn quy trình phân bước nhưng chưa khai báo công đoạn trước → tính như một công đoạn, có lưu ý.
- **E16** Thành phẩm đang theo dõi ở TK kho khác 155 → vẫn nhập kho vào TK của mặt hàng, có lưu ý nên dùng 155.

*Sản xuất*

- **E17** Giá trị sản phẩm phụ lớn hơn tổng giá thành → phần mềm chặn và nhắc kiểm tra số lượng, đơn giá ước tính (R13).
- **E18** Thành phẩm, sản phẩm phụ hoặc công đoạn không thuộc công ty → phần mềm chặn. Giá trị dở dang theo kiểm kê lớn hơn tổng chi phí → phần mềm lấy bằng tổng chi phí.

*Kiểm tra số liệu sau khi tính*

- **E19** Cuối tháng TK 621, 622, 623, 627 vẫn còn số dư → mức Lỗi "Chưa phân bổ chi phí sản xuất". Kiểm tra theo từng tháng trọn vẹn trong kỳ xem.
- **E20** Công trình đã Hoàn thành mà TK 154 còn số dư → mức Cảnh báo.
- **E21** Chi phí lũy kế vượt dự toán → mức Cảnh báo, kèm % dự toán đã dùng.
- **E22** Công trình có doanh thu trong kỳ mà chưa có giá vốn → mức Thông tin.
- **E23** TK 154 có số dư không gắn mã công trình → mức Cảnh báo.

*Sửa sai và thứ tự cuối kỳ*

- **E24** Kết chuyển kết quả kinh doanh khi chưa tính giá thành → kết chuyển vẫn chạy, bỏ qua TK 621–627 và báo các TK còn số dư (R16). ⚠ Hiện phần mềm chỉ báo sau khi đã lập chứng từ kết chuyển, không chặn trước.
- **E25** Ghi thêm chứng từ chi phí, hoặc tính lại giá xuất kho, vào tháng đã tính giá thành → phần chênh còn trên TK chi phí và bị báo ở E19; phải hủy chứng từ giá thành rồi tính lại. ⚠ Hiện phần mềm không nhắc ngay lúc ghi chứng từ hay tính giá xuất kho rằng tháng đó đã tính giá thành.
- **E26** Hủy chứng từ giá thành của một tháng khi tháng sau đã tính → phải buộc tính lại các tháng sau, vì dở dang đầu kỳ tháng sau dựa trên tháng này (R12). ⚠ Hiện phần mềm cho hủy và tính lại riêng tháng đó mà không chặn hay cảnh báo; các tháng sau giữ số cũ.
- **E27** Kế toán viên đổi phương pháp, trạng thái Hoàn thành hoặc ngày hoàn thành của công trình → thay đổi có hiệu lực từ lần tính tiếp theo, không làm đổi kết quả các tháng đã tính; có ghi nhật ký (R18).
- **E28** Bỏ ghi sổ chứng từ giá thành nhưng chưa hủy → tháng vẫn bị coi là đã tính; chỉ ghi sổ lại hoặc hủy được (R1).
- **E29** Nhập dữ liệu sai dạng vào bản tính trước (ví dụ % nghiệm thu không phải số) → phần mềm coi như chưa nhập. ⚠ Hiện bản tính trước không báo lỗi nhập, người dùng có thể tưởng đã nhập.

## 5. Phân quyền

Quyền theo vai trò ở phần mềm kế toán, chỉ trong các công ty người dùng được giao (Quản trị thấy mọi công ty):

| Vai trò | Quyền | Mã |
|---|---|---|
| Quản trị | Như Kế toán trưởng | `admin` |
| Kế toán trưởng | Xem bản tính trước và bảng theo dõi; tính và ghi sổ giá thành; bỏ ghi sổ, hủy chứng từ giá thành để tính lại; thiết lập giá thành cho công trình | `ktt` |
| Kế toán viên | Xem bản tính trước và bảng theo dõi; khai báo công trình, sửa thiết lập giá thành (kể cả đánh dấu Hoàn thành); hủy chứng từ giá thành đang ở Nháp. Không tính giá thành, không bỏ ghi sổ | `ketoan` |
| Chỉ xem | Xem bản tính trước và bảng theo dõi | `viewer` |
| Hành chính nhân sự | Không vào được màn hình giá thành; chỉ đọc danh mục công trình | `hcns` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Công trình, dự án | Đối tượng tập hợp chi phí: công trình xây lắp, hợp đồng dịch vụ, lệnh sản xuất hoặc công đoạn sản xuất | `projects` |
| Chi phí sản xuất | Chi phí nguyên vật liệu trực tiếp (621), nhân công trực tiếp (622), sử dụng máy thi công (623), sản xuất chung (627) | `POOLS` |
| Chi phí chung | Chi phí sản xuất ghi sổ mà không gắn mã công trình, phải phân bổ | `pid = null` |
| Tiêu thức phân bổ | Căn cứ để chia chi phí chung cho các công trình | `basis` |
| Dở dang | Chi phí đã bỏ ra nhưng chưa thành giá vốn hay thành phẩm, nằm trên TK 154 | `wip` |
| Khoản mục | Các nhóm chi phí trong thẻ tính giá thành: nguyên vật liệu, nhân công, máy thi công, sản xuất chung, chi phí công đoạn trước | `ELEMENTS` |
| Sản lượng hoàn thành tương đương | Quy đổi sản phẩm dở dang thành sản phẩm hoàn thành theo % hoàn thành | `equivalent` |
| Hệ số | Tỷ lệ quy đổi các thành phẩm về sản phẩm chuẩn, hoặc giá thành định mức khi tính theo tỷ lệ | `coef` |
| Bán thành phẩm | Sản phẩm xong một công đoạn, chuyển sang công đoạn sau | `btp` |
| Sản phẩm phụ | Sản phẩm thu hồi kèm theo (ví dụ phế liệu tái chế), được trừ khỏi giá thành theo đơn giá ước tính | `byproducts` |
| Chứng từ giá thành | Chứng từ do phần mềm lập khi tính giá thành tháng | loại `GT` |
| Ghi sổ | Đưa chứng từ vào sổ sách; từ đó số dư tài khoản thay đổi | `posted` |
| Khóa sổ | Kế toán trưởng chốt sổ đến một ngày; không ai được thêm, sửa chứng từ từ ngày đó trở về trước | `locked_until` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Danh mục công trình, dự án | Cung cấp mã và tên công trình để gắn vào chi phí, doanh thu và để thiết lập giá thành |
| Chứng từ kế toán | Cung cấp chi phí sản xuất và doanh thu theo công trình; nhận chứng từ giá thành do nghiệp vụ này lập; quy định bỏ ghi sổ, hủy chứng từ |
| Lương, Khấu hao và phân bổ tài sản cố định | Ghi chi phí nhân công, khấu hao vào các TK chi phí sản xuất; phải chạy xong trước khi tính giá thành |
| Kho (tính giá xuất kho bình quân) | Cung cấp giá trị vật tư xuất dùng cho sản xuất; phải tính trước giá thành. Nhận thành phẩm và sản phẩm phụ nhập kho theo giá thành để tính giá vốn khi bán |
| Kết chuyển và khóa sổ | Chạy sau giá thành; bỏ qua TK 621–627 và báo nếu còn số dư; khóa sổ chặn tính lại các tháng đã khóa |
| Kiểm tra số liệu | Hiện năm điểm kiểm tra của giá thành cùng các phân hệ khác |
| Kiểm tra kế toán hằng tuần (TIMORI ONE) | Nhận kết quả kiểm tra số liệu, trong đó có các lỗi và cảnh báo về giá thành |
| Báo cáo tài chính | Lấy số dư TK 154, 155 và giá vốn 632 sau khi tính giá thành |
| Tạm ngừng kinh doanh | Trong thời gian ngừng, chỉ Kế toán trưởng được chạy nghiệp vụ tự động như tính giá thành |
