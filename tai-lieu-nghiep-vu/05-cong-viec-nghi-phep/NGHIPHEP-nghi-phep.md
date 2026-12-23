# Nghỉ phép `NGHIPHEP`

> **Căn cứ:** Quy định Chủ tịch ngày 19/11/2026, 20/12/2026 và 21/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần nghỉ phép), `app/services/hrmaster.py` (quỹ phép năm) · **Cập nhật:** 22/12/2026

**Mô tả:** Nhân viên gửi đơn nghỉ (phép năm, nghỉ bù, nghỉ không lương, nghỉ chế độ) hoặc đơn đi muộn / về sớm trên phần mềm. Trưởng bộ phận duyệt đơn; đợt nghỉ trên 2 ngày thì trưởng bộ phận xác nhận rồi Giám đốc duyệt. Phần mềm tự tính quỹ phép năm của từng người, tự chuyển phần nghỉ vượt quỹ phép thành nghỉ không lương, và cung cấp số ngày nghỉ đã duyệt cho bảng lương, bảng chấm công.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên lập đơn nghỉ, gửi"] --> B{"Trưởng bộ phận"}
    B -- "Đợt nghỉ đến 2 ngày: Duyệt" --> F
    B -- "Đợt nghỉ trên 2 ngày: Xác nhận" --> C{"Giám đốc"}
    C -- "Duyệt" --> F
    B -- "Từ chối" --> X(["Bị từ chối"])
    C -- "Từ chối" --> X
    subgraph BL["Bảng lương"]
        F["HCNS lấy ngày nghỉ vào bảng chấm công"]
    end
    F --> E(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Đợt nghỉ đến 2 ngày, hoặc đơn đi muộn / về sớm | Trưởng bộ phận | `head` |
| Đợt nghỉ trên 2 ngày | Trưởng bộ phận xác nhận → Giám đốc duyệt | `head → dir` |
| Người chưa được khai báo cấp trên | Chủ tịch duyệt | `approvers()` |
| Chủ tịch nghỉ | Không cần duyệt; gửi là duyệt xong | – |

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ trưởng bộ phận" as p1
    state "Chờ Giám đốc" as p2
    state "Đã duyệt" as ok
    state "Từ chối" as no
    state "Đã hủy" as x
    [*] --> p1: Gửi đơn
    [*] --> ok: Xin nghỉ phép hộ / không cần duyệt
    p1 --> ok: Duyệt
    p1 --> p2: Xác nhận (nghỉ trên 2 ngày)
    p2 --> ok: Duyệt
    p1 --> no: Từ chối
    p2 --> no: Từ chối
    p1 --> x: Người nghỉ hủy
    p2 --> x: Người nghỉ hủy
    ok --> x: Hủy
```

**Ghi chú**

- Không có Nháp: gửi là vào Chờ trưởng bộ phận, hoặc Đã duyệt nếu không cần duyệt.
- Trưởng bộ phận xin nghỉ phép hộ đơn trên 2 ngày → vào thẳng Chờ Giám đốc.
- Chờ trưởng bộ phận và Chờ Giám đốc cùng là trạng thái Chờ duyệt, khác bước.
- Đã duyệt vẫn hủy được (R10). Từ chối, Đã hủy không mở lại được.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ trưởng bộ phận | Đơn đang chờ trưởng bộ phận duyệt hoặc xác nhận | `pending` | `create_leave` |
| Chờ Giám đốc | Trưởng bộ phận đã xác nhận đợt nghỉ trên 2 ngày, đang chờ Giám đốc duyệt | `pending` + `stage = dir` | `approve` (nút Xác nhận) · `create_leave` (trưởng bộ phận xin nghỉ phép hộ đơn dài) |
| Đã duyệt | Đơn có hiệu lực; được tính vào quỹ phép và bảng chấm công | `approved` | `approve` · `create_leave` (không cần duyệt hoặc cấp trên xin nghỉ phép hộ) |
| Từ chối | Người duyệt không đồng ý, có ghi lý do | `rejected` | `reject` |
| Đã hủy | Người nghỉ hoặc người có quyền đã hủy đơn | `cancelled` | `cancel` |

## 3. Input & Output

**Input** – thông tin nhập vào đơn nghỉ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Người nghỉ | Có | Mặc định là người lập. Chọn người khác khi xin nghỉ phép hộ (R5) | `user_id` |
| Loại nghỉ | Có | Một trong năm loại ở bảng Theo loại | `kind` |
| Từ ngày | Có | Không được là ngày đã qua nếu tự gửi (R4) | `from_date` |
| Đến ngày | Không | Bỏ trống là nghỉ một ngày; không được trước Từ ngày | `to_date` |
| Buổi | Không | Cả ngày, Buổi sáng hoặc Buổi chiều. Nghỉ nửa ngày chỉ áp dụng cho đơn một ngày | `half` |
| Từ giờ – Đến giờ | Với loại Đi muộn / Về sớm | Dạng giờ:phút, giờ kết thúc sau giờ bắt đầu | `from_time` · `to_time` |
| Lý do | Có | Tối đa 1.000 ký tự | `reason` |
| Số ngày | – | Phần mềm tự đếm số ngày làm việc trong khoảng đã chọn, bỏ các thứ nghỉ hằng tuần (mặc định Thứ Bảy, Chủ nhật); nửa ngày tính 0,5 | `days` |

**Theo loại** – điểm khác nhau giữa các loại nghỉ:

| | Nghỉ phép năm | Nghỉ bù | Nghỉ không lương | Nghỉ chế độ | Đi muộn / Về sớm |
|---|---|---|---|---|---|
| Mã loại | `annual` | `comp` | `unpaid` | `policy` | `late` |
| Trừ vào quỹ phép năm | Có | Không | Không | Không | Không |
| Kiểm tra khi gửi | Đối chiếu quỹ phép còn được dùng; phần thiếu chuyển thành nghỉ không lương (R8) | – | – | – | Chỉ một ngày, phải có giờ từ – đến |
| Xin nghỉ phép hộ cho ngày đã qua | Không | Không | Được | Được (ốm đau, thai sản… có giấy tờ) | Không |
| Tính vào đợt nghỉ trên 2 ngày | Có | Có | Có | Có | Không |
| Báo cho người cần biết khi duyệt | Có | Có | Có | Có | Không |
| Ký hiệu trên bảng chấm công | NP (nửa ngày 1/2P) | NB (nửa ngày 1/2P) | KL (nửa ngày 1/2K) | CĐ | Chỉ đếm số lần |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Đơn nghỉ | Khi gửi. Đơn phép năm vượt quỹ được tách thành hai đơn: phép năm và nghỉ không lương | Danh sách đơn của người nghỉ; mục Chờ tôi duyệt của người duyệt; mỗi lần xem hiện tối đa 1.000 đơn | `work_leaves` · `split_annual()` |
| Thông báo chờ duyệt | Khi gửi đơn và khi trưởng bộ phận xác nhận đơn đợt dài | Trưởng bộ phận, hoặc Giám đốc ở bước hai | `_notify()` |
| Thông báo kết quả | Khi duyệt, từ chối, trưởng bộ phận xác nhận, hoặc người khác hủy đơn | Người nghỉ; trưởng bộ phận đã xác nhận cũng được báo khi Giám đốc từ chối | `_notify()` |
| Thông báo cho người cần biết | Khi đơn nghỉ được duyệt (trừ đi muộn / về sớm) | Giám đốc duyệt đơn của người đó, Trưởng phòng HCNS phụ trách, Chủ tịch, cấp trên trực tiếp | `leave_fyi()` |
| Thông báo hủy đơn đã duyệt | Khi người nghỉ tự hủy đơn đã duyệt | Cấp trên trực tiếp (hoặc Chủ tịch) | `_notify()` |
| Quỹ phép năm | Mỗi khi xem | Ô quỹ phép của nhân viên; bảng Quỹ phép cho HCNS và cấp trên | `balance()` · `quota_report()` |
| Ngày nghỉ theo tháng | Khi bảng lương yêu cầu | Từng ngày nghỉ đã duyệt theo loại, để điền bảng chấm công ở Bảng lương (TIMORI ONE) và Lương (TIMORI ONE · Kế toán) | `leaves_export()` |
| Đề nghị của tôi đang ở đâu | Mỗi khi xem | Người nghỉ thấy đơn đang chờ ai | `mytrack._leaves()` |
| Số đơn chờ duyệt | Mỗi khi xem, bản tin nhắc việc hằng ngày | Việc chờ tôi duyệt và bản tin của từng người duyệt | – |
| Số liệu đánh giá | Khi đánh giá hiệu quả | Thời gian xử lý đơn của người duyệt, số lần đi muộn / về sớm, cho Hiệu quả nhân sự và Hiệu suất | – |
| Lịch sử | Mỗi thao tác | Ai làm, lúc nào, ghi chú | `log()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Người nghỉ không tự duyệt, tự xác nhận hay tự từ chối đơn của mình.
- **R2** Người duyệt:
  - Trưởng bộ phận là cấp trên trực tiếp (TOCHUC-R2). Không có cấp trên → Chủ tịch duyệt.
  - Giám đốc ở bước hai là Giám đốc của người nghỉ (TOCHUC-R6).
  - Trưởng bộ phận đồng thời là Giám đốc của bước hai thì duyệt một lần là xong.
- **R3** Đợt nghỉ trên 2 ngày phải qua trưởng bộ phận xác nhận và Giám đốc duyệt. Đợt nghỉ gồm đơn đang gửi và các đơn chờ duyệt, đã duyệt nằm liền trước, liền sau (chỉ cách nhau ngày nghỉ hằng tuần). Tách thành nhiều đơn ngắn vẫn phải qua Giám đốc. ⚠ Hiện đơn trước, nếu còn đang chờ, vẫn chỉ cần trưởng bộ phận duyệt.
- **R4** Đơn phải gửi trước hoặc đúng ngày nghỉ. Tự gửi cho ngày đã qua thì bị chặn; nghỉ chế độ thì báo HCNS xin nghỉ phép hộ.
- **R5** Xin nghỉ phép hộ: lập đơn đứng tên nhân viên khi nhân viên không có tài khoản hoặc báo nghỉ bằng lời.
  - Cấp trên trực tiếp, Chủ tịch xin hộ thì coi như đã qua bước của mình: đơn ngắn duyệt ngay; đơn trên 2 ngày do trưởng bộ phận xin hộ chuyển thẳng tới Giám đốc.
  - HCNS xin hộ thì đơn đi đủ tuyến như nhân viên tự gửi.
- **R6** Một người không có hai đơn chờ duyệt hoặc đã duyệt trùng ngày, trừ một đơn buổi sáng và một đơn buổi chiều. ⚠ Hiện hai đơn trùng gửi cùng lúc (nhân viên tự gửi và HCNS xin hộ) có thể cùng được lưu.
- **R7** Phép năm tính theo năm dương lịch: mỗi tháng làm chính thức được 1 ngày, tối đa 12 ngày; hết năm số còn lại bị bỏ.
  - Ngày làm chính thức là ngày sau khi hết thử việc; không thử việc thì là ngày vào làm.
  - Người làm trước khi dùng phần mềm: HCNS khai số phép còn tại ngày chốt, có hiệu lực trong năm đó.
  - HCNS chưa khai ngày vào làm, ngày hết thử việc → vẫn ghi phép năm, phần mềm nhắc HCNS bổ sung.
- **R8** Phép còn dùng được = phép đã có − đã nghỉ − đang chờ duyệt. Phần vượt thành nghỉ không lương và báo cho người gửi:
  - Còn 2,5 ngày xin 4 ngày → 2 ngày phép năm, 2 ngày không lương; nửa ngày lẻ không dùng.
  - Còn dưới nửa ngày mà xin nửa ngày, hoặc còn dưới 1 ngày mà xin nhiều ngày → cả đơn không lương.
  - Đang thử việc → cả đơn không lương, báo ngày bắt đầu làm chính thức.
- **R9** Từ chối đơn, hoặc hủy đơn đã duyệt của người khác, phải ghi lý do.
- **R10** Người nghỉ hủy được đơn đang chờ, hoặc đơn đã duyệt chưa tới ngày nghỉ. Đã tới ngày nghỉ thì chỉ cấp trên trực tiếp, Chủ tịch hoặc HCNS hủy thay.
- **R11** Bảng chấm công: HCNS bấm lấy ngày nghỉ ở bảng lương, phần mềm tự điền ký hiệu.
  - Chỉ đơn đã duyệt được điền.
  - Đơn còn chờ duyệt → để chờ, báo HCNS.
  - Nghỉ không có đơn, hoặc đơn bị từ chối mà vẫn nghỉ → nghỉ không lương, nhãn "Nghỉ không được đồng ý".

**Edge case**

- **E1** Khoảng nghỉ chỉ toàn ngày nghỉ hằng tuần → bị chặn. ⚠ Hiện đơn nửa ngày vào Thứ Bảy, Chủ nhật vẫn được nhận, tính 0,5 ngày.
- **E2** Đơn trùng ngày lễ, Tết → ngày lễ không trừ vào số ngày nghỉ. ⚠ Hiện ngày lễ vẫn bị tính.
- **E3** Đơn kéo qua năm mới (30/12 đến 02/01) → mỗi ngày trừ vào phép của năm chứa ngày đó. ⚠ Hiện cả đơn tính vào năm của ngày bắt đầu.
- **E4** Xin nghỉ bù → cần đối chiếu số ngày được nghỉ bù. ⚠ Hiện chưa theo dõi quỹ nghỉ bù.
- **E5** Người nghỉ đã nghỉ việc hoặc bị khóa tài khoản → đơn không còn hiện ở mục chờ duyệt, không ai thao tác được.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người nghỉ | Gửi đơn của mình; xem đơn và quỹ phép của mình; hủy đơn theo R10 | `user_id` |
| Trưởng bộ phận (cấp trên trực tiếp) | Duyệt hoặc xác nhận, từ chối đơn đang chờ mình; xin nghỉ phép hộ cho người thuộc quyền (được tính là đã duyệt bước của mình); hủy đơn đã duyệt; xem đơn và quỹ phép của người thuộc quyền | `manager_of()` |
| Giám đốc | Duyệt hoặc từ chối đơn đợt dài ở bước Giám đốc; xem đơn và quỹ phép của nhân viên các công ty mình phụ trách | `director` |
| Chủ tịch | Duyệt, từ chối mọi đơn ở mọi bước; xin nghỉ phép hộ cho bất kỳ ai; hủy đơn đã duyệt; xem tất cả; khai số phép còn | `chairman` |
| Hành chính nhân sự | Xin nghỉ phép hộ cho người các công ty mình phụ trách (đơn vẫn đi đủ tuyến duyệt); hủy đơn đã duyệt; xem đơn và bảng quỹ phép trong phạm vi phụ trách; khai số phép còn (nhân viên HCNS khai thì chờ Trưởng phòng HCNS duyệt) | `hr` · `hr_head` |
| Quản trị hệ thống | Không dùng chức năng này | `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| ├ Nghỉ phép › tab Đơn của tôi | Xin nghỉ, xin nghỉ phép hộ, xem, hủy |
| ├ Nghỉ phép › tab Chờ tôi duyệt | Duyệt, xác nhận, từ chối |
| ├ Nghỉ phép › tab Đơn của nhân viên | Xem, hủy |
| └ Nghỉ phép › tab Thống kê phép năm (người thường thấy "Phép năm của tôi") | Xem quỹ phép, khai số phép còn |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người nghỉ | Bất kỳ vai trò nào trừ Quản trị hệ thống | Có cấp trên trực tiếp; đã có ngày vào làm và hết thử việc để có phép năm | test.nhanvien |
| Trưởng bộ phận | Bất kỳ vai trò nào | Là cấp trên trực tiếp của người nghỉ | test.truongbp |
| Giám đốc (bước hai, đợt nghỉ trên 2 ngày) | Giám đốc khối (màn hình phân quyền ghi "Giám đốc nhóm") | Được giao công ty của người nghỉ (VHS) | test.giamdoc |
| Chủ tịch | Chủ tịch | Duyệt đơn của Giám đốc, của người chưa khai cấp trên; xin nghỉ phép hộ cho bất kỳ ai | test.chutich |
| HCNS xin nghỉ phép hộ, hủy đơn, khai số phép còn | Nhân viên HCNS | Phụ trách công ty của người nghỉ | test.hcns |
| Trưởng phòng HCNS | Trưởng phòng HCNS | Duyệt số phép còn do HCNS khai; nhận thông báo khi đơn được duyệt | test.truonghcns |
| Người đang thử việc (R8) | Bất kỳ | Ngày hết thử việc sau hôm nay | test.thuviec (vào làm 15/12/2026, hết thử việc 15/02/2027) |
| Người chưa khai cấp trên (R2) | Bất kỳ | Không có cấp trên, phòng ban không có trưởng phòng | test.khongcaptren (không thuộc phòng ban nào, không khai cấp trên) |

**Kịch bản thử nhanh:**

1. Đăng nhập test.nhanvien → Công việc & Nghỉ phép › Nghỉ phép → Xin nghỉ: Nghỉ phép năm 1 ngày, chọn một ngày làm việc sắp tới → Gửi. Mong đợi: đơn Chờ duyệt, ô "Người duyệt đơn của tôi" là test.truongbp.
2. Đăng nhập test.truongbp → Nghỉ phép › tab Chờ tôi duyệt (hoặc Đề nghị › Việc chờ tôi duyệt) → Duyệt. Mong đợi: đơn Đã duyệt, phép năm còn lại của test.nhanvien giảm 1 ngày.
3. test.nhanvien xin Nghỉ phép năm 3 ngày làm việc liền nhau → test.truongbp bấm Xác nhận → test.giamdoc duyệt ở Nghỉ phép › Chờ tôi duyệt. Mong đợi: đơn qua hai bước rồi Đã duyệt; test.truonghcns và test.chutich nhận thông báo.
4. test.nhanvien thử xin nghỉ cho ngày hôm qua. Mong đợi: bị chặn (R4).
5. Đăng nhập test.hcns → Nghỉ phép → Xin nghỉ, chọn người nghỉ test.nhanvien2, loại Nghỉ không lương, ngày hôm qua → Gửi. Mong đợi: đơn vẫn chờ test.truongbp duyệt (đơn HCNS xin hộ đi đủ tuyến).
