# Tạm ngừng kinh doanh `TAMNGUNG`

> **Căn cứ:** Quy định Chủ tịch ngày 30/11/2026; NĐ 252/2026/NĐ-CP; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/suspension.py`; `Timori-ke-toan-app/suspend.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** CFO, Kế toán trưởng nhóm hoặc KTTH đề nghị cho một công ty tạm ngừng kinh doanh trong một khoảng thời gian (mỗi lần tối đa 12 tháng), kèm số thông báo gửi cơ quan đăng ký kinh doanh, cơ quan thuế và lý do. Trước khi gửi, phần mềm liệt kê các việc còn tồn cần xử lý. Chủ tịch duyệt thì lần tạm ngừng có hiệu lực. Trong thời gian ngừng, cả hai phần mềm chỉ cho lập các khoản bắt buộc và Chủ tịch duyệt từng khoản; phần mềm kế toán tự khóa sổ đến ngày trước ngày ngừng. Công ty hoạt động trở lại khi Chủ tịch bấm, hoặc tự động khi qua "đến ngày".

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["CFO, Kế toán trưởng nhóm, KTTH xem việc tồn, lập đề nghị"] --> B{"Chủ tịch duyệt"}
    A -. "Rút" .-> R(["Đã rút"])
    B -- "Từ chối" --> X(["Bị từ chối"])
    B -- "Đồng ý" --> C["Kế toán ghi sổ hoặc hủy chứng từ nháp trước ngày ngừng"]
    subgraph KT["Trong thời gian ngừng, ở cả hai phần mềm"]
        D["Kế toán lập khoản bắt buộc"] --> E{"Chủ tịch duyệt từng khoản"}
    end
    C --> D
    E -- "Duyệt" --> F["Chủ tịch cho hoạt động trở lại, hoặc hết thời hạn"]
    F --> G(["Kết thúc"])
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ Chủ tịch duyệt" as pending
    state "Đã duyệt" as approved
    state "Từ chối" as rejected
    state "Đã rút" as cancelled
    [*] --> pending: Đề nghị
    [*] --> approved: Chủ tịch tự lập
    pending --> approved: Chủ tịch duyệt
    pending --> rejected: Chủ tịch từ chối
    pending --> cancelled: Người đề nghị hoặc Chủ tịch rút
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

**Ghi chú**

- Lần đã duyệt hiện theo ngày hôm nay: Sắp tới (chưa đến "từ ngày"), Đang ngừng, Đã kết thúc (qua "đến ngày" hoặc Chủ tịch đã cho hoạt động trở lại).
- Cho hoạt động trở lại đúng vào "từ ngày" thì coi như không tạm ngừng.
- Công ty đang ngừng được đánh dấu tạm ngừng trong danh mục công ty, tự hết khi lần ngừng kết thúc. Dấu này được cập nhật 5 phút một lần và mỗi khi mở trang.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ Chủ tịch duyệt | Đã gửi, chưa có hiệu lực | `pending` | `request` |
| Đã duyệt | Có hiệu lực theo khoảng thời gian đã duyệt | `approved` | `approve` · `request` do Chủ tịch lập |
| Từ chối | Chủ tịch không đồng ý | `rejected` | `reject` |
| Đã rút | Người đề nghị hoặc Chủ tịch rút khi còn chờ | `cancelled` | `cancel` |
| Sắp tới / Đang ngừng / Đã kết thúc | Tình trạng của lần đã duyệt theo ngày hôm nay | `upcoming` · `active` · `ended` | tự tính theo ngày · `resume` (Đã kết thúc) |
| Công ty tạm ngừng | Tình trạng của công ty trong danh mục khi đang trong thời gian ngừng | `suspended` | `refresh_status()` |

## 3. Input & Output

**Input** – thông tin người đề nghị nhập:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty người đề nghị được giao (CFO, Chủ tịch chọn mọi công ty) | `company_id` |
| Từ ngày | Có | Không lùi quá 31 ngày so với hôm nay | `from_date` |
| Đến ngày | Có | Từ "từ ngày" trở đi, tối đa 12 tháng; muốn ngừng tiếp thì lập lần mới. Không trùng thời gian với lần tạm ngừng khác đang chờ hoặc đã duyệt của công ty; trùng thì phần mềm cho biết lần bị trùng | `to_date` |
| Số thông báo | Không | Thông báo gửi cơ quan đăng ký kinh doanh, thuế; tối đa 200 ký tự | `ref_no` |
| Lý do | Không | Tối đa 2.000 ký tự | `reason` |
| Ngày hoạt động trở lại | Khi Chủ tịch cho hoạt động lại | Mặc định hôm nay; từ "từ ngày" đến ngày sau "đến ngày". Sau đó công ty đã tự hoạt động lại, không cần bấm | `end_date` |

**Kiểm tra trước khi ngừng** – danh sách phần mềm lập khi người đề nghị chọn công ty và ngày:

| Nhóm | Nội dung | Mức | Mã |
|---|---|---|---|
| TIMORI ONE | Chứng từ nháp, đang duyệt, chờ chi của từng phân hệ; đề nghị tạm ứng, thanh toán đang xử lý | Cần lưu ý | `warn` |
| TIMORI ONE | Hợp đồng đang thực hiện | Thông tin | `info` |
| Khoản vay | Các kỳ trả gốc, lãi rơi vào thời gian ngừng, kèm tổng gốc và lãi dự kiến | Thông tin | `info` |
| Phần mềm kế toán | Chứng từ nháp trước ngày ngừng (phải ghi sổ hoặc hủy để tự khóa sổ được) | Lỗi | `err` |
| Phần mềm kế toán | Chứng từ đã ghi sổ có ngày từ ngày ngừng; tình trạng khóa sổ; số dư phải thu, phải trả | Cần lưu ý / thông tin | `warn` · `info` |
| Thủ tục | Nhắc gửi thông báo cơ quan nhà nước; ngừng trọn tháng, quý, năm thì không phải nộp tờ khai kỳ đó | Thông tin | `info` |

**Khoản được lập trong thời gian ngừng** – xét theo ngày chứng từ:

| Phần mềm | Được lập | Người duyệt | Mã |
|---|---|---|---|
| TIMORI ONE – Thu Chi | Trả nợ gốc vay, trả lãi vay, phí khoản vay, phí ngân hàng, nộp thuế phí lệ phí, nộp bảo hiểm, lãi tiền gửi, hoàn thuế, thu tiền khách hàng, thu hồi ký quỹ đặt cọc, thu hồi cho vay và vốn đầu tư, nhận góp vốn; chứng từ lập từ sao kê ngân hàng (tiền đã ra, vào tài khoản) | Tuyến bắt buộc qua Chủ tịch | `SUSP_KINDS` · `bank_origin` |
| TIMORI ONE – Thanh toán lương | Bảng lương | Tuyến bắt buộc qua Chủ tịch | `payroll` |
| Phần mềm kế toán | Mọi chứng từ do Kế toán trưởng lập (lãi vay, phí ngân hàng, thuế, khấu hao…) và chứng từ đồng bộ từ TIMORI ONE | Chủ tịch bấm "Duyệt – tạm ngừng" từng chứng từ trước khi ghi sổ; chứng từ đồng bộ từ TIMORI ONE coi như đã duyệt | `guardWrite()` · `guardPost()` |

Ở TIMORI ONE, các nghiệp vụ khác không lập được: đề nghị tạm ứng, thanh toán, hợp đồng mới, thanh toán đối tác, quỹ tiền mặt, hồ sơ vay.

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Thông báo đề nghị | Khi gửi (trừ Chủ tịch tự lập) | Mọi Chủ tịch đang hoạt động, qua email, Zalo | `notify` |
| Chặn lập chứng từ, đề nghị, hợp đồng | Trong thời gian ngừng | Hiện lý do và hướng dẫn trên màn hình lập | `guard_doc()` · `guard_company()` |
| Các lần tạm ngừng gửi phần mềm kế toán | Khi duyệt, khi cho hoạt động trở lại; luồng nền gửi lại khi lỗi | Phần mềm kế toán lưu các lần ngừng, gắn nhãn cho công ty | `push()` |
| Khóa sổ tự động | Khi đến ngày ngừng và không còn chứng từ nháp trước ngày đó | Phần mềm kế toán khóa sổ đến ngày trước ngày ngừng, ghi nhật ký | `applyLock()` |
| Nhãn tạm ngừng | Khi đang ngừng | Dashboard, Khoản vay, Kiểm tra kế toán; công ty không chấm điểm kiểm tra kế toán | `current_map()` |
| Lịch sử | Mỗi thao tác | Ai làm, lúc nào, ghi chú | `suspension_events` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Thời gian ngừng là từ "từ ngày" đến "đến ngày", hoặc đến hôm trước ngày hoạt động trở lại nếu Chủ tịch cho hoạt động lại sớm. Trong thời gian ngừng:
  - Chỉ lập được các khoản ở bảng Khoản được lập trong thời gian ngừng (mục 3); xét theo ngày chứng từ, không theo ngày lập.
  - Mọi khoản ở TIMORI ONE phải qua Chủ tịch duyệt.
  - Lập khoản khác thì bị chặn; phần mềm hướng dẫn xin Chủ tịch cho hoạt động trở lại.
- **R2** Ở phần mềm kế toán, chứng từ có ngày thuộc thời gian ngừng chỉ ghi sổ được khi Chủ tịch đã bấm "Duyệt – tạm ngừng"; sửa nội dung thì phải duyệt lại.
- **R3** Đến ngày ngừng, sổ kế toán tự khóa đến hôm trước (không thêm, sửa chứng từ có ngày đến mốc đó), chỉ khi không còn chứng từ nháp trước ngày đó.
- **R4** Ngừng trọn tháng, quý, năm thì không phải nộp tờ khai thuế kỳ đó, và Kiểm tra kế toán hằng tuần bỏ nhiệm vụ nộp tờ khai kỳ đó. Ngừng không trọn kỳ vẫn nộp.
- **R5** Từ chối phải ghi lý do để người đề nghị biết. ⚠ Hiện Chủ tịch từ chối được mà không ghi lý do.

**Edge case**

- **E1** Hai đề nghị trùng thời gian được gửi gần như cùng lúc → khi Chủ tịch duyệt, lần thứ hai bị chặn vì trùng.
- **E2** Còn chứng từ nháp trước ngày ngừng ở phần mềm kế toán → danh sách kiểm tra báo lỗi nhưng vẫn gửi được. Sổ chưa khóa; phần mềm thử lại mỗi giờ cho đến khi kế toán xử lý xong (R3).
- **E3** Phần mềm kế toán không kết nối được (không trả lời trong 60 giây) → TIMORI ONE ghi lỗi trên lần tạm ngừng và tự gửi lại; người có quyền đề nghị cũng bấm gửi lại được.
- **E4** Danh sách kiểm tra trước khi ngừng có mục mức Lỗi → nên chặn gửi hoặc cảnh báo khi duyệt. ⚠ Hiện danh sách chỉ để tham khảo, đề nghị vẫn gửi và duyệt được bình thường.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| KTTH, Kế toán trưởng nhóm | Đề nghị và rút đề nghị của mình cho công ty được giao; xem công ty mình | `chief_accountant` · `group_chief` |
| CFO | Đề nghị cho mọi công ty; rút đề nghị của mình; xem tất cả | `cfo` |
| Chủ tịch | Đề nghị (có hiệu lực ngay); duyệt, từ chối, rút; cho hoạt động trở lại; xem tất cả; duyệt từng chứng từ thuộc thời gian ngừng ở phần mềm kế toán | `chairman` |
| KSNB, Ngân quỹ, Kế toán ngân sách | Xem tất cả, xem danh sách kiểm tra | `auditor` · `treasury` · `budget` |
| Giám đốc khối | Xem công ty mình, xem danh sách kiểm tra | `director` |
| Kế toán trưởng ở phần mềm kế toán | Lập chứng từ và chạy nghiệp vụ tự động có ngày thuộc thời gian ngừng | `ktt` (kế toán) |
| Quản trị hệ thống | Không xem | `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Hệ thống** | |
| └ Tạm ngừng kinh doanh | Xem việc tồn; đề nghị, rút; duyệt, từ chối; cho hoạt động trở lại; gửi lại sang phần mềm kế toán; xem |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập đề nghị | KTTH, Kế toán trưởng nhóm hoặc CFO | KTTH, Kế toán trưởng nhóm phải được giao VHS | test.ktth (hoặc test.kttruong, test.cfo) |
| Chủ tịch duyệt, cho hoạt động trở lại | Chủ tịch | Không duyệt đề nghị do chính mình lập (Chủ tịch tự lập thì có hiệu lực ngay) | test.chutich |
| Kế toán lập khoản bắt buộc ở TIMORI ONE | Kế toán viên | Được giao VHS; có quyền lập Thu Chi & Vay nợ | test.ketoan |
| Kế toán trưởng lập chứng từ ở phần mềm Kế toán | Kế toán trưởng (phần mềm Kế toán) | Quyền Kế toán trưởng ở phần mềm Kế toán | test.ktth |
| Chủ tịch duyệt chứng từ ở phần mềm Kế toán | Chủ tịch | Đăng nhập phần mềm Kế toán bằng tài khoản TIMORI ONE | test.chutich |
| Người chỉ xem | Kiểm soát nội bộ, Ngân quỹ, Kế toán ngân sách, Giám đốc | – | test.ksnb, test.nganquy, test.ktngansach, test.giamdoc |

**Kịch bản thử nhanh:**

1. Chuẩn bị: tạm ngừng VHS ảnh hưởng mọi tài liệu khác đang test trên VHS. Khi đến ngày ngừng, phần mềm Kế toán tự khóa sổ VHS đến hôm trước, mà việc khóa này không tự mở lại. Muốn chỉ thử đề nghị và duyệt thì chọn "từ ngày" ở tháng sau. Chỉ chọn từ hôm nay khi chấp nhận VHS bị khóa sổ đến hôm qua.
2. Đăng nhập test.ktth → Hệ thống › Tạm ngừng kinh doanh → chọn VHS, từ ngày, đến ngày, số thông báo, lý do → xem danh sách kiểm tra → gửi. Mong đợi: đề nghị Chờ Chủ tịch duyệt; test.ksnb thấy đề nghị.
3. test.chutich → Đề nghị › Việc chờ tôi duyệt → mở → duyệt. Mong đợi: đề nghị Đã duyệt; khi tới ngày ngừng, VHS hiện nhãn tạm ngừng ở cả hai phần mềm.
4. Trong thời gian ngừng: test.phutrachhd lập hợp đồng mới cho VHS, test.nhanvien lập đề nghị tạm ứng. Mong đợi: cả hai bị chặn. test.ketoan lập Thu Chi loại phí ngân hàng. Mong đợi: lập được, tuyến duyệt có thêm bước Chủ tịch.
5. test.chutich → Hệ thống › Tạm ngừng kinh doanh → cho VHS hoạt động trở lại. Mong đợi: lập hợp đồng, đề nghị bình thường trở lại.
6. Thử rút: test.ktth lập một đề nghị khác rồi rút trước khi Chủ tịch duyệt. Mong đợi: đề nghị Đã rút.
