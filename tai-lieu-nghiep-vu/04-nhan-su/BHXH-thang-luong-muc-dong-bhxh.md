# Thang lương & mức đóng BHXH `BHXH`

> **Căn cứ:** Quy định Chủ tịch ngày 17/11, 27/11 và 01/12/2026 (thang lương đóng BHXH ban hành 01/12/2026); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/inslevel.py`, `hrreq.py`, `insurance.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Chủ tịch ban hành thang lương đóng BHXH dùng chung toàn Group, gồm 9 chức danh, mỗi chức danh 15 bậc. Khi khai nhân viên, HCNS chọn chức danh và bậc để phần mềm lấy mức lương đóng bảo hiểm; mức khác thang (ví dụ kế thừa mức đã đóng ở công ty cũ) hoặc không đóng bảo hiểm thì phải ghi lý do. Đổi mức đóng của người đã có mức được duyệt (tăng hằng năm, đổi bậc…) phải qua Trưởng phòng HCNS và Giám đốc khối duyệt, có tháng bắt đầu áp dụng. Mức đã duyệt là căn cứ duy nhất để bảng lương tính bảo hiểm.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Chủ tịch ban hành thang lương"] --> B["HCNS khai hoặc đổi mức đóng cho nhân viên"]
    B --> C{"Duyệt theo tuyến"}
    C -- "Từ chối" --> B
    C -- "Duyệt" --> D
    subgraph BL["Bảng lương"]
        D["HCNS lập bảng lương theo mức đã duyệt"]
    end
    D --> E(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Mức đóng của nhân viên mới (Nhân viên HCNS hoặc Trưởng phòng HCNS khai) | Theo tuyến khai nhân viên mới (xem HOSONS) | `hrh → ktth → dir` |
| Mức đóng lần đầu của người đã có hồ sơ, Nhân viên HCNS khai | Trưởng phòng HCNS | `hrh` |
| Đổi mức đóng đã được duyệt, Nhân viên HCNS khai | Trưởng phòng HCNS → Giám đốc khối | `hrh → dir` |
| Đổi mức đóng đã được duyệt, Trưởng phòng HCNS khai | Giám đốc khối | `dir` |
| Mọi khai báo mức đóng do Chủ tịch khai | Không cần duyệt; có hiệu lực ngay | – |
| Thang lương, bảng mức đóng theo vị trí (Chủ tịch, Trưởng phòng HCNS) | Không cần duyệt | – |

## 2. Sơ đồ trạng thái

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

**Ghi chú**

- Sơ đồ là vòng đời của một đề nghị đổi mức đóng bảo hiểm.
- Ở mọi bước đang chờ: người duyệt từ chối được (phải ghi lý do), người khai rút lại được.
- Chủ tịch duyệt thay được ở mọi bước khi mở chi tiết.
- Đề nghị bị từ chối hoặc đã rút lại không mở lại được.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ Trưởng phòng HCNS | Nhân viên HCNS đã khai, chờ Trưởng phòng HCNS duyệt | `pending` · `step=hrh` | `run()` (khai) |
| Chờ Giám đốc khối | Chờ Giám đốc khối của công ty duyệt | `pending` · `step=dir` | `run()` (Trưởng phòng HCNS khai) · `approve` |
| Chờ Chủ tịch | Công ty chưa có Giám đốc khối, chờ Chủ tịch duyệt | `pending` · `step=chair` | `approve` |
| Đã duyệt | Mức mới đã ghi vào hồ sơ, kèm tháng áp dụng | `approved` | `approve` (bước cuối) |
| Bị từ chối | Người duyệt từ chối; mức cũ giữ nguyên | `rejected` | `reject` |
| Đã rút lại | Người khai rút lại trước khi được duyệt | `cancelled` | `cancel` |

## 3. Input & Output

**Input** – thông tin nhập vào thang lương và bảng mức đóng theo vị trí:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Mức đóng của một bậc trong thang lương | Có | Chỉ Chủ tịch sửa; tối thiểu 3.700.000 đồng (lương tối thiểu vùng IV từ 01/01/2026); cao hơn bậc liền dưới và thấp hơn bậc liền trên của cùng chức danh | `ins_scale.amount` |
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

**Quy tắc**

- **R1** Thang lương đóng BHXH dùng chung cho mọi công ty trong Group:
  - Bảng mức đóng theo vị trí là bảng riêng của từng công ty theo vị trí công việc, có từ trước thang lương.
  - Sửa thang lương không tự đổi mức đóng của người đã được duyệt; muốn đổi thì khai đổi mức cho từng người.
- **R2** Chưa khai ngày bắt đầu đóng thì đóng từ tháng hết thử việc nếu tháng đó còn từ 14 ngày làm việc (thứ Hai đến thứ Bảy) trở lên; ngược lại đóng từ tháng sau.
- **R3** Tuyến duyệt theo Các trường hợp, với các điều chỉnh:
  - Người được đổi mức không tự duyệt cho mình. Giám đốc khối chính là người được đổi mức, hoặc công ty chưa có Giám đốc khối → Chủ tịch duyệt bước cuối.
  - Chưa có Trưởng phòng HCNS thì bỏ bước đó. Cả tuyến không có ai thì khai báo có hiệu lực ngay.
  - Chỉ chọn lại chức danh, bậc mà mức đóng không đổi thì không tính là đổi mức.
- **R4** Mỗi người chỉ có một đề nghị đổi mức đóng đang chờ duyệt. Đang có thì khai mới bị chặn, chờ duyệt xong hoặc người khai rút lại.
- **R5** Mức mới chỉ áp dụng từ tháng đã khai; các tháng trước vẫn tính theo mức cũ. Không lùi quá 1 tháng vì bảng lương các tháng trước đã chốt.
- **R6** Thông tin lương và bảng lương phải ghi đúng mức đã duyệt theo từng tháng; bảng lương lệch thì không gửi được (xem BANGLUONG).

**Edge case**

*Khi khai mức đóng*

- **E1** Nhân viên được giao nhiều công ty → vị trí phải thuộc công ty ký hợp đồng lao động. ⚠ Hiện khi sửa hồ sơ, phần mềm đối chiếu với công ty có số thứ tự nhỏ nhất mà người đó được giao, không phải công ty trả lương.
- **E2** Bỏ một vị trí khỏi bảng của công ty → vị trí ngừng dùng, không chọn mới được; người đã gán vẫn giữ mức đóng đã duyệt.

*Khi đổi mức*

- **E3** Tới tháng áp dụng mà HCNS đã sửa ô "Lương đóng BH" ở thông tin lương thành số khác mức cũ → phần mềm không ghi đè; bảng lương báo lệch để HCNS sửa (R6).

*Khi tính lương*

- **E4** Có hợp đồng lao động nhưng ngày bắt đầu đóng bảo hiểm sau tháng lương → chưa đóng tháng này; bảng lương cảnh báo vì hợp đồng từ đủ 1 tháng thuộc diện bắt buộc.
- **E5** Nghỉ không lương hoặc hưởng BHXH từ 14 ngày trong tháng → tháng đó không đóng; bảng lương nhắc báo giảm với cơ quan BHXH.
- **E6** Bắt đầu đóng bảo hiểm ngay tháng lương → bảng lương nhắc HCNS báo tăng lao động với cơ quan BHXH.
- **E7** Đổi mức từ tháng lương → bảng lương ghi rõ mức cũ, mức mới.
- **E8** Phần mềm kế toán chưa kết nối → dashboard báo chưa có số liệu bảo hiểm; việc khai và duyệt mức đóng vẫn làm bình thường.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Nhân viên HCNS | Khai và đổi mức đóng cho người thuộc công ty mình được giao (chờ duyệt); xem thang lương và bảng mức đóng theo vị trí | `hr` |
| Trưởng phòng HCNS | Khai, sửa, bỏ vị trí trong bảng mức đóng của mọi công ty; duyệt ở bước Trưởng phòng HCNS; khai đổi mức (chuyển thẳng bước Giám đốc khối) | `hr_head` |
| Giám đốc khối | Duyệt hoặc từ chối đổi mức đóng của người thuộc công ty mình; xem thang lương và bảng vị trí của công ty mình | `director` |
| KTTH | Xem thang lương và bảng vị trí của công ty mình; duyệt mức đóng của nhân viên mới ở bước KTTH (xem HOSONS) | `chief_accountant` |
| Chủ tịch | Sửa thang lương; khai bảng vị trí của mọi công ty; khai hoặc đổi mức đóng, có hiệu lực ngay; duyệt thay ở mọi bước | `chairman` |
| Quản trị hệ thống | Không xem | `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| ├ Phòng ban & cấp trên | Sửa thang lương, khai bảng mức đóng theo vị trí; khai, đổi mức đóng khi thêm nhân viên, sửa hồ sơ |
| └ Bàn làm việc HCNS › tab Bảo hiểm xã hội | Xem người tham gia bảo hiểm, người lệch mức đã duyệt |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Ban hành, sửa thang lương | Chủ tịch | – | test.chutich |
| Người khai mức đóng | Nhân viên HCNS | Được giao công ty của nhân viên (VHS) | test.hcns |
| Duyệt bước Trưởng phòng HCNS; khai bảng vị trí | Trưởng phòng HCNS | Phụ trách mọi công ty | test.truonghcns |
| Duyệt bước Giám đốc khối (đổi mức đã duyệt) | Giám đốc khối | Được giao công ty của nhân viên; không phải chính người được đổi mức | test.giamdoc |
| Duyệt bước KTTH (mức đóng của nhân viên mới) | KTTH | Được giao công ty của nhân viên mới | test.ktth |
| Người được đổi mức | Nhân viên | Đã có mức đóng được duyệt | test.nhanvien |

**Kịch bản thử nhanh:**

1. Chuẩn bị: đăng nhập test.hcns → Nhân sự › Phòng ban & cấp trên → sửa hồ sơ test.nhanvien, chọn chức danh và bậc theo thang lương → test.truonghcns duyệt ở Đề nghị › Việc chờ tôi duyệt. Kết quả: test.nhanvien có mức đóng đã duyệt (mức lần đầu chỉ qua Trưởng phòng HCNS).
2. Đăng nhập test.hcns → sửa hồ sơ test.nhanvien, đổi sang bậc cao hơn, chọn tháng áp dụng → khai báo chờ Trưởng phòng HCNS.
3. Đăng nhập test.truonghcns → Việc chờ tôi duyệt → Duyệt → khai báo chuyển sang chờ Giám đốc khối.
4. Đăng nhập test.giamdoc → Việc chờ tôi duyệt → Duyệt. Kết quả: hồ sơ test.nhanvien ghi mức mới từ tháng áp dụng; tab Bảo hiểm xã hội hiện mức mới.
5. Thử từ chối: lặp bước 2, test.giamdoc từ chối có ghi lý do → mức đóng giữ nguyên mức cũ.
