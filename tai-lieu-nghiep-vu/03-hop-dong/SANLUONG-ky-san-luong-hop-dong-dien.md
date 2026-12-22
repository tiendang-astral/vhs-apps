# Kỳ sản lượng hợp đồng điện `SANLUONG`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Chỉ đạo của Chủ tịch ngày 25/11, 04/12 và 16/12/2026 ghi trong mã nguồn; mẫu hợp đồng bán điện áp mái 164/ĐLSHO; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/contract_power.py`, `contract_rooftop.py`, `energy_stats.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Với hợp đồng bán điện của các công ty năng lượng trong Group, mỗi tháng người phụ trách hợp đồng nhập chỉ số công tơ của kỳ; phần mềm tính sản lượng theo khung giờ và tiền điện của kỳ. Sau khi chỉ số được thống nhất, người phụ trách lập đề nghị xuất hoá đơn gửi Giám đốc công ty và kế toán duyệt. Nghiệp vụ áp dụng cho hai loại: hợp đồng mua bán điện với khách hàng trong khu công nghiệp, và hợp đồng bán điện mặt trời áp mái cho Điện lực. Phần mềm còn so sánh sản lượng với kỳ trước, cùng kỳ năm trước và cảnh báo số liệu bất thường.

**Yêu cầu kỹ thuật:** Mỗi hợp đồng một kỳ cho mỗi tháng. Màn hình hiện 24 kỳ gần nhất (hợp đồng mua bán điện) hoặc 36 kỳ gần nhất (hợp đồng điện áp mái). Chưa có số liệu về khối lượng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người phụ trách nhập chỉ số công tơ của kỳ"] --> B{"Người phụ trách kiểm tra chỉ số"}
    B -- "Sai lệch (áp mái)" --> C["Người phụ trách báo sai lệch, chờ Điện lực điều chỉnh"]
    C --> A
    B -- "Thống nhất" --> D["Người phụ trách lập đề nghị xuất hoá đơn"]
    subgraph HD["Xuất hoá đơn & thu tiền"]
        E{"Giám đốc công ty → Kế toán viên → KTTH → Kế toán trưởng nhóm"}
        E -- "Đồng ý" --> F["Kế toán xuất hoá đơn, theo dõi thu tiền"]
    end
    D --> E
    E -- "Trả lại" --> D
    F --> G(["Kết thúc"])
```

Hằng tháng, người phụ trách hợp đồng nhập chỉ số công tơ: với hợp đồng điện áp mái là chỉ số Điện lực thông báo, với hợp đồng mua bán điện là chỉ số chốt công tơ của khách hàng. Người phụ trách vắng (chưa gán, đã nghỉ việc, đang nghỉ phép đã duyệt) thì QLHĐ hoặc Kế toán viên / KTTH của công ty nhập thay. Với hợp đồng áp mái, người nhập xác nhận chỉ số hoặc báo sai lệch; xác nhận thì phần mềm tự lập và gửi đề nghị xuất hoá đơn. Với hợp đồng mua bán điện, người nhập bấm lập đề nghị xuất hoá đơn từ dòng sản lượng của tháng. Đề nghị đi tuyến duyệt của Xuất hoá đơn & thu tiền; kế toán xuất hoá đơn và theo dõi tiền về.

## 2. Sơ đồ trạng thái

Sơ đồ dưới đây là của một kỳ sản lượng hợp đồng điện áp mái. Kỳ của hợp đồng mua bán điện không có trạng thái: chỉ là số liệu của tháng, việc đã lập đề nghị xuất hoá đơn hay chưa được xem ở đề nghị đó.

```mermaid
stateDiagram-v2
    state "Điện lực đã báo – chờ xác nhận" as noticed
    state "Đã báo sai lệch – chờ Điện lực điều chỉnh" as disputed
    state "Đã thống nhất – đã lập đề nghị xuất hoá đơn" as invoiced
    [*] --> noticed: Nhập chỉ số
    noticed --> disputed: Báo sai lệch
    disputed --> noticed: Nhập lại chỉ số
    noticed --> invoiced: Xác nhận
    disputed --> invoiced: Xác nhận
    invoiced --> [*]
```

Kỳ đang chờ xác nhận hoặc đã báo sai lệch thì sửa lại chỉ số được (sửa xong kỳ về Chờ xác nhận) hoặc xoá nếu nhập nhầm. Kỳ đã thống nhất không sửa, không xoá được.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Điện lực đã báo – chờ xác nhận | Đã nhập chỉ số Điện lực thông báo; bên mình phải phản hồi trong hạn hợp đồng (mặc định 1 ngày làm việc) | `noticed` |
| Đã báo sai lệch – chờ Điện lực điều chỉnh | Đã ghi nội dung sai lệch để gửi Điện lực | `disputed` |
| Đã thống nhất – đã lập đề nghị xuất hoá đơn | Đã xác nhận; phần mềm đã lập đề nghị xuất hoá đơn của kỳ | `invoiced` |

## 3. Input & Output

**Input** – thông tin nhập cho mỗi kỳ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Kỳ (tháng) | Có | Không sau tháng hiện tại. Áp mái: ngày ghi chỉ số của kỳ không sau hôm nay và không trước ngày chốt chỉ số vận hành | `period` |
| Chỉ số cũ, chỉ số mới từng khung giờ | Có, ít nhất một khung giờ | Bình thường, cao điểm, thấp điểm; không âm; chỉ số mới không nhỏ hơn chỉ số cũ; nhập đủ cả cũ và mới | `*_old` · `*_new` |
| Thay công tơ | Không | Đánh dấu khi chỉ số đầu kỳ là chỉ số đầu của công tơ mới | `replaced` |
| Ngày ghi chỉ số | Không | Áp mái: mặc định theo lịch ghi của Điện lực | `read_date` |
| Ghi chú | Không | Tối đa 500 ký tự (mua bán điện) / 1.000 ký tự (áp mái) | `note` |

**Theo loại** – điểm khác nhau giữa hai loại hợp đồng điện:

| | Hợp đồng mua bán điện | Hợp đồng bán điện áp mái |
|---|---|---|
| Mã loại | `ppa` | `rooftop` |
| Bên mua | Khách hàng sử dụng điện | Tổng công ty Điện lực |
| Chỉ số nhập | Từng điểm đo theo bảng điểm đo (mỗi điểm một hệ số nhân), hoặc nhập thẳng sản lượng từng khung giờ | Chiều nhận (Điện lực mua – tính tiền) bắt buộc; chiều giao (Điện lực bán cho mình) không bắt buộc |
| Sản lượng | (Chỉ số mới − chỉ số cũ) × hệ số nhân của điểm đo | (Chỉ số mới − chỉ số cũ) × hệ số nhân, cộng ba khung giờ |
| Tiền điện | Sản lượng từng khung giờ × đơn giá khung giờ; có nhiều mục đích sử dụng thì chia sản lượng theo mục đích (công tơ gắn mục đích, hoặc nhập sản lượng mục đích phụ, phần còn lại cho mục đích chính) × đơn giá từng mục đích | Sản lượng × đơn giá năm của kỳ (một giá cho mọi khung giờ, theo văn bản Điện lực gửi hằng năm); thuế GTGT bằng 0 nếu dùng hoá đơn GTGT trực tiếp |
| Thông tin phải có trước | Thông số điện của hợp đồng | Hệ số nhân và đơn giá của năm |
| Lưu kỳ | Mỗi tháng một bản ghi; nhập lại thì ghi đè | Có trạng thái (mục 2) |
| Lập đề nghị xuất hoá đơn | Người nhập bấm từ dòng sản lượng tháng; có thể lưu nháp hoặc gửi | Tự lập và gửi khi xác nhận chỉ số; hạn thanh toán theo số ngày làm việc của hợp đồng (mặc định 7) |
| Cảnh báo riêng | Chưa nhập sản lượng tháng trước; hai tháng liền dưới 60% sản lượng dự kiến; vượt 130% sản lượng dự kiến | Điện lực quá hạn thông báo chỉ số (tối đa 6 kỳ); quá hạn phản hồi; Điện lực chậm thanh toán kèm lãi chậm trả ước tính; hiệu suất ngoài 1,5–6,5 kWh/kWp/ngày; lệch quá 40% so với cùng kỳ năm trước |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Sản lượng và tiền điện của kỳ | Khi lưu kỳ | Thẻ Thông số điện / Thông số điện áp mái của hợp đồng | `contract_power_readings` · `contract_rooftop_periods` |
| Đề nghị xuất hoá đơn | Áp mái: khi xác nhận; mua bán điện: khi người nhập lập | Xuất hoá đơn & thu tiền, gắn hợp đồng và tháng của kỳ | `sinv_plans` (`source` = `power` / `rooftop`) |
| Thống kê sản lượng | Khi xem | Thẻ Thống kê sản lượng: 12 kỳ gần nhất so với kỳ trước và cùng kỳ năm trước, lũy kế năm; dashboard tổng hợp 13 tháng | `energy_stats` |
| Cảnh báo | Khi xem | Thẻ của hợp đồng; việc cần làm của người phụ trách / QLHĐ (áp mái) | `supply()` · `checks()` · `inbox_items()` |
| Tiền điện theo năm | Khi xem giá trị theo năm | Dùng làm giá trị thuộc năm của hợp đồng điện (HOPDONG) | `series()` |
| Lịch sử | Mỗi lần nhập, sửa, xác nhận, báo sai lệch, xoá | Lịch sử hợp đồng | `log()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ người phụ trách hợp đồng nhập, xác nhận chỉ số; người phụ trách vắng thì QLHĐ hoặc Kế toán viên / KTTH của công ty làm thay.
- **R2** Chỉ nhập kỳ cho hợp đồng đã có hiệu lực (đang thực hiện, tạm dừng hoặc đã thực hiện xong).
- **R3** Mỗi hợp đồng chỉ có một kỳ cho mỗi tháng.
- **R4** Chỉ số mới không được nhỏ hơn chỉ số cũ; đã thay công tơ thì nhập chỉ số cũ là chỉ số đầu của công tơ mới.
- **R5** Sản lượng bằng hiệu chỉ số nhân hệ số nhân; tiền điện bằng sản lượng nhân đơn giá áp dụng cho kỳ.
- **R6** Kỳ áp mái chỉ tính được khi đã có hệ số nhân và đơn giá của năm.
- **R7** Kỳ áp mái đã thống nhất không sửa, không xoá được.
- **R8** Báo sai lệch phải ghi nội dung sai lệch.
- **R9** Không đổi hệ số nhân của hợp đồng áp mái đã ký khi còn kỳ chờ xác nhận tính theo hệ số cũ.
- **R10** Sản lượng mục đích phụ không được vượt sản lượng công tơ dùng chung.
- **R11** Đề nghị xuất hoá đơn của kỳ đi qua Giám đốc công ty rồi tới kế toán, như mọi đề nghị xuất hoá đơn lập từ hợp đồng.

**Edge case**

*Khi nhập*

- **E1** Nhập kỳ chưa tới ngày ghi chỉ số, hoặc trước ngày vận hành (áp mái) → phần mềm chặn.
- **E2** Thiếu đơn giá năm hoặc hệ số nhân (áp mái) → phần mềm chặn và chỉ ra ô cần khai (R6).
- **E3** Chỉ số đầu kỳ khác chỉ số cuối kỳ trước mà không đánh dấu thay công tơ → phần mềm cảnh báo, vẫn cho lưu.
- **E4** Điện lực thay đổi ngày ghi chỉ số → khai lịch ghi mới từ kỳ áp dụng ở Thông số điện áp mái; các kỳ từ đó tính theo ngày mới.
- **E5** Người phụ trách đang nghỉ phép → QLHĐ hoặc Kế toán viên nhập thay (R1).

*Khi xác nhận và lập đề nghị*

- **E6** Quá hạn phản hồi chỉ số của Điện lực → theo hợp đồng coi như đã thống nhất; phần mềm chỉ cảnh báo, người phụ trách vẫn phải bấm xác nhận.
- **E7** Kỳ đã báo sai lệch nhưng người phụ trách bấm xác nhận luôn mà không nhập lại → phần mềm cho phép và lập đề nghị theo chỉ số đang lưu.
- **E8** Đề nghị xuất hoá đơn của kỳ áp mái bị hủy → kỳ phải mở lại để sửa và lập đề nghị mới. ⚠ Hiện kỳ vẫn ở Đã thống nhất, không sửa, không xoá và không lập lại đề nghị được.
- **E9** Lập hai đề nghị xuất hoá đơn cho cùng một tháng của hợp đồng mua bán điện → phải bị chặn. ⚠ Hiện chỉ màn hình ẩn nút khi tháng đã có đề nghị; gọi thẳng vào phần mềm vẫn lập được.
- **E10** Sửa sản lượng tháng của hợp đồng mua bán điện sau khi đã lập đề nghị xuất hoá đơn → phải bị chặn hoặc báo kế toán. ⚠ Hiện phần mềm cho ghi đè bất cứ lúc nào, đề nghị đã lập không đổi theo và không có cảnh báo.
- **E11** Hai người cùng xác nhận một kỳ áp mái cùng lúc → chỉ một đề nghị được lập. ⚠ Hiện phần mềm kiểm tra trạng thái rồi mới ghi, không khoá bản ghi, nên khi chạy trên PostgreSQL có thể lập hai đề nghị.

*Theo dõi sau khi xuất hoá đơn*

- **E12** Điện lực chưa thông báo chỉ số quá số ngày làm việc của hợp đồng (mặc định 5) → phần mềm đưa vào việc cần làm của người phụ trách / QLHĐ, tối đa 6 kỳ gần nhất.
- **E13** Điện lực chậm thanh toán sau hạn → phần mềm cảnh báo số ngày chậm, số còn phải thu và lãi chậm trả ước tính theo lãi suất trong hợp đồng.
- **E14** Sản lượng giảm từ 30% so với kỳ trước, tăng từ 50% so với kỳ trước, hoặc giảm từ 20% so với cùng kỳ năm trước → phần mềm cảnh báo trên thẻ Thống kê sản lượng.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người phụ trách hợp đồng | Nhập, sửa, xoá kỳ; xác nhận hoặc báo sai lệch (áp mái); lập đề nghị xuất hoá đơn của kỳ | `executor_id` |
| QLHĐ, Kế toán viên / KTTH của công ty | Như người phụ trách, chỉ khi người phụ trách vắng (chưa gán, nghỉ việc, đang nghỉ phép đã duyệt hôm nay) | `contract_mgr` · `staff` · `chief_accountant` |
| Người phụ trách, QLHĐ | Khai thông số điện (hệ số nhân, đơn giá, lịch ghi chỉ số…) | `can_draft()` |
| Giám đốc công ty, Kế toán viên, KTTH, Kế toán trưởng nhóm | Duyệt hoặc trả lại đề nghị xuất hoá đơn của kỳ (ở Xuất hoá đơn & thu tiền) | `ctdir` · `ktv` · `ktth` · `ktt` |
| Người xem hợp đồng | Xem kỳ, thống kê sản lượng theo quyền xem hợp đồng (HOPDONG) | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Kỳ sản lượng | Số liệu điện của một tháng của một hợp đồng | `period` |
| Khung giờ | Bình thường, cao điểm, thấp điểm | `normal` · `peak` · `offpeak` |
| Hệ số nhân | Hệ số quy đổi chỉ số công tơ ra điện năng (theo TI, TU) | `multiplier` |
| Chiều nhận / chiều giao | Áp mái: chiều nhận là điện mình phát lên lưới, Điện lực mua; chiều giao là điện Điện lực bán cho mình | `recv` · `deliv` |
| Sản lượng dự kiến (Atb) | Sản lượng trung bình một tháng khai trong hợp đồng mua bán điện | `a_month` |
| Ngày chốt chỉ số vận hành | Ngày bắt đầu áp giá của hệ thống áp mái | `cod_date` |
| Hiệu suất phát | Sản lượng chia công suất lắp đặt chia số ngày của kỳ (kWh/kWp/ngày) | `yield` |
| Hoá đơn GTGT trực tiếp | Hình thức hoá đơn không tính thuế GTGT trên tiền điện, gửi kèm bảng kê và giấy nộp thuế | `vat_direct` |
| Người phụ trách vắng | Chưa gán người phụ trách, người đó đã nghỉ việc, hoặc đang nghỉ phép đã duyệt hôm nay | `executor_absent()` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Quản lý hợp đồng (HOPDONG) | Cung cấp hợp đồng, thông số điện (điểm đo, hệ số nhân, đơn giá, lịch ghi chỉ số), người phụ trách. Đổi đơn giá, sản lượng dự kiến của hợp đồng đã ký phải lập đính chính ở đó. Nhận lại tiền điện các kỳ để tính giá trị theo năm |
| Xuất hoá đơn & thu tiền | Nhận đề nghị xuất hoá đơn của kỳ, đi tuyến duyệt, kế toán xuất hoá đơn; trả lại tình trạng đã xuất, đã thu để theo dõi hạn thanh toán của Điện lực |
| Nghỉ phép | Cho biết người phụ trách đang nghỉ phép để chuyển việc nhập cho người thay |
| Dashboard hợp đồng | Lấy tổng hợp sản lượng điện 13 tháng và các cảnh báo; chỉ là báo cáo |
