# Thang lương & mức đóng BHXH `BHXH`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 17/11, 27/11 và 01/12/2026 (thang lương đóng BHXH ban hành 01/12/2026); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/inslevel.py`, `hrreq.py`, `insurance.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Chủ tịch ban hành thang lương đóng BHXH dùng chung toàn Group, gồm 9 chức danh, mỗi chức danh 15 bậc. Khi khai nhân viên, HCNS chọn chức danh và bậc để phần mềm lấy mức lương đóng bảo hiểm; mức khác thang (ví dụ kế thừa mức đã đóng ở công ty cũ) hoặc không đóng bảo hiểm thì phải ghi lý do. Đổi mức đóng của người đã có mức được duyệt (tăng hằng năm, đổi bậc…) phải qua Trưởng phòng HCNS và Giám đốc khối duyệt, có tháng bắt đầu áp dụng. Mức đã duyệt là căn cứ duy nhất để bảng lương tính bảo hiểm.

**Yêu cầu kỹ thuật:** Mức đóng tối thiểu 3.700.000 đồng (lương tối thiểu vùng IV từ 01/01/2026). Chưa có số liệu về khối lượng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Chủ tịch ban hành thang lương"] --> B["HCNS khai hoặc đổi mức đóng cho nhân viên"]
    B --> C{"Duyệt theo tuyến"}
    C -- "Từ chối" --> B
    C -- "Duyệt xong" --> D
    subgraph BL["Bảng lương"]
        D["HCNS lập bảng lương theo mức đã duyệt"]
    end
    D --> E(["Kết thúc"])
```

Chủ tịch ban hành và sửa thang lương; Trưởng phòng HCNS có thể khai thêm bảng mức đóng theo vị trí cho từng công ty. HCNS khai mức đóng cho nhân viên ở hồ sơ nhân sự: lần đầu khi khai nhân viên mới, sau đó mỗi khi đổi mức. Khai báo đi theo tuyến ở bảng dưới. Duyệt xong, mức mới được ghi vào hồ sơ cùng tháng bắt đầu áp dụng; từ tháng đó bảng lương tính bảo hiểm theo mức mới, các tháng trước vẫn theo mức cũ.

**Tuyến duyệt**

Tuyến duyệt phụ thuộc vào loại khai báo và người khai:

| Khai báo | Người khai | Các bước duyệt | Mã |
|---|---|---|---|
| Mức đóng của nhân viên mới | Nhân viên HCNS hoặc Trưởng phòng HCNS | Theo tuyến khai nhân viên mới (xem HOSONS) | `hrh → ktth → dir` |
| Mức đóng lần đầu của người đã có hồ sơ | Nhân viên HCNS | Trưởng phòng HCNS | `hrh` |
| Đổi mức đóng đã được duyệt | Nhân viên HCNS | Trưởng phòng HCNS → Giám đốc khối | `hrh → dir` |
| Đổi mức đóng đã được duyệt | Trưởng phòng HCNS | Giám đốc khối | `dir` |
| Mọi khai báo mức đóng | Chủ tịch | Không cần duyệt; có hiệu lực ngay | – |
| Thang lương, bảng mức đóng theo vị trí | Chủ tịch, Trưởng phòng HCNS | Không cần duyệt | – |

- Công ty chưa có Giám đốc khối, hoặc Giám đốc khối chính là người được đổi mức, thì Chủ tịch duyệt thay ở bước cuối.
- Chưa có Trưởng phòng HCNS thì bỏ bước Trưởng phòng HCNS. Cả tuyến không có ai thì khai báo có hiệu lực ngay.
- Chỉ chọn lại chức danh, bậc mà mức đóng không đổi thì không tính là đổi mức.

## 2. Sơ đồ trạng thái

Sơ đồ dưới là vòng đời của một đề nghị đổi mức đóng bảo hiểm.

```mermaid
stateDiagram-v2
    state "Chờ Trưởng phòng HCNS" as hrh
    state "Chờ Giám đốc khối" as dir
    state "Chờ Chủ tịch" as chair
    state "Đã duyệt" as approved
    state "Bị từ chối" as rejected
    state "Đã rút lại" as cancelled
    [*] --> hrh: Nhân viên HCNS khai
    [*] --> dir: Trưởng phòng HCNS khai
    hrh --> dir: Duyệt
    hrh --> chair: Duyệt (không có Giám đốc khối)
    dir --> approved: Duyệt, ghi mức mới
    chair --> approved: Duyệt, ghi mức mới
    hrh --> rejected: Từ chối
    hrh --> cancelled: Người khai rút lại
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

Ở mọi bước đang chờ, người duyệt có thể từ chối (phải ghi lý do) và người khai có thể rút lại. Chủ tịch duyệt thay được ở mọi bước khi mở chi tiết. Đề nghị bị từ chối hoặc đã rút lại không mở lại được.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Trưởng phòng HCNS | Nhân viên HCNS đã khai, chờ Trưởng phòng HCNS duyệt | `pending` · `step=hrh` |
| Chờ Giám đốc khối | Chờ Giám đốc khối của công ty duyệt | `pending` · `step=dir` |
| Chờ Chủ tịch | Công ty chưa có Giám đốc khối, chờ Chủ tịch duyệt | `pending` · `step=chair` |
| Đã duyệt | Mức mới đã ghi vào hồ sơ, kèm tháng áp dụng | `approved` |
| Bị từ chối | Người duyệt từ chối; mức cũ giữ nguyên | `rejected` |
| Đã rút lại | Người khai rút lại trước khi được duyệt | `cancelled` |

## 3. Input & Output

**Input** – thông tin nhập vào thang lương và bảng mức đóng theo vị trí:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Mức đóng của một bậc trong thang lương | Có | Chỉ Chủ tịch sửa; tối thiểu 3.700.000 đồng; cao hơn bậc liền dưới và thấp hơn bậc liền trên của cùng chức danh | `ins_scale.amount` |
| Công ty (bảng theo vị trí) | Có | Công ty đang có | `ins_levels.company_id` |
| Vị trí | Có | Tối đa 120 ký tự; không trùng vị trí đang dùng của cùng công ty | `ins_levels.title` |
| Mức đóng theo vị trí | Có | Tối thiểu 3.700.000 đồng | `ins_levels.ins_salary` |
| Ghi chú | Không | Tối đa 300 ký tự | `ins_levels.note` |

Thông tin HCNS nhập ở hồ sơ nhân viên:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Chức danh theo thang lương | Có, trừ khi chọn vị trí hoặc nhập mức kèm lý do | Phải có trong thang lương | `scale_title` |
| Bậc | Khi đã chọn chức danh | Bậc 1 đến 15. Người đã đóng ở công ty cũ để trống bậc và nhập mức kế thừa | `scale_step` |
| Vị trí theo bảng của công ty | Không | Vị trí đang dùng của đúng công ty của nhân viên | `ins_level_id` |
| Mức đóng | Không | Để trống thì lấy theo bậc hoặc vị trí; tối thiểu 3.700.000 đồng | `ins_salary` |
| Lý do | Khi mức khác bậc hoặc vị trí, ngoài bậc, không theo thang, hoặc không đóng | Tối đa 300 ký tự | `ins_note` |
| Không đóng bảo hiểm | Không | Bật thì phải ghi lý do (ví dụ cộng tác viên, khoán việc, đang hưởng lương hưu); xoá các ô mức đóng | `no_ins` |
| Ngày bắt đầu đóng bảo hiểm | Không | Không trước ngày làm chính thức (ngày sau ngày hết thử việc), hoặc ngày vào làm nếu không thử việc | `ins_start` |
| Mức mới áp dụng từ tháng | Khi đổi mức | Để trống là tháng này; lùi tối đa 1 tháng; khai trước tối đa 12 tháng | `ins_from` → `ins_eff_from` |

**Thang lương** – mức đóng ban hành ngày 01/12/2026 (nghìn đồng), Chủ tịch sửa được từng ô:

| Chức danh | Cấp bậc | Bậc 1 | Bậc 15 | Mã |
|---|---|---|---|---|
| Tổng giám đốc | L11, 12, 13 | 7.712 | 46.512 | `SCALE_SEED` |
| Phó tổng giám đốc | L10 | 7.412 | 39.612 | |
| Giám đốc | L10, 9 | 7.112 | 27.212 | |
| Trưởng phòng cấp 1 | L9 | 6.812 | 23.812 | |
| Trưởng phòng cấp 2 | L8, 7 | 6.512 | 19.412 | |
| Phó phòng | L6 | 6.212 | 15.312 | |
| Trưởng nhóm | L5 | 5.912 | 11.712 | |
| Chuyên viên | L4, 3 | 5.612 | 10.912 | |
| Nhân viên | L2, 1 | 5.310 | 10.400 | |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Mức đóng đã duyệt | Khi khai báo duyệt xong | Hồ sơ nhân sự: mức mới, mức cũ, tháng áp dụng | `ins_salary` · `ins_prev_salary` · `ins_eff_from` |
| Mô tả cho người duyệt | Khi khai | Một dòng: tăng hay giảm bao nhiêu, mức cũ, mức mới, hiệu lực từ ngày 01 của tháng áp dụng, chức danh, bậc và lý do | `describe()` · `_summary()` |
| Thông báo chờ duyệt, kết quả | Khi khai, chuyển bước, duyệt xong, từ chối | Người giữ bước tiếp theo; người khai | `_notify()` |
| Cập nhật thông tin lương | Khi tới tháng áp dụng | Ô "Lương đóng BH" ở thông tin lương đổi sang mức mới, nếu đang ghi mức cũ | `sync_due()` |
| Ghi chú trên bảng lương | Các kỳ trước tháng áp dụng và kỳ đầu tiên theo mức mới | Dòng lương của người đó: kỳ này đóng theo mức nào, mức mới hiệu lực từ ngày nào | `ins_level_note()` |
| Mức đóng gửi phần mềm kế toán | Cùng danh sách nhân sự gốc | Thử việc, ngày bắt đầu đóng, mức đã duyệt, mức cũ, tháng áp dụng, không đóng | `export()` |
| Thống kê người tham gia BHXH | Khi mở dashboard | Lấy từ phần mềm kế toán theo công ty người xem được phép | `insurance.report()` |
| Lịch sử | Mỗi lần sửa thang lương, bảng vị trí, khai mức | Ai sửa, lúc nào, mức trước và sau | `log()` · `hr_request_events` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Thang lương đóng BHXH dùng chung cho mọi công ty trong Group; chỉ Chủ tịch được sửa.
- **R2** Trong một chức danh, bậc sau luôn cao hơn bậc trước.
- **R3** Mức đóng không được thấp hơn 3.700.000 đồng.
- **R4** Mức đóng khác mức của bậc hoặc vị trí đã chọn, ngoài bậc, hoặc không theo thang lương đều phải ghi lý do.
- **R5** Không đóng bảo hiểm phải ghi lý do.
- **R6** Ngày bắt đầu đóng bảo hiểm không được trước ngày làm chính thức.
- **R7** Chưa khai ngày bắt đầu đóng thì đóng từ tháng hết thử việc nếu tháng đó còn từ 14 ngày làm việc (thứ Hai đến thứ Bảy) trở lên, ngược lại đóng từ tháng sau.
- **R8** Đổi mức đóng đã được duyệt phải qua Giám đốc khối (hoặc Chủ tịch) duyệt.
- **R9** Người được đổi mức không được tự duyệt cho mình.
- **R10** Mỗi người chỉ có một đề nghị đổi mức đóng đang chờ duyệt.
- **R11** Mức mới chỉ áp dụng từ tháng đã khai; các tháng trước vẫn tính theo mức cũ.
- **R12** Thông tin lương và bảng lương phải ghi đúng mức đã duyệt theo từng tháng; bảng lương lệch thì không gửi được (xem BANGLUONG).
- **R13** Sửa thang lương không tự đổi mức đóng của người đã được duyệt; muốn đổi thì khai đổi mức cho từng người.
- **R14** Quản trị hệ thống không xem số liệu lương, bảo hiểm.
- **R15** Mọi lần sửa thang lương, bảng vị trí và khai mức đóng đều được ghi vào lịch sử.

**Edge case**

*Khi khai mức đóng*

- **E1** Nhân viên mới đã đóng bảo hiểm ở công ty cũ → HCNS chọn chức danh, để trống bậc, nhập mức kế thừa và ghi lý do (R4).
- **E2** Chọn chức danh mà không chọn bậc và không nhập mức → phần mềm chặn, nhắc chọn bậc hoặc nhập mức kế thừa.
- **E3** Chọn vị trí thuộc bảng của công ty khác → phần mềm chặn.
- **E4** Nhân viên được giao nhiều công ty → vị trí phải thuộc công ty ký hợp đồng lao động. ⚠ Hiện khi sửa hồ sơ, phần mềm đối chiếu vị trí với công ty có số thứ tự nhỏ nhất mà người đó được giao, không phải công ty trả lương.
- **E5** Bỏ một vị trí khỏi bảng của công ty → vị trí ngừng dùng, không chọn mới được; người đã gán vẫn giữ mức đóng đã duyệt.

*Khi đổi mức*

- **E6** Khai tháng áp dụng lùi quá 1 tháng → phần mềm chặn vì bảng lương các tháng trước đã chốt (R11).
- **E7** Người này đang có đề nghị đổi mức chờ duyệt → phần mềm chặn, chờ duyệt xong hoặc người khai rút lại (R10).
- **E8** Giám đốc khối của công ty chính là người được đổi mức → đề nghị chuyển sang Chủ tịch duyệt (R9).
- **E9** Tới tháng áp dụng mà HCNS đã sửa ô "Lương đóng BH" ở thông tin lương thành số khác mức cũ → phần mềm không ghi đè, bảng lương sẽ báo lệch để HCNS sửa (R12).

*Khi tính lương*

- **E10** Có hợp đồng lao động nhưng ngày bắt đầu đóng bảo hiểm sau tháng lương → chưa đóng tháng này; bảng lương cảnh báo vì hợp đồng từ đủ 1 tháng thuộc diện bắt buộc.
- **E11** Nghỉ không lương hoặc hưởng BHXH từ 14 ngày trong tháng → tháng đó không đóng; bảng lương nhắc báo giảm với cơ quan BHXH.
- **E12** Bắt đầu đóng bảo hiểm ngay tháng lương → bảng lương nhắc HCNS báo tăng lao động với cơ quan BHXH. Đổi mức từ tháng lương → bảng lương ghi rõ mức cũ, mức mới.
- **E13** Phần mềm kế toán chưa kết nối → dashboard báo chưa có số liệu bảo hiểm; việc khai và duyệt mức đóng vẫn làm bình thường.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Nhân viên HCNS | Khai và đổi mức đóng cho người thuộc công ty mình được giao (chờ duyệt); xem thang lương và bảng mức đóng theo vị trí | `hr` |
| Trưởng phòng HCNS | Khai, sửa, bỏ vị trí trong bảng mức đóng của mọi công ty; duyệt ở bước Trưởng phòng HCNS; khai đổi mức (chuyển thẳng bước Giám đốc khối) | `hr_head` |
| Giám đốc khối | Duyệt hoặc từ chối đổi mức đóng của người thuộc công ty mình; xem thang lương và bảng vị trí của công ty mình | `director` |
| KTTH | Xem thang lương và bảng vị trí của công ty mình; duyệt mức đóng của nhân viên mới ở bước KTTH (xem HOSONS) | `chief_accountant` |
| Chủ tịch | Sửa thang lương; khai bảng vị trí của mọi công ty; khai hoặc đổi mức đóng, có hiệu lực ngay; duyệt thay ở mọi bước | `chairman` |
| Quản trị hệ thống | Không xem | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| BHXH | Bảo hiểm xã hội | – |
| Thang lương đóng BHXH | Bảng mức lương đóng bảo hiểm theo chức danh và bậc, dùng chung toàn Group | `ins_scale` |
| Bảng mức đóng theo vị trí | Bảng mức đóng riêng của từng công ty theo vị trí công việc, có trước thang lương | `ins_levels` |
| Mức đóng đã duyệt | Mức lương đóng bảo hiểm ghi trong hồ sơ nhân sự sau khi duyệt xong | `ins_salary` |
| Tháng áp dụng | Tháng bắt đầu tính bảo hiểm theo mức mới | `ins_eff_from` |
| Ngoài bậc | Mức đóng không trùng bậc nào của thang lương, ví dụ kế thừa mức ở công ty cũ | `scale_step` trống |
| Ngày làm chính thức | Ngày sau ngày hết thử việc; không thử việc thì là ngày vào làm | `official_start()` |
| HCNS | Hành chính nhân sự | `hr` · `hr_head` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Hồ sơ nhân sự | Nơi HCNS khai mức đóng khi khai nhân viên mới hoặc sửa hồ sơ; mức đóng của nhân viên mới đi chung tuyến duyệt nhân viên mới |
| Bảng lương | Tính bảo hiểm theo mức đã duyệt đúng từng tháng; chặn gửi khi lệch mức đã duyệt; ghi chú kỳ đổi mức |
| Phần mềm kế toán | Nhận mức đóng đã duyệt cùng danh sách nhân sự gốc; cung cấp số liệu người tham gia BHXH cho dashboard |
| Dashboard Hành chính nhân sự | Hiện người tham gia bảo hiểm, người lệch khai báo đã duyệt, người có hợp đồng lao động nhưng chưa đóng |
