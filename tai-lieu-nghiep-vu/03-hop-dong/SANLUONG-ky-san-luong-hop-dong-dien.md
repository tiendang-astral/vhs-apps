# Kỳ sản lượng hợp đồng điện `SANLUONG`

> **Căn cứ:** Chỉ đạo của Chủ tịch ngày 25/11, 04/12 và 16/12/2026 ghi trong mã nguồn; mẫu hợp đồng bán điện áp mái 164/ĐLSHO; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/contract_power.py`, `contract_rooftop.py`, `energy_stats.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Với hợp đồng bán điện của các công ty năng lượng trong Group, mỗi tháng người phụ trách hợp đồng nhập chỉ số công tơ của kỳ; phần mềm tính sản lượng theo khung giờ và tiền điện của kỳ. Sau khi chỉ số được thống nhất, người phụ trách lập đề nghị xuất hoá đơn gửi Giám đốc công ty và kế toán duyệt. Nghiệp vụ áp dụng cho hai loại: hợp đồng mua bán điện với khách hàng trong khu công nghiệp, và hợp đồng bán điện mặt trời áp mái cho Điện lực. Phần mềm còn so sánh sản lượng với kỳ trước, cùng kỳ năm trước và cảnh báo số liệu bất thường.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người phụ trách nhập chỉ số công tơ của kỳ"] --> B{"Người phụ trách kiểm tra chỉ số"}
    B -- "Báo sai lệch (áp mái)" --> C["Chờ Điện lực điều chỉnh"]
    C --> A
    B -- "Xác nhận" --> D["Người phụ trách lập đề nghị xuất hoá đơn"]
    subgraph HD["Xuất hoá đơn & thu tiền"]
        E{"Giám đốc công ty → Kế toán viên → KTTH → Kế toán trưởng nhóm"}
        E -- "Đồng ý" --> F["Kế toán xuất hoá đơn, theo dõi thu tiền"]
    end
    D --> E
    E -- "Trả lại" --> D
    F --> G(["Kết thúc"])
```

## 2. Sơ đồ trạng thái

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

**Ghi chú**

- Sơ đồ là của kỳ hợp đồng điện áp mái. Kỳ hợp đồng mua bán điện không có trạng thái: chỉ là số liệu của tháng; đã lập đề nghị xuất hoá đơn hay chưa thì xem ở đề nghị đó.
- Kỳ chờ xác nhận hoặc đã báo sai lệch: sửa lại chỉ số được (sửa xong về Chờ xác nhận), hoặc xoá nếu nhập nhầm.
- Kỳ đã thống nhất: không sửa, không xoá được.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Điện lực đã báo – chờ xác nhận | Đã nhập chỉ số Điện lực thông báo; bên mình phải phản hồi trong hạn hợp đồng (mặc định 1 ngày làm việc) | `noticed` | `save_period()` (nhập, sửa kỳ) |
| Đã báo sai lệch – chờ Điện lực điều chỉnh | Đã ghi nội dung sai lệch để gửi Điện lực | `disputed` | `dispute` |
| Đã thống nhất – đã lập đề nghị xuất hoá đơn | Đã xác nhận; phần mềm đã lập đề nghị xuất hoá đơn của kỳ | `invoiced` | `confirm` |

## 3. Input & Output

**Input** – thông tin nhập cho mỗi kỳ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Kỳ (tháng) | Có | Không sau tháng hiện tại. Áp mái: ngày ghi chỉ số của kỳ không sau hôm nay và không trước ngày chốt chỉ số vận hành (ngày bắt đầu áp giá) | `period` |
| Chỉ số cũ, chỉ số mới từng khung giờ | Có, ít nhất một khung giờ | Bình thường, cao điểm, thấp điểm; không âm; chỉ số mới không nhỏ hơn chỉ số cũ; nhập đủ cả cũ và mới | `*_old` · `*_new` |
| Thay công tơ | Không | Đánh dấu khi chỉ số đầu kỳ là chỉ số đầu của công tơ mới | `replaced` |
| Ngày ghi chỉ số | Không | Áp mái: mặc định theo lịch ghi của Điện lực | `read_date` |
| Ghi chú | Không | Tối đa 500 ký tự (mua bán điện) / 1.000 ký tự (áp mái) | `note` |

**Theo loại** – điểm khác nhau giữa hai loại hợp đồng điện:

| | Hợp đồng mua bán điện | Hợp đồng bán điện áp mái |
|---|---|---|
| Mã loại | `ppa` | `rooftop` |
| Bên mua | Khách hàng sử dụng điện | Tổng công ty Điện lực |
| Chỉ số nhập | Chỉ số chốt công tơ của khách hàng, từng điểm đo theo bảng điểm đo (mỗi điểm một hệ số nhân), hoặc nhập thẳng sản lượng từng khung giờ | Chỉ số Điện lực thông báo. Chiều nhận (điện mình phát lên lưới, Điện lực mua – tính tiền) bắt buộc; chiều giao (Điện lực bán cho mình) không bắt buộc |
| Sản lượng | (Chỉ số mới − chỉ số cũ) × hệ số nhân của điểm đo | (Chỉ số mới − chỉ số cũ) × hệ số nhân, cộng ba khung giờ |
| Tiền điện | Sản lượng từng khung giờ × đơn giá khung giờ; có nhiều mục đích sử dụng thì chia sản lượng theo mục đích (công tơ gắn mục đích, hoặc nhập sản lượng mục đích phụ, phần còn lại cho mục đích chính) × đơn giá từng mục đích | Sản lượng × đơn giá năm của kỳ (một giá cho mọi khung giờ, theo văn bản Điện lực gửi hằng năm); thuế GTGT bằng 0 nếu dùng hoá đơn GTGT trực tiếp (không tính thuế trên tiền điện, gửi kèm bảng kê và giấy nộp thuế) |
| Thông tin phải có trước | Thông số điện của hợp đồng | Hệ số nhân và đơn giá của năm |
| Lưu kỳ | Mỗi tháng một bản ghi; nhập lại thì ghi đè | Có trạng thái (mục 2) |
| Lập đề nghị xuất hoá đơn | Người nhập bấm từ dòng sản lượng tháng; có thể lưu nháp hoặc gửi | Tự lập và gửi khi xác nhận chỉ số; hạn thanh toán theo số ngày làm việc của hợp đồng (mặc định 7) |
| Cảnh báo riêng | Chưa nhập sản lượng tháng trước; hai tháng liền dưới 60% sản lượng dự kiến (sản lượng trung bình một tháng khai trong hợp đồng); vượt 130% sản lượng dự kiến | Điện lực quá hạn thông báo chỉ số (tối đa 6 kỳ); quá hạn phản hồi; Điện lực chậm thanh toán kèm lãi chậm trả ước tính; hiệu suất phát (sản lượng ÷ công suất lắp đặt ÷ số ngày của kỳ) ngoài 1,5–6,5 kWh/kWp/ngày; lệch quá 40% so với cùng kỳ năm trước |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Sản lượng và tiền điện của kỳ | Khi lưu kỳ | Thẻ Thông số điện / Thông số điện áp mái của hợp đồng; hiện 24 kỳ gần nhất (mua bán điện) hoặc 36 kỳ gần nhất (áp mái) | `contract_power_readings` · `contract_rooftop_periods` |
| Đề nghị xuất hoá đơn | Áp mái: khi xác nhận; mua bán điện: khi người nhập lập | Xuất hoá đơn & thu tiền, gắn hợp đồng và tháng của kỳ | `sinv_plans` (`source` = `power` / `rooftop`) |
| Thống kê sản lượng | Khi xem | Thẻ Thống kê sản lượng: 12 kỳ gần nhất so với kỳ trước và cùng kỳ năm trước, lũy kế năm; dashboard tổng hợp 13 tháng | `energy_stats` |
| Cảnh báo | Khi xem | Thẻ của hợp đồng; việc cần làm của người phụ trách / QLHĐ (áp mái) | `supply()` · `checks()` · `inbox_items()` |
| Tiền điện theo năm | Khi xem giá trị theo năm | Dùng làm giá trị thuộc năm của hợp đồng điện (HOPDONG) | `series()` |
| Lịch sử | Mỗi lần nhập, sửa, xác nhận, báo sai lệch, xoá | Lịch sử hợp đồng | `log()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Người phụ trách hợp đồng nhập và xác nhận chỉ số. Người phụ trách vắng thì QLHĐ hoặc Kế toán viên / KTTH của công ty làm thay. Vắng là: chưa gán người phụ trách, người đó đã nghỉ việc, hoặc đang nghỉ phép đã duyệt hôm nay.
- **R2** Chỉ nhập kỳ cho hợp đồng đã có hiệu lực (đang thực hiện, tạm dừng hoặc đã thực hiện xong).
- **R3** Mỗi hợp đồng chỉ có một kỳ cho mỗi tháng.
- **R4** Kỳ áp mái chỉ nhập được khi đã khai hệ số nhân và đơn giá của năm. Hệ số nhân là hệ số quy đổi chỉ số công tơ ra điện năng (theo TI, TU). Thiếu thì phần mềm chặn và chỉ ra ô cần khai.
- **R5** Báo sai lệch phải ghi nội dung sai lệch.
- **R6** Không đổi hệ số nhân của hợp đồng áp mái đã ký khi còn kỳ chờ xác nhận tính theo hệ số cũ. ⚠ Hiện kỳ đã báo sai lệch không được tính: vẫn đổi được hệ số nhân rồi xác nhận kỳ đó theo hệ số cũ.
- **R7** Sản lượng mục đích phụ không được vượt sản lượng công tơ dùng chung.
- **R8** Đổi đơn giá, sản lượng dự kiến của hợp đồng đã ký phải lập đính chính ở Quản lý hợp đồng.

**Edge case**

*Khi nhập*

- **E1** Chỉ số đầu kỳ khác chỉ số cuối kỳ trước mà không đánh dấu thay công tơ → phần mềm cảnh báo, vẫn cho lưu.
- **E2** Điện lực thay đổi ngày ghi chỉ số → khai lịch ghi mới từ kỳ áp dụng ở Thông số điện áp mái; các kỳ từ đó tính theo ngày mới.

*Khi xác nhận và lập đề nghị*

- **E3** Quá hạn phản hồi chỉ số của Điện lực → theo hợp đồng coi như đã thống nhất; phần mềm chỉ cảnh báo, người phụ trách vẫn phải bấm xác nhận.
- **E4** Kỳ đã báo sai lệch, người phụ trách xác nhận luôn mà không nhập lại → được; đề nghị lập theo chỉ số đang lưu.
- **E5** Đề nghị xuất hoá đơn của kỳ áp mái bị hủy → kỳ phải mở lại để sửa và lập đề nghị mới. ⚠ Hiện kỳ vẫn ở Đã thống nhất, không sửa, không xoá, không lập lại đề nghị được.
- **E6** Lập hai đề nghị xuất hoá đơn cho cùng một tháng của hợp đồng mua bán điện → phải bị chặn. ⚠ Hiện chỉ ẩn nút trên màn hình; vẫn có cách lập được đề nghị thứ hai.
- **E7** Sửa sản lượng tháng của hợp đồng mua bán điện sau khi đã lập đề nghị xuất hoá đơn → phải bị chặn hoặc báo kế toán. ⚠ Hiện sửa được bất cứ lúc nào, đề nghị đã lập không đổi theo, không có cảnh báo.
- **E8** Hai người cùng xác nhận một kỳ áp mái cùng lúc → chỉ một đề nghị được lập. ⚠ Hiện có thể lập ra hai đề nghị.

*Theo dõi sau khi xuất hoá đơn*

- **E9** Điện lực chưa thông báo chỉ số quá số ngày làm việc của hợp đồng (mặc định 5) → đưa vào việc cần làm của người phụ trách / QLHĐ, tối đa 6 kỳ gần nhất.
- **E10** Điện lực chậm thanh toán sau hạn → cảnh báo số ngày chậm, số còn phải thu và lãi chậm trả ước tính theo lãi suất trong hợp đồng.
- **E11** Sản lượng giảm từ 30% hoặc tăng từ 50% so với kỳ trước, hoặc giảm từ 20% so với cùng kỳ năm trước → cảnh báo trên thẻ Thống kê sản lượng.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người phụ trách hợp đồng | Nhập, sửa, xoá kỳ; xác nhận hoặc báo sai lệch (áp mái); lập đề nghị xuất hoá đơn của kỳ | `executor_id` |
| QLHĐ, Kế toán viên / KTTH của công ty | Như người phụ trách, chỉ khi người phụ trách vắng (R1) | `contract_mgr` · `staff` · `chief_accountant` |
| Người phụ trách, QLHĐ | Khai thông số điện (hệ số nhân, đơn giá, lịch ghi chỉ số…) | `can_draft()` |
| Giám đốc công ty, Kế toán viên, KTTH, Kế toán trưởng nhóm | Duyệt hoặc trả lại đề nghị xuất hoá đơn của kỳ (ở Xuất hoá đơn & thu tiền) | `ctdir` · `ktv` · `ktth` · `ktt` |
| Người xem hợp đồng | Xem kỳ, thống kê sản lượng theo quyền xem hợp đồng (HOPDONG) | – |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Hợp đồng** | |
| ├ Quản lý hợp đồng › hợp đồng › tab Thông số điện | Khai thông số, nhập chỉ số, lập đề nghị xuất hoá đơn (mua bán điện) |
| ├ Quản lý hợp đồng › hợp đồng › tab Thông số điện áp mái | Khai thông số, nhập chỉ số, xác nhận, báo sai lệch, xoá (áp mái) |
| └ Quản lý hợp đồng › hợp đồng › tab Thống kê sản lượng | Xem sản lượng, so sánh, cảnh báo |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người phụ trách hợp đồng: nhập chỉ số, lập đề nghị xuất hoá đơn | Phụ trách hợp đồng | Là người phụ trách của hợp đồng điện; được giao VHS | test.phutrachhd |
| Người nhập thay khi người phụ trách vắng | Quản lý hợp đồng, Kế toán viên hoặc KTTH | Được giao VHS; chỉ khi người phụ trách chưa gán, đã nghỉ việc hoặc đang nghỉ phép đã duyệt hôm nay | test.qlhd, test.ketoan, test.ktth |
| Giám đốc công ty duyệt đề nghị xuất hoá đơn | Giám đốc | Là Giám đốc của VHS | test.giamdoc |
| Kế toán viên tiếp nhận | Kế toán viên | Được giao VHS | test.ketoan |
| KTTH duyệt | KTTH | Được giao VHS | test.ktth |
| Kế toán trưởng nhóm duyệt | Kế toán trưởng nhóm | Được giao VHS | test.kttruong |
| Điện lực, khách hàng mua điện | Ở ngoài phần mềm | – | Không cần tài khoản |

**Kịch bản thử nhanh:**

1. Chuẩn bị: một hợp đồng loại "Mua bán điện (PPA, DPPA, bán lẻ điện trong KCN)" của VHS, người phụ trách là test.phutrachhd, đã duyệt ký theo kịch bản của Quản lý hợp đồng, đã khai tab Thông số điện (điểm đo, hệ số nhân, đơn giá).
2. Đăng nhập test.phutrachhd → mở hợp đồng → tab Thông số điện → Ghi chỉ số công tơ cuối tháng cho tháng 12/2026 → Lưu sản lượng. Mong đợi: sản lượng bằng chỉ số mới trừ chỉ số cũ nhân hệ số nhân; có tiền điện của kỳ.
3. Lập đề nghị xuất hoá đơn từ dòng sản lượng tháng 12/2026. Mong đợi: đề nghị chờ Giám đốc công ty duyệt.
4. test.giamdoc duyệt ở Đề nghị › Việc chờ tôi duyệt; tiếp theo test.ketoan, test.ktth, test.kttruong lần lượt duyệt ở Nghiệp vụ › Xuất hóa đơn & thu tiền. Mong đợi: đề nghị chuyển chờ xuất hoá đơn.
5. Mở tab Thống kê sản lượng. Mong đợi: kỳ vừa nhập hiện ra; nhập lại cùng tháng thì kỳ được sửa, không thêm kỳ mới.
6. Thử người nhập thay: test.phutrachhd xin nghỉ phép hôm nay và được duyệt (xem tài liệu Nghỉ phép). Mong đợi: test.qlhd nhập được chỉ số; trước khi đơn nghỉ được duyệt thì test.qlhd bị chặn.
