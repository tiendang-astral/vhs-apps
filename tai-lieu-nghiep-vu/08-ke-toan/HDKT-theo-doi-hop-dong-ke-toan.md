# Theo dõi hợp đồng phía kế toán `HDKT`

> **Căn cứ:** Quy định Chủ tịch ngày 15/11/2026 (hợp đồng chỉ lập ở Quản lý hợp đồng); mã nguồn `Timori-ke-toan-app/contracts.mjs`, `registers.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Phần mềm kế toán nhận các hợp đồng bán và hợp đồng mua đã duyệt ký ở Quản lý hợp đồng (TIMORI ONE) để kế toán theo dõi việc thực hiện: gắn chứng từ hóa đơn, thu, chi vào hợp đồng, ghi nhận nghiệm thu, và xem ngay mỗi hợp đồng đã nghiệm thu, đã xuất hoặc nhận hóa đơn, đã thu hoặc trả bao nhiêu, còn phải thu hoặc phải trả bao nhiêu, đợt nào quá hạn. Số liệu này được gửi ngược lại TIMORI ONE để người quản lý hợp đồng cùng thấy. Hợp đồng ký trước 15/11/2026 do kế toán nhập bổ sung trực tiếp. Kèm theo là Sổ mua hàng và Sổ bán hàng để xem công nợ theo từng chứng từ và từng đối tượng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph QL["Quản lý hợp đồng (TIMORI ONE)"]
        A["Người phụ trách lập, trình ký hợp đồng"] --> B{"Duyệt ký theo tuyến"}
        B -- "Trả lại" --> A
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

**Ghi chú**

- Hợp đồng nhận từ Quản lý hợp đồng: trạng thái chỉ thay đổi theo bên đó (bảng đối chiếu dưới).
- Hợp đồng nhập bổ sung: kế toán chọn trạng thái tùy ý khi sửa, kể cả chuyển ngược (ví dụ từ Đã hủy về Đang thực hiện).
- Hợp đồng đang soạn thảo, đang trình ký hoặc bị hủy hồ sơ ở Quản lý hợp đồng không được gửi sang.
- Ở phần mềm kế toán không có bước duyệt riêng; việc duyệt hợp đồng thuộc Quản lý hợp đồng.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Đang đàm phán | Chỉ có ở hợp đồng nhập bổ sung. Không tính vào màn Kiểm tra số liệu và không cảnh báo lệch tổng các đợt | `draft` | nhập bổ sung, sửa (`POST` · `PUT /api/contracts`) |
| Đang thực hiện | Hợp đồng đang chạy; được cảnh báo khi quá ngày kết thúc mà chưa chuyển trạng thái | `active` | `finUpsert()` (`active`, `suspended`) · nhập bổ sung, sửa |
| Đã hoàn thành | Đã thực hiện xong, vẫn còn theo dõi công nợ và cảnh báo | `done` | `finUpsert()` (`completed`) · sửa |
| Đã thanh lý | Đã thanh lý, không còn đưa vào Kiểm tra số liệu | `liquidated` | `finUpsert()` (`closed`) · sửa |
| Đã hủy | Hợp đồng bị hủy hoặc chấm dứt. Hợp đồng đã gắn chứng từ không xoá được, phải chuyển sang trạng thái này | `cancelled` | `finUpsert()` (`terminated`) · sửa |

**Đối chiếu với Quản lý hợp đồng**

| Trạng thái ở Quản lý hợp đồng | Trạng thái ở phần mềm kế toán | Mã |
|---|---|---|
| Đang thực hiện | Đang thực hiện | `active → active` |
| Tạm dừng | Đang thực hiện | `suspended → active` |
| Đã thực hiện xong | Đã hoàn thành | `completed → done` |
| Hoàn thành | Đã thanh lý | `closed → liquidated` |
| Đã hủy / chấm dứt | Đã hủy | `terminated → cancelled` |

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
| Với hợp đồng nhận từ Quản lý hợp đồng | Phần mềm tự ghi theo các nghiệm thu đã được xác nhận bên đó (R3) | Giá trị gửi sang đã gồm phụ lục bên đó (xem E6) |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Danh sách hợp đồng | Mở mục Hợp đồng | Mỗi hợp đồng: giá trị, % nghiệm thu, đã xuất / nhận hóa đơn, đã thu / trả, còn phải thu / trả, số quá hạn, số cảnh báo; tổng số còn phải thu (hợp đồng bán), còn phải trả (hợp đồng mua), quá hạn. Số liệu tính đến ngày cuối kỳ đang chọn | `list()` |
| Chi tiết thực hiện hợp đồng | Mở một hợp đồng | Giá trị hiện hành chưa thuế và gồm thuế, đã nghiệm thu, đã xuất / nhận hóa đơn, đã thu / trả, còn phải thu / trả, ứng trước, phần chưa xuất hóa đơn, giữ lại bảo hành, chi phí công trình và lãi gộp tạm tính, lịch thanh toán theo đợt có tình trạng từng đợt, danh sách chứng từ đã gắn, chứng từ gợi ý để gắn | `track()` · `detail()` |
| Cảnh báo hợp đồng | Mỗi lần xem, và trong màn Kiểm tra số liệu | Kế toán; với hợp đồng Đang thực hiện và Đã hoàn thành, cảnh báo được đưa vào Kiểm tra số liệu ở mức Cảnh báo hoặc Thông tin (R6) | `checks()` |
| Số liệu thực hiện gửi TIMORI ONE | Khi Quản lý hợp đồng mở hợp đồng | Đã nghiệm thu, đã xuất / nhận hóa đơn, đã thu / trả, còn phải thu / trả, chưa xuất hóa đơn, chi phí, lãi gộp, cảnh báo, số chứng từ đã gắn | `/api/fin/contracts-status` |
| Kết quả nhận hợp đồng | Mỗi lần TIMORI ONE gửi | Mỗi lần tối đa 2.000 hợp đồng. Trả lại từng hợp đồng nhận được hay lỗi kèm lý do; Quản lý hợp đồng ghi lỗi và gửi lại ở lần sau | `/api/fin/contracts` |
| Sổ mua hàng, Sổ bán hàng | Mở mục Mua hàng hoặc Bán hàng | Mỗi chứng từ mua hoặc bán trong kỳ: số hóa đơn, đối tượng, tiền hàng, thuế, tổng, đã trả / đã thu, còn nợ, hạn thanh toán và quá hạn, tình trạng nhập / xuất kho, giá vốn và lãi gộp (bán hàng), nguồn chứng từ (hóa đơn điện tử, TIMORI ONE). Bấm dòng xem chi tiết hàng hóa; in hàng loạt tối đa 1.000 chứng từ (R7) | `registers.mjs` |
| Nhật ký | Mỗi thao tác thêm, sửa, xoá hợp đồng, nghiệm thu, phụ lục, gắn hoặc bỏ gắn chứng từ, nhận từ TIMORI ONE | Nhật ký thao tác của phần mềm kế toán: ai, lúc nào, trước và sau | `audit()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Hợp đồng ký từ ngày 15/11/2026 chỉ được lập ở Quản lý hợp đồng. Ở phần mềm kế toán chỉ nhập bổ sung hoặc sửa hợp đồng ký trước ngày này; ngày ký từ 15/11/2026 thì bị chặn, kèm gợi ý sửa về 14/11/2026 nếu ngày ký thực tế là trước 15/11/2026.
- **R2** Hợp đồng nhận từ Quản lý hợp đồng mang mã tham chiếu riêng và bị khóa thông tin gốc:
  - Kế toán chỉ sửa được Công trình / dự án và Ghi chú. Sửa trường khác thì bị chặn, kèm các trường không được sửa và hướng dẫn lập phụ lục hoặc đính chính bên đó.
  - Khi bên đó gửi bản cập nhật, công trình / dự án kế toán đã gắn được giữ nguyên.
  - Ghi chú của kế toán cũng phải được giữ. ⚠ Hiện mỗi lần cập nhật, ghi chú bị thay bằng loại hợp đồng và ghi chú của Quản lý hợp đồng.
- **R3** Nhận hợp đồng từ Quản lý hợp đồng:
  - Duyệt ký xong thì tự gửi sang; mỗi lần thay đổi bên đó (phụ lục, đính chính, chuyển trạng thái, xác nhận nghiệm thu) thì gửi lại bản mới.
  - Mỗi hợp đồng chỉ có một bản ở phần mềm kế toán; gửi lại thì cập nhật bản đã có, không tạo thêm.
  - Đối tác được tìm trong danh mục đối tượng của công ty lần lượt theo mã, mã số thuế, rồi tên. Không tìm thấy thì hợp đồng đó không được nhận, lỗi ghi rõ tên đối tác; Quản lý hợp đồng gửi lại ở lần sau. Các hợp đồng khác cùng lần gửi vẫn được nhận.
  - Nghiệm thu gửi sang thay toàn bộ nghiệm thu đã nhận lần trước, nên gửi lại không bị nhân đôi.
- **R4** Gắn chứng từ là ghi một chứng từ kế toán thuộc một hợp đồng để tính số thực hiện.
  - Kế toán chọn hợp đồng ngay khi lập chứng từ, hoặc gắn hàng loạt ở trang chi tiết hợp đồng (tối đa 500 chứng từ một lần).
  - Chứng từ thanh toán lấy từ TIMORI ONE có mã hợp đồng được tự gắn, kể cả khi chứng từ về trước hợp đồng. Bỏ gắn thì lần đồng bộ chứng từ sau gắn lại.
- **R5** Số thực hiện của hợp đồng:
  - Chỉ chứng từ đã ghi sổ, có ngày đến hết ngày đang xem, mới được tính; chứng từ nháp chỉ hiện trong danh sách đã gắn.
  - Giá trị hiện hành là giá trị chưa thuế cộng các phụ lục điều chỉnh đến ngày đang xem.
  - Đã xuất / nhận hóa đơn là tổng hóa đơn bán ra (hợp đồng bán) hoặc mua vào (hợp đồng mua) trên các chứng từ đã gắn.
  - Đã thu là tiền mặt, tiền gửi, tiền đang chuyển thu vào ghi Có phải thu khách hàng hoặc doanh thu nhận trước, trừ số trả lại khách. Đã trả là tiền chi ra ghi Nợ phải trả người bán, trừ số người bán trả lại.
  - Còn phải thu / trả bằng hóa đơn gồm thuế trừ số đã thu / trả; nếu âm là đối tác đang ứng trước.
  - Số đã thu / trả được phân bổ lần lượt vào các đợt theo thứ tự khai báo. Đợt còn thiếu mà đã qua hạn là quá hạn; còn 30 ngày trở xuống là sắp đến hạn.
  - Lãi gộp tạm tính là giá trị hợp đồng bán trừ chi phí sản xuất đã tập hợp cho công trình gắn với hợp đồng.
- **R6** Cảnh báo khi: tổng các đợt lệch giá trị gồm thuế quá 1.000 đồng; hóa đơn vượt giá trị hợp đồng; hợp đồng bán đã nghiệm thu nhiều hơn đã xuất hóa đơn; nghiệm thu vượt giá trị; có đợt quá hạn; quá ngày kết thúc mà vẫn Đang thực hiện; chi phí công trình vượt giá trị hợp đồng bán. Ngoài ra, phần đối chiếu hóa đơn báo hóa đơn chưa gắn hợp đồng, hóa đơn hoặc thanh toán vượt giá trị hợp đồng, và thuế nhà thầu.
- **R7** Sổ mua hàng, Sổ bán hàng:
  - Tiền thanh toán của mỗi đối tượng được trừ dần vào các khoản nợ theo thứ tự ngày, khoản cũ nhất trừ trước.
  - Hạn thanh toán bằng ngày chứng từ cộng số ngày được nợ khai ở đối tượng; còn nợ sau hạn này là quá hạn.
  - Chứng từ không ghi đối tượng chính thì lấy đối tượng công nợ trên dòng hạch toán.
- **R8** Hai người cùng sửa một hợp đồng: chỉ lần lưu đầu có hiệu lực, người sau được báo tải lại trước khi lưu.

**Edge case**

*Nhận hợp đồng từ Quản lý hợp đồng*

- **E1** Gửi sang mà sai khóa kết nối → từ chối toàn bộ.
- **E2** Công ty chưa có trong phần mềm kế toán → hợp đồng không được nhận, báo lỗi.
- **E3** Kế toán đã nhập bổ sung một hợp đồng cùng số → bản nhập bổ sung được nhận làm bản của Quản lý hợp đồng và bị ghi đè thông tin theo bên đó; chứng từ đã gắn được giữ.
- **E4** Hợp đồng Tạm dừng ở Quản lý hợp đồng → ở phần mềm kế toán vẫn hiện Đang thực hiện. ⚠ Hiện kế toán không biết hợp đồng đang tạm dừng.
- **E5** Quản lý hợp đồng gửi kèm công trình của hợp đồng → nên được gợi ý gắn công trình / dự án. ⚠ Hiện bỏ qua thông tin này, kế toán phải tự gắn.

*Sửa, xoá, nghiệm thu, phụ lục*

- **E6** Ghi phụ lục điều chỉnh giá trị trên hợp đồng nhận từ Quản lý hợp đồng → phải bị chặn vì giá trị gửi sang đã gồm phụ lục bên đó. ⚠ Hiện vẫn cho ghi, giá trị hợp đồng bị cộng hai lần.
- **E7** Kế toán tự ghi nghiệm thu trên hợp đồng nhận từ Quản lý hợp đồng → phải bị chặn vì nghiệm thu do người phụ trách xác nhận bên đó. ⚠ Hiện vẫn cho ghi; nghiệm thu tự ghi không bị thay khi đồng bộ nên bị cộng thêm. Kế toán cũng xoá được nghiệm thu do đồng bộ tạo.
- **E8** Ghi, xoá nghiệm thu, phụ lục hoặc gắn chứng từ cho hợp đồng Đã thanh lý, Đã hủy, hoặc vào ngày thuộc kỳ đã khóa sổ → phải bị chặn. ⚠ Hiện không kiểm tra trạng thái hợp đồng lẫn kỳ khóa sổ, nên số liệu hợp đồng của kỳ đã khóa vẫn thay đổi được.
- **E9** Kế toán trưởng xoá hợp đồng nhận từ Quản lý hợp đồng khi chưa gắn chứng từ → phải bị chặn hoặc báo sang Quản lý hợp đồng. ⚠ Hiện cho xoá; hợp đồng chỉ xuất hiện lại khi bên đó có thay đổi.

*Gắn chứng từ và tính công nợ*

- **E10** Gắn một chứng từ đang thuộc hợp đồng khác → phải báo trước khi chuyển. ⚠ Hiện chuyển luôn sang hợp đồng mới, không báo; cũng không kiểm tra đối tượng trên chứng từ có trùng đối tác của hợp đồng.
- **E11** Thanh toán bằng bù trừ công nợ, qua tạm ứng hoặc tài khoản khác ngoài tiền → không được tính vào đã thu / trả (R5). ⚠ Hiện hợp đồng thanh toán kiểu này vẫn hiện còn nợ và có thể bị cảnh báo quá hạn.
- **E12** Danh sách gợi ý để gắn chỉ gồm chứng từ cùng đối tác, chưa gắn hợp đồng, chưa hủy, từ ngày 01/01 của năm ký, tối đa 100 chứng từ mới nhất → chứng từ cũ hơn phải gắn từ ô Hợp đồng trên chứng từ.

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

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** (phần mềm Kế toán) | |
| ├ Hợp đồng | Xem; Nhập bổ sung hợp đồng (ký trước 15/11/2026), Sửa, Xoá; Gắn chứng từ, Ghi nghiệm thu, phụ lục, Gắn công trình |
| ├ Mua hàng | Xem Sổ mua hàng, In |
| └ Bán hàng | Xem Sổ bán hàng, In |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Vai trò ghi theo phần mềm Kế toán (do TIMORI ONE cấp khi đăng nhập chung), trừ các bước làm ở TIMORI ONE. Mọi tài khoản test được giao công ty VHS; thử ở công ty VHS.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người phụ trách lập, trình ký hợp đồng (TIMORI ONE) | Người phụ trách hợp đồng (TIMORI ONE) | Theo tài liệu Quản lý hợp đồng | test.phutrachhd |
| Người duyệt ký theo tuyến (TIMORI ONE) | Pháp chế, Giám đốc, Chủ tịch (TIMORI ONE) | Theo tuyến duyệt ký ở tài liệu Quản lý hợp đồng | test.phapche, test.giamdoc, test.chutich |
| Kế toán nhập bổ sung, gắn công trình, gắn chứng từ, ghi nghiệm thu | Kế toán viên | – | test.ketoan |
| Kế toán trưởng xoá hợp đồng chưa gắn chứng từ | Kế toán trưởng | – | test.kttruong hoặc test.ktth |
| Người chỉ xem | Chỉ xem | – | test.cfo |
| Người quản lý hợp đồng xem số liệu thực hiện (TIMORI ONE) | Người quản lý hợp đồng (TIMORI ONE) | – | test.qlhd |

**Kịch bản thử nhanh:**

1. Đăng nhập phần mềm Kế toán bằng test.ketoan, chọn VHS, vào Nghiệp vụ › Hợp đồng, bấm "+ Nhập bổ sung hợp đồng (ký trước 15/11/2026)": hợp đồng bán, ký ngày 01/10/2026, một khách hàng trong danh mục, giá trị 110.000.000 đ, một đợt thanh toán hạn 31/10/2026. Mong đợi: hợp đồng hiện trong danh sách.
2. test.ketoan lập và ghi sổ một chứng từ hóa đơn bán ra cho khách hàng đó (Nợ 131, Có 5113 và 33311; nếu VHS đã chọn mảng kinh doanh thì dùng một TK con của 5113) ngày 05/10/2026, rồi ở trang chi tiết hợp đồng chọn chứng từ đó và bấm "Gắn các chứng từ đã chọn vào hợp đồng". Mong đợi: hợp đồng hiện số đã xuất hóa đơn, còn phải thu, và đợt thanh toán quá hạn.
3. test.ketoan bấm "+ Nghiệm thu" và ghi một lần nghiệm thu. Mong đợi: số đã nghiệm thu cập nhật.
4. Đăng nhập test.cfo, mở hợp đồng và Nghiệp vụ › Bán hàng. Mong đợi: xem được, không có nút sửa, gắn chứng từ.
5. Đăng nhập test.kttruong, thử xoá hợp đồng. Mong đợi: bị chặn vì hợp đồng đã gắn chứng từ.
6. Luồng hợp đồng ký từ 15/11/2026: làm theo kịch bản ở tài liệu Quản lý hợp đồng (test.phutrachhd lập và trình ký); duyệt xong, hợp đồng tự hiện ở Nghiệp vụ › Hợp đồng của phần mềm Kế toán với thông tin gốc bị khóa.
