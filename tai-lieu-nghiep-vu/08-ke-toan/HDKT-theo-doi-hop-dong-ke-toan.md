# Theo dõi hợp đồng phía kế toán `HDKT`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 15/11/2026 (hợp đồng chỉ lập ở Quản lý hợp đồng); mã nguồn `Timori-ke-toan-app/contracts.mjs`, `registers.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Phần mềm kế toán nhận các hợp đồng bán và hợp đồng mua đã duyệt ký ở Quản lý hợp đồng (TIMORI ONE) để kế toán theo dõi việc thực hiện: gắn chứng từ hóa đơn, thu, chi vào hợp đồng, ghi nhận nghiệm thu, và xem ngay mỗi hợp đồng đã nghiệm thu, đã xuất hoặc nhận hóa đơn, đã thu hoặc trả bao nhiêu, còn phải thu hoặc phải trả bao nhiêu, đợt nào quá hạn. Số liệu này được gửi ngược lại TIMORI ONE để người quản lý hợp đồng cùng thấy. Hợp đồng ký trước 15/11/2026 do kế toán nhập bổ sung trực tiếp. Kèm theo là Sổ mua hàng và Sổ bán hàng để xem công nợ theo từng chứng từ và từng đối tượng.

**Yêu cầu kỹ thuật:** Mỗi lần TIMORI ONE gửi tối đa 2.000 hợp đồng. Mỗi hợp đồng tối đa 30 đợt thanh toán. Mỗi lần gắn tối đa 500 chứng từ. Danh sách chứng từ gợi ý để gắn hiện tối đa 100 chứng từ. Chưa có số liệu về khối lượng hợp đồng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph QL["Quản lý hợp đồng (TIMORI ONE)"]
        A["Người phụ trách lập, trình ký hợp đồng"] --> B{"Duyệt ký theo tuyến"}
        B -- "Duyệt xong" --> N["Người phụ trách xác nhận nghiệm thu"]
    end
    K["Kế toán nhập bổ sung hợp đồng ký trước 15/11/2026"] --> C
    B -- "Duyệt xong" --> C["Kế toán gắn công trình, ghi chú"]
    C --> D
    subgraph CT["Chứng từ kế toán"]
        D["Kế toán lập hoặc nhận chứng từ hóa đơn, thu, chi"]
    end
    D --> G["Kế toán gắn chứng từ vào hợp đồng"]
    N --> H
    G --> H["Kế toán theo dõi công nợ, đợt quá hạn, cảnh báo"]
    H --> E(["Kết thúc khi hợp đồng hoàn thành hoặc thanh lý"])
```

Hợp đồng ký từ ngày 15/11/2026 được lập và duyệt ký ở Quản lý hợp đồng của TIMORI ONE. Khi duyệt xong, TIMORI ONE tự gửi hợp đồng sang phần mềm kế toán; mỗi lần hợp đồng thay đổi bên đó (phụ lục, đính chính, chuyển trạng thái, xác nhận nghiệm thu) thì gửi lại bản mới. Ở phần mềm kế toán, kế toán chỉ gắn công trình / dự án và ghi chú, còn các thông tin gốc của hợp đồng bị khóa.

Hợp đồng ký trước 15/11/2026 do kế toán nhập bổ sung ở phần mềm kế toán; với loại này kế toán tự ghi nghiệm thu, phụ lục điều chỉnh giá trị và tự đổi trạng thái.

Trong suốt thời gian thực hiện, kế toán gắn các chứng từ hóa đơn bán ra, hóa đơn mua vào, phiếu thu, phiếu chi vào hợp đồng: chọn hợp đồng ngay khi lập chứng từ, hoặc gắn hàng loạt ở trang chi tiết hợp đồng. Chứng từ thanh toán lấy từ TIMORI ONE đã mang mã hợp đồng thì phần mềm tự gắn. Từ các chứng từ đã ghi sổ, phần mềm tính số đã thực hiện, công nợ và cảnh báo của từng hợp đồng.

Nghiệp vụ này không có bước duyệt riêng ở phần mềm kế toán; việc duyệt hợp đồng thuộc Quản lý hợp đồng.

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Đang đàm phán" as draft
    state "Đang thực hiện" as active
    state "Đã hoàn thành" as done
    state "Đã thanh lý" as liquidated
    state "Đã hủy" as cancelled
    [*] --> active: Nhận từ Quản lý hợp đồng hoặc nhập bổ sung
    [*] --> draft: Nhập bổ sung khi còn đàm phán
    draft --> active: Bắt đầu thực hiện
    active --> done: Thực hiện xong
    done --> liquidated: Thanh lý
    active --> cancelled: Hủy hoặc chấm dứt
    liquidated --> [*]
    cancelled --> [*]
```

Với hợp đồng nhận từ Quản lý hợp đồng, trạng thái chỉ thay đổi theo bên đó, theo bảng đối chiếu dưới. Với hợp đồng nhập bổ sung, kế toán chọn trạng thái tùy ý khi sửa, kể cả chuyển ngược (ví dụ từ Đã hủy về Đang thực hiện).

Trạng thái của hợp đồng ở phần mềm kế toán:

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Đang đàm phán | Chỉ có ở hợp đồng nhập bổ sung. Không tính vào màn Kiểm tra số liệu và không cảnh báo lệch tổng các đợt | `draft` |
| Đang thực hiện | Hợp đồng đang chạy; được cảnh báo khi quá ngày kết thúc mà chưa chuyển trạng thái | `active` |
| Đã hoàn thành | Đã thực hiện xong, vẫn còn theo dõi công nợ và cảnh báo | `done` |
| Đã thanh lý | Đã thanh lý, không còn đưa vào Kiểm tra số liệu | `liquidated` |
| Đã hủy | Hợp đồng bị hủy hoặc chấm dứt. Hợp đồng đã gắn chứng từ không xoá được, phải chuyển sang trạng thái này | `cancelled` |

Đối chiếu trạng thái giữa Quản lý hợp đồng và phần mềm kế toán:

| Trạng thái ở Quản lý hợp đồng | Trạng thái ở phần mềm kế toán | Mã |
|---|---|---|
| Đang thực hiện | Đang thực hiện | `active → active` |
| Tạm dừng | Đang thực hiện | `suspended → active` |
| Đã thực hiện xong | Đã hoàn thành | `completed → done` |
| Hoàn thành | Đã thanh lý | `closed → liquidated` |
| Đã hủy / chấm dứt | Đã hủy | `terminated → cancelled` |

Hợp đồng đang soạn thảo, đang trình ký hoặc bị hủy hồ sơ ở Quản lý hợp đồng không được gửi sang.

## 3. Input & Output

**Input** – thông tin của hợp đồng. Với hợp đồng nhận từ Quản lý hợp đồng, mọi trường do TIMORI ONE gửi sang, kế toán chỉ sửa được Công trình / dự án và Ghi chú; với hợp đồng nhập bổ sung, kế toán nhập toàn bộ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Loại hợp đồng | Có | Hợp đồng bán (doanh thu) hoặc Hợp đồng mua (chi phí, đầu tư) | `kind` |
| Số hợp đồng | Có | Tối đa 60 ký tự; không trùng trong cùng công ty | `no` |
| Nội dung | Có | Tối đa 300 ký tự | `title` |
| Ngày ký | Có | Hợp đồng nhập bổ sung phải ký trước 15/11/2026 (R1) | `sign_date` |
| Đối tác | Có | Phải có trong danh mục đối tượng của công ty | `partner_id` |
| Công trình / dự án | Không | Thuộc công ty; dùng để tính chi phí và lãi gộp tạm tính | `project_id` |
| Giá trị | Có | Chưa gồm thuế GTGT, số nguyên không âm | `value` |
| Thuế suất GTGT | Có | 0, 5, 8, 10%, không chịu thuế hoặc không kê khai, tính nộp | `vat_rate` |
| Ngày bắt đầu, ngày kết thúc | Không | Ngày hợp lệ | `start_date` · `end_date` |
| Tỷ lệ giữ lại bảo hành | Không | Từ 0 đến 20% giá trị gồm thuế | `warranty_pct` |
| Hết hạn bảo hành | Không | Ngày hợp lệ | `warranty_until` |
| Trạng thái | Không | Mặc định Đang thực hiện | `status` |
| Ghi chú | Không | Tối đa 2.000 ký tự. Hợp đồng nhập bổ sung tự được thêm nhãn "[Nhập bổ sung – ký trước 15/11/2026]" | `note` |
| Lịch thanh toán | Không | Tối đa 30 đợt. Mỗi đợt có tên (tối đa 120 ký tự), hạn thanh toán, tỷ lệ % trên giá trị gồm thuế (0–100) hoặc số tiền cụ thể, điều kiện (tối đa 300 ký tự). Dòng trống bị bỏ qua | `terms_json` |

**Nghiệm thu và phụ lục** – kế toán ghi thêm ở trang chi tiết hợp đồng:

| | Nghiệm thu, bàn giao | Phụ lục điều chỉnh giá trị |
|---|---|---|
| Mã loại | `acceptance` | `appendix` |
| Thông tin nhập | Ngày, số biên bản (tối đa 60 ký tự), giá trị nghiệm thu chưa thuế lớn hơn 0, ghi chú (tối đa 500 ký tự) | Ngày, số phụ lục, giá trị tăng (dương) hoặc giảm (âm), nội dung |
| Tác động | Cộng vào Đã nghiệm thu từ ngày nghiệm thu | Cộng vào Giá trị hiện hành từ ngày phụ lục; các đợt tính theo % được tính lại |
| Với hợp đồng nhận từ Quản lý hợp đồng | Phần mềm tự ghi theo các nghiệm thu đã được xác nhận bên đó (R7) | Giá trị gửi sang đã gồm phụ lục bên đó (xem E11) |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Danh sách hợp đồng | Mở mục Hợp đồng | Mỗi hợp đồng: giá trị, % nghiệm thu, đã xuất / nhận hóa đơn, đã thu / trả, còn phải thu / trả, số quá hạn, số cảnh báo; tổng số còn phải thu (hợp đồng bán), còn phải trả (hợp đồng mua), quá hạn. Số liệu tính đến ngày cuối kỳ đang chọn | `list()` |
| Chi tiết thực hiện hợp đồng | Mở một hợp đồng | Giá trị hiện hành chưa thuế và gồm thuế, đã nghiệm thu, đã xuất / nhận hóa đơn, đã thu / trả, còn phải thu / trả, ứng trước, phần chưa xuất hóa đơn, giữ lại bảo hành, chi phí công trình và lãi gộp tạm tính, lịch thanh toán theo đợt có tình trạng từng đợt, danh sách chứng từ đã gắn, chứng từ gợi ý để gắn | `track()` · `detail()` |
| Cảnh báo hợp đồng | Mỗi lần xem, và trong màn Kiểm tra số liệu | Kế toán; với hợp đồng Đang thực hiện và Đã hoàn thành, cảnh báo được đưa vào Kiểm tra số liệu ở mức Cảnh báo hoặc Thông tin (R12) | `checks()` |
| Số liệu thực hiện gửi TIMORI ONE | Khi Quản lý hợp đồng mở hợp đồng | Đã nghiệm thu, đã xuất / nhận hóa đơn, đã thu / trả, còn phải thu / trả, chưa xuất hóa đơn, chi phí, lãi gộp, cảnh báo, số chứng từ đã gắn | `/api/fin/contracts-status` |
| Kết quả nhận hợp đồng | Mỗi lần TIMORI ONE gửi | Trả lại từng hợp đồng nhận được hay lỗi kèm lý do; Quản lý hợp đồng ghi lỗi và gửi lại ở lần sau | `/api/fin/contracts` |
| Sổ mua hàng, Sổ bán hàng | Mở mục Mua hàng hoặc Bán hàng | Mỗi chứng từ mua hoặc bán trong kỳ: số hóa đơn, đối tượng, tiền hàng, thuế, tổng, đã trả / đã thu, còn nợ, hạn thanh toán và quá hạn, tình trạng nhập / xuất kho, giá vốn và lãi gộp (bán hàng), nguồn chứng từ (hóa đơn điện tử, TIMORI ONE). Bấm dòng xem chi tiết hàng hóa; in hàng loạt tối đa 1.000 chứng từ (R13, R14) | `registers.mjs` |
| Nhật ký | Mỗi thao tác thêm, sửa, xoá hợp đồng, nghiệm thu, phụ lục, gắn hoặc bỏ gắn chứng từ, nhận từ TIMORI ONE | Nhật ký thao tác của phần mềm kế toán: ai, lúc nào, trước và sau | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Hợp đồng ký từ ngày 15/11/2026 chỉ được lập ở Quản lý hợp đồng; ở phần mềm kế toán chỉ nhập bổ sung hoặc sửa hợp đồng có ngày ký trước ngày này.
- **R2** Với hợp đồng nhận từ Quản lý hợp đồng, kế toán chỉ được sửa Công trình / dự án và Ghi chú; mọi thông tin khác chỉ thay đổi bằng phụ lục hoặc đính chính được duyệt ở Quản lý hợp đồng.
- **R3** Mỗi hợp đồng của Quản lý hợp đồng chỉ có một bản ở phần mềm kế toán; gửi lại thì cập nhật bản đã có, không tạo thêm.
- **R4** Đối tác của hợp đồng gửi sang được tìm trong danh mục đối tượng của công ty lần lượt theo mã đối tượng, mã số thuế, rồi tên; không tìm thấy thì hợp đồng không được nhận.
- **R5** Khi cập nhật hợp đồng từ Quản lý hợp đồng, công trình / dự án kế toán đã gắn được giữ nguyên.
- **R6** Chứng từ thanh toán lấy từ TIMORI ONE có mã hợp đồng được tự gắn vào hợp đồng đó, kể cả khi chứng từ về trước hợp đồng.
- **R7** Nghiệm thu do Quản lý hợp đồng gửi sang thay toàn bộ nghiệm thu đã nhận lần trước, nên gửi lại không bị nhân đôi.
- **R8** Chỉ chứng từ đã ghi sổ, có ngày đến hết ngày đang xem, mới được tính vào số đã thực hiện của hợp đồng; chứng từ nháp chỉ hiện trong danh sách đã gắn.
- **R9** Đã xuất / nhận hóa đơn là tổng hóa đơn bán ra (hợp đồng bán) hoặc mua vào (hợp đồng mua) trên các chứng từ đã gắn.
- **R10** Đã thu là tiền mặt, tiền gửi, tiền đang chuyển thu vào ghi Có phải thu khách hàng hoặc doanh thu nhận trước, trừ số trả lại khách; đã trả là tiền chi ra ghi Nợ phải trả người bán, trừ số người bán trả lại. Còn phải thu / trả bằng hóa đơn gồm thuế trừ số đã thu / trả; nếu âm là đối tác đang ứng trước.
- **R11** Số đã thu / trả được phân bổ lần lượt vào các đợt thanh toán theo thứ tự khai báo; đợt còn thiếu mà đã qua hạn là quá hạn, còn 30 ngày trở xuống là sắp đến hạn.
- **R12** Phần mềm cảnh báo khi: tổng các đợt lệch giá trị gồm thuế quá 1.000 đồng; hóa đơn vượt giá trị hợp đồng; hợp đồng bán đã nghiệm thu nhiều hơn đã xuất hóa đơn; nghiệm thu vượt giá trị; có đợt quá hạn; quá ngày kết thúc mà vẫn Đang thực hiện; chi phí công trình vượt giá trị hợp đồng bán.
- **R13** Trên Sổ mua hàng, Sổ bán hàng, tiền thanh toán của mỗi đối tượng được trừ dần vào các khoản nợ theo thứ tự ngày, khoản nợ cũ nhất trừ trước.
- **R14** Hạn thanh toán trên Sổ mua hàng, Sổ bán hàng bằng ngày chứng từ cộng số ngày được nợ khai báo ở đối tượng; chứng từ còn nợ sau hạn này là quá hạn.
- **R15** Hai người cùng sửa một hợp đồng: chỉ lần lưu đầu có hiệu lực, lần sau được báo tải lại trước khi lưu.
- **R16** Hợp đồng đã gắn chứng từ không được xoá, chỉ được chuyển sang Đã hủy.

**Edge case**

*Nhận hợp đồng từ Quản lý hợp đồng*

- **E1** Gửi sang mà sai khóa kết nối → phần mềm kế toán từ chối toàn bộ.
- **E2** Đối tác chưa có trong danh mục đối tượng của công ty → hợp đồng đó không được nhận, lỗi ghi rõ tên đối tác; Quản lý hợp đồng giữ lại và gửi lại ở lần sau. Các hợp đồng khác trong cùng lần gửi vẫn được nhận (R4).
- **E3** Công ty chưa có trong phần mềm kế toán → hợp đồng không được nhận, báo lỗi.
- **E4** Kế toán đã nhập bổ sung một hợp đồng cùng số → bản nhập bổ sung được nhận làm bản của Quản lý hợp đồng và bị ghi đè thông tin theo bên đó; chứng từ đã gắn được giữ (R3).
- **E5** Hợp đồng được gửi lại sau khi kế toán ghi chú → ghi chú của kế toán phải được giữ như công trình / dự án. ⚠ Hiện mỗi lần cập nhật, ghi chú bị thay bằng loại hợp đồng và ghi chú của Quản lý hợp đồng, nên ghi chú của kế toán bị mất (R5).
- **E6** Hợp đồng Tạm dừng ở Quản lý hợp đồng → ở phần mềm kế toán vẫn hiện Đang thực hiện. ⚠ Hiện kế toán không biết hợp đồng đang tạm dừng.
- **E7** Quản lý hợp đồng gửi kèm công trình của hợp đồng → nên được gợi ý gắn công trình / dự án. ⚠ Hiện phần mềm kế toán bỏ qua thông tin này, kế toán phải tự gắn.

*Sửa, xoá, nghiệm thu, phụ lục*

- **E8** Sửa giá trị, đối tác, ngày… của hợp đồng nhận từ Quản lý hợp đồng → phần mềm chặn, nêu các trường không được sửa và hướng dẫn lập phụ lục hoặc đính chính bên đó (R2).
- **E9** Nhập bổ sung hợp đồng ký từ 15/11/2026 → phần mềm chặn, gợi ý sửa ngày ký về 14/11/2026 nếu ngày ký thực tế là trước 15/11/2026 (R1).
- **E10** Số hợp đồng trùng với hợp đồng khác của công ty → phần mềm chặn.
- **E11** Ghi phụ lục điều chỉnh giá trị trên hợp đồng nhận từ Quản lý hợp đồng → phải bị chặn vì giá trị gửi sang đã gồm phụ lục bên đó. ⚠ Hiện phần mềm vẫn cho ghi, giá trị hợp đồng bị cộng hai lần (R2).
- **E12** Kế toán tự ghi nghiệm thu trên hợp đồng nhận từ Quản lý hợp đồng → phải bị chặn vì nghiệm thu do người phụ trách xác nhận bên đó. ⚠ Hiện phần mềm vẫn cho ghi; nghiệm thu tự ghi không bị thay khi đồng bộ nên bị cộng thêm vào số đã nghiệm thu. Ngược lại, kế toán cũng xoá được nghiệm thu do đồng bộ tạo (R7).
- **E13** Ghi, xoá nghiệm thu, phụ lục hoặc gắn chứng từ cho hợp đồng Đã thanh lý, Đã hủy, hoặc vào ngày thuộc kỳ đã khóa sổ → phải bị chặn. ⚠ Hiện phần mềm không kiểm tra trạng thái hợp đồng lẫn kỳ khóa sổ, nên số liệu hợp đồng của kỳ đã khóa vẫn thay đổi được.
- **E14** Kế toán trưởng xoá hợp đồng nhận từ Quản lý hợp đồng khi chưa gắn chứng từ → phải bị chặn hoặc báo sang Quản lý hợp đồng. ⚠ Hiện phần mềm cho xoá; Quản lý hợp đồng coi như đã gửi xong nên hợp đồng chỉ xuất hiện lại khi bên đó có thay đổi (R16).

*Gắn chứng từ và tính công nợ*

- **E15** Gắn một chứng từ đang thuộc hợp đồng khác → phải báo trước khi chuyển. ⚠ Hiện phần mềm chuyển luôn sang hợp đồng mới, không báo. Phần mềm cũng không kiểm tra đối tượng trên chứng từ có trùng đối tác của hợp đồng.
- **E16** Bỏ gắn một chứng từ thanh toán lấy từ TIMORI ONE có mã hợp đồng → lần đồng bộ chứng từ sau, phần mềm gắn lại theo mã hợp đồng (R6).
- **E17** Thanh toán bằng bù trừ công nợ, qua tạm ứng hoặc tài khoản khác ngoài tiền → không được tính vào đã thu / trả. ⚠ Hiện hợp đồng thanh toán kiểu này vẫn hiện còn nợ và có thể bị cảnh báo quá hạn (R10).
- **E18** Chứng từ gợi ý để gắn chỉ gồm chứng từ cùng đối tác, chưa gắn hợp đồng, chưa hủy, từ ngày 01/01 của năm ký, tối đa 100 chứng từ mới nhất → chứng từ cũ hơn phải gắn từ ô Hợp đồng trên chứng từ.
- **E19** Chứng từ mua hoặc bán không ghi đối tượng chính → Sổ mua hàng, Sổ bán hàng lấy đối tượng công nợ trên dòng hạch toán.

## 5. Phân quyền

Quyền theo vai trò trong phần mềm kế toán, chỉ với công ty người dùng được giao:

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Nhập bổ sung và sửa hợp đồng; gắn công trình, ghi chú cho hợp đồng nhận từ Quản lý hợp đồng; ghi, xoá nghiệm thu và phụ lục; gắn, bỏ gắn chứng từ; xem danh sách, chi tiết, Sổ mua hàng, Sổ bán hàng | `ketoan` |
| Kế toán trưởng | Như Kế toán viên; thêm quyền xoá hợp đồng chưa gắn chứng từ | `ktt` |
| Quản trị | Như Kế toán trưởng, ở mọi công ty | `admin` |
| Chỉ xem | Xem danh sách, chi tiết hợp đồng, Sổ mua hàng, Sổ bán hàng | `viewer` |
| Hành chính nhân sự | Không xem được hợp đồng và sổ sách | `hcns` |
| TIMORI ONE (máy với máy) | Gửi hợp đồng sang, lấy số liệu thực hiện; phải có khóa kết nối đúng | `X-Integration-Key` |

Công ty chưa được Chủ tịch duyệt ở TIMORI ONE hoặc bị từ chối thì chỉ xem, không ghi được. Quyền lập, trình ký, duyệt hợp đồng ở Quản lý hợp đồng xem tài liệu Quản lý hợp đồng.

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Quản lý hợp đồng | Phân hệ của TIMORI ONE nơi lập, trình ký, theo dõi hợp đồng | `services/contracts.py` |
| Hợp đồng nhận từ Quản lý hợp đồng | Hợp đồng TIMORI ONE gửi sang, có mã tham chiếu riêng; thông tin gốc bị khóa | `ext_ref` = `QTTC-HD:` + số |
| Hợp đồng nhập bổ sung | Hợp đồng ký trước 15/11/2026 do kế toán nhập trực tiếp | `LEGACY_TAG` · `LOCAL_CUTOFF` |
| Gắn chứng từ | Ghi một chứng từ kế toán là thuộc một hợp đồng để tính số thực hiện | `vouchers.contract_id` |
| Giá trị hiện hành | Giá trị hợp đồng chưa thuế cộng các phụ lục điều chỉnh đến ngày đang xem | `value` |
| Còn phải thu / trả | Hóa đơn gồm thuế đã xuất hoặc nhận trừ số đã thu hoặc trả | `balance` |
| Giữ lại bảo hành | Phần tiền giữ lại đến hết hạn bảo hành, tính theo tỷ lệ trên giá trị gồm thuế | `retention` |
| Lãi gộp tạm tính | Giá trị hợp đồng bán trừ chi phí sản xuất đã tập hợp cho công trình gắn với hợp đồng | `margin` |
| Kiểm tra số liệu | Màn hình gom các lỗi, cảnh báo của mọi phân hệ kế toán | `checks()` |
| Khóa sổ | Kế toán trưởng khóa số liệu đến một ngày; chứng từ đến ngày đó không thêm, sửa được | `locked_until` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Quản lý hợp đồng (TIMORI ONE) | Lập, trình ký, duyệt hợp đồng, phụ lục, đính chính, xác nhận nghiệm thu rồi gửi sang đây; nhận lại số liệu thực hiện và cảnh báo để người quản lý hợp đồng theo dõi |
| Chứng từ kế toán | Chứng từ hóa đơn, thu, chi được gắn vào hợp đồng ngay khi lập; chỉ chứng từ đã ghi sổ được tính vào số thực hiện |
| Đồng bộ chứng từ từ TIMORI ONE | Chứng từ thanh toán đối tác theo hợp đồng mang mã hợp đồng và được tự gắn |
| Danh mục đối tượng | Cung cấp đối tác của hợp đồng và số ngày được nợ cho Sổ mua hàng, Sổ bán hàng. Đề nghị khai báo nhà cung cấp chính thức từ Quản lý hợp đồng và việc duyệt sửa thông tin đối tác thuộc danh mục này |
| Công trình / dự án, Giá thành | Cung cấp chi phí đã tập hợp theo công trình để tính lãi gộp tạm tính |
| Hóa đơn và thuế | Đối chiếu hóa đơn với hợp đồng (hóa đơn chưa gắn hợp đồng, hóa đơn hoặc thanh toán vượt hợp đồng) và thuế nhà thầu |
| Kiểm tra số liệu, Kiểm tra kế toán hằng tuần | Nhận cảnh báo hợp đồng; kết quả kiểm tra được gửi sang TIMORI ONE |
| Khóa sổ | Chặn sửa chứng từ của kỳ đã khóa; hiện chưa áp dụng cho nghiệm thu, phụ lục và việc gắn chứng từ |
