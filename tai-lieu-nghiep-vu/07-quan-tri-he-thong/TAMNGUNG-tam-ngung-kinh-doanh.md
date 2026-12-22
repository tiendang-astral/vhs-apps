# Tạm ngừng kinh doanh `TAMNGUNG`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 30/11/2026; NĐ 252/2026/NĐ-CP; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/suspension.py`; `Timori-ke-toan-app/suspend.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** CFO, Kế toán trưởng nhóm hoặc KTTH đề nghị cho một công ty tạm ngừng kinh doanh trong một khoảng thời gian (mỗi lần tối đa 12 tháng), kèm số thông báo gửi cơ quan đăng ký kinh doanh, cơ quan thuế và lý do. Trước khi gửi, phần mềm liệt kê các việc còn tồn cần xử lý. Chủ tịch duyệt thì lần tạm ngừng có hiệu lực. Trong thời gian ngừng, cả hai phần mềm chỉ cho lập các khoản bắt buộc và Chủ tịch duyệt từng khoản; phần mềm kế toán tự khóa sổ đến ngày trước ngày ngừng. Công ty hoạt động trở lại khi Chủ tịch bấm, hoặc tự động khi qua "đến ngày".

**Yêu cầu kỹ thuật:** Trạng thái công ty được cập nhật 5 phút một lần và mỗi khi mở trang. Khi chưa khóa sổ được, phần mềm thử gửi lại sang phần mềm kế toán tối đa một lần mỗi giờ. Mỗi lần gọi phần mềm kế toán chờ tối đa 60 giây.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["CFO, Kế toán trưởng nhóm, KTTH xem việc tồn, lập đề nghị"] --> B{"Chủ tịch duyệt"}
    B -- "Từ chối" --> X(["Kết thúc: bị từ chối"])
    B -- "Đồng ý" --> C["Kế toán ghi sổ hoặc hủy chứng từ nháp trước ngày ngừng"]
    subgraph KT["Trong thời gian ngừng, ở cả hai phần mềm"]
        D["Kế toán trưởng lập khoản bắt buộc"] --> E{"Chủ tịch duyệt từng khoản"}
    end
    C --> D
    E --> F["Chủ tịch cho hoạt động trở lại, hoặc hết thời hạn"]
    F --> G(["Kết thúc"])
```

Người đề nghị chọn công ty, khoảng thời gian, xem danh sách kiểm tra trước khi ngừng (chứng từ đang dở, đề nghị thanh toán đang xử lý, hợp đồng đang thực hiện, kỳ trả nợ vay rơi vào thời gian ngừng, việc tồn ở phần mềm kế toán) rồi gửi. Chủ tịch nhận thông báo và duyệt hoặc từ chối; đề nghị do Chủ tịch tự lập có hiệu lực ngay. Khi đến ngày ngừng, phần mềm kế toán tự khóa sổ đến ngày trước đó nếu không còn chứng từ nháp; nếu còn thì chờ kế toán xử lý xong. Trong thời gian ngừng, chỉ các khoản bắt buộc được lập và Chủ tịch duyệt từng khoản. Chủ tịch có thể cho công ty hoạt động trở lại sớm; nếu không, công ty tự hoạt động trở lại sau "đến ngày". Khi đề nghị còn chờ duyệt, người đề nghị hoặc Chủ tịch có thể rút.

**Khoản được lập trong thời gian ngừng**

Ở mỗi phần mềm, chỉ các khoản sau được lập cho ngày thuộc thời gian ngừng:

| Phần mềm | Được lập | Người duyệt | Mã |
|---|---|---|---|
| TIMORI ONE – Thu Chi | Trả nợ gốc vay, trả lãi vay, phí khoản vay, phí ngân hàng, nộp thuế phí lệ phí, nộp bảo hiểm, lãi tiền gửi, hoàn thuế, thu tiền khách hàng, thu hồi ký quỹ đặt cọc, thu hồi cho vay và vốn đầu tư, nhận góp vốn; chứng từ lập từ sao kê ngân hàng | Tuyến bắt buộc qua Chủ tịch | `SUSP_KINDS` · `bank_origin` |
| TIMORI ONE – Thanh toán lương | Bảng lương | Tuyến bắt buộc qua Chủ tịch | `payroll` |
| Phần mềm kế toán | Mọi chứng từ do Kế toán trưởng lập (lãi vay, phí ngân hàng, thuế, khấu hao…) và chứng từ đồng bộ từ TIMORI ONE | Chủ tịch bấm "Duyệt – tạm ngừng" từng chứng từ trước khi ghi sổ; chứng từ đồng bộ từ TIMORI ONE coi như đã duyệt | `guardWrite()` · `guardPost()` |

Ở TIMORI ONE, các nghiệp vụ khác không lập được: đề nghị tạm ứng, thanh toán, hợp đồng mới, thanh toán đối tác, quỹ tiền mặt, hồ sơ vay.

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

Lần tạm ngừng đã duyệt được hiển thị theo ngày hiện tại: Sắp tới (chưa đến "từ ngày"), Đang ngừng, Đã kết thúc (qua "đến ngày" hoặc Chủ tịch đã cho hoạt động trở lại). Cho hoạt động trở lại đúng vào "từ ngày" thì coi như không tạm ngừng. Công ty đang ngừng được đánh dấu tạm ngừng trong danh mục công ty và tự hết khi lần ngừng kết thúc.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Chủ tịch duyệt | Đã gửi, chưa có hiệu lực | `pending` |
| Đã duyệt | Có hiệu lực theo khoảng thời gian đã duyệt | `approved` |
| Từ chối | Chủ tịch không đồng ý | `rejected` |
| Đã rút | Người đề nghị hoặc Chủ tịch rút khi còn chờ | `cancelled` |
| Sắp tới / Đang ngừng / Đã kết thúc | Tình trạng của lần đã duyệt theo ngày hôm nay | `upcoming` · `active` · `ended` |
| Công ty tạm ngừng | Tình trạng của công ty trong danh mục khi đang trong thời gian ngừng | `suspended` |

## 3. Input & Output

**Input** – thông tin người đề nghị nhập:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty người đề nghị được giao (CFO, Chủ tịch chọn mọi công ty) | `company_id` |
| Từ ngày | Có | Không lùi quá 31 ngày so với hôm nay | `from_date` |
| Đến ngày | Có | Từ "từ ngày" trở đi, tối đa 12 tháng; không trùng thời gian với lần tạm ngừng khác đang chờ hoặc đã duyệt của công ty | `to_date` |
| Số thông báo | Không | Thông báo gửi cơ quan đăng ký kinh doanh, thuế; tối đa 200 ký tự | `ref_no` |
| Lý do | Không | Tối đa 2.000 ký tự | `reason` |
| Ngày hoạt động trở lại | Khi Chủ tịch cho hoạt động lại | Mặc định hôm nay; từ "từ ngày" đến ngày sau "đến ngày" | `end_date` |

**Kiểm tra trước khi ngừng** – danh sách phần mềm lập khi người đề nghị chọn công ty và ngày:

| Nhóm | Nội dung | Mức | Mã |
|---|---|---|---|
| TIMORI ONE | Chứng từ nháp, đang duyệt, chờ chi của từng phân hệ; đề nghị tạm ứng, thanh toán đang xử lý | Cần lưu ý | `warn` |
| TIMORI ONE | Hợp đồng đang thực hiện | Thông tin | `info` |
| Khoản vay | Các kỳ trả gốc, lãi rơi vào thời gian ngừng, kèm tổng gốc và lãi dự kiến | Thông tin | `info` |
| Phần mềm kế toán | Chứng từ nháp trước ngày ngừng (phải ghi sổ hoặc hủy để tự khóa sổ được) | Lỗi | `err` |
| Phần mềm kế toán | Chứng từ đã ghi sổ có ngày từ ngày ngừng; tình trạng khóa sổ; số dư phải thu, phải trả | Cần lưu ý / thông tin | `warn` · `info` |
| Thủ tục | Nhắc gửi thông báo cơ quan nhà nước; ngừng trọn tháng, quý, năm thì không phải nộp tờ khai kỳ đó | Thông tin | `info` |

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

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ Chủ tịch, CFO, Kế toán trưởng nhóm, KTTH (công ty mình) đề nghị tạm ngừng.
- **R2** Chỉ Chủ tịch duyệt, từ chối tạm ngừng và cho hoạt động trở lại.
- **R3** Mỗi lần tạm ngừng tối đa 12 tháng; muốn ngừng tiếp thì lập lần mới.
- **R4** Các lần tạm ngừng của một công ty không được trùng thời gian.
- **R5** Lần tạm ngừng chỉ có hiệu lực khi đã được duyệt.
- **R6** Trong thời gian ngừng, chỉ lập được các khoản bắt buộc ở bảng trên; điều kiện xét theo ngày chứng từ, không theo ngày lập.
- **R7** Trong thời gian ngừng, mọi khoản ở TIMORI ONE phải qua Chủ tịch duyệt.
- **R8** Ở phần mềm kế toán, chỉ Kế toán trưởng lập, sửa chứng từ và chạy nghiệp vụ tự động có ngày thuộc thời gian ngừng.
- **R9** Ở phần mềm kế toán, chứng từ thuộc thời gian ngừng chỉ ghi sổ được khi Chủ tịch đã duyệt; sửa nội dung thì phải duyệt lại.
- **R10** Sổ kế toán được khóa đến ngày trước ngày ngừng, chỉ khi không còn chứng từ nháp trước ngày đó.
- **R11** Ngừng trọn tháng, quý, năm thì không phải nộp tờ khai thuế kỳ đó; ngừng không trọn kỳ vẫn nộp.
- **R12** Chỉ rút được đề nghị đang chờ duyệt.
- **R13** Mọi thao tác đều được ghi lịch sử.

**Edge case**

- **E1** Đề nghị trùng thời gian với một lần đang chờ hoặc đã duyệt → phần mềm chặn và cho biết lần bị trùng (R4).
- **E2** Hai đề nghị trùng thời gian được gửi gần như cùng lúc → khi Chủ tịch duyệt, lần thứ hai bị chặn vì trùng (R4).
- **E3** Còn chứng từ nháp trước ngày ngừng ở phần mềm kế toán → danh sách kiểm tra báo lỗi nhưng vẫn gửi được; sổ chưa khóa, phần mềm thử lại mỗi giờ cho đến khi kế toán xử lý xong (R10).
- **E4** Chi một khoản không thuộc danh sách bắt buộc trong thời gian ngừng → phần mềm chặn, hướng dẫn Chủ tịch cho hoạt động trở lại (R6).
- **E5** Chứng từ lập từ sao kê ngân hàng (tiền đã ra, vào tài khoản) trong thời gian ngừng → vẫn được ghi nhận, Chủ tịch duyệt.
- **E6** Cho hoạt động trở lại sau "đến ngày" → phần mềm chặn vì công ty đã tự hoạt động lại.
- **E7** Phần mềm kế toán không kết nối được → TIMORI ONE ghi lỗi trên lần tạm ngừng; luồng nền tự gửi lại; người có quyền đề nghị có thể bấm gửi lại.
- **E8** Từ chối mà không ghi lý do → phần mềm phải chặn để người đề nghị biết lý do. ⚠ Hiện Chủ tịch từ chối được mà không cần ghi lý do.
- **E9** Danh sách kiểm tra trước khi ngừng có mục mức Lỗi → nên chặn gửi hoặc cảnh báo khi duyệt. ⚠ Hiện danh sách chỉ để tham khảo, đề nghị vẫn gửi và duyệt được bình thường.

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

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Thời gian ngừng | Từ "từ ngày" đến "đến ngày", hoặc đến ngày trước ngày hoạt động trở lại nếu Chủ tịch cho hoạt động lại sớm | `last_day()` |
| Khoản bắt buộc | Khoản vẫn phải phát sinh khi ngừng: trả nợ vay, phí ngân hàng, thuế, bảo hiểm, thu hồi công nợ, lương… | `SUSP_KINDS` |
| Khóa sổ | Không cho thêm, sửa chứng từ có ngày đến mốc đã khóa ở phần mềm kế toán | `locked_until` |
| Duyệt – tạm ngừng | Chủ tịch duyệt riêng một chứng từ thuộc thời gian ngừng ở phần mềm kế toán | `susp_ok_by` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ thu chi | Chỉ cho lập khoản bắt buộc và bảng lương trong thời gian ngừng; tuyến duyệt bắt buộc qua Chủ tịch |
| Đề nghị tạm ứng / thanh toán, Quản lý hợp đồng | Không lập được khi công ty đang tạm ngừng |
| Khoản vay | Cung cấp các kỳ trả gốc, lãi rơi vào thời gian ngừng; hiện nhãn tạm ngừng |
| Phần mềm kế toán | Nhận các lần ngừng; tự khóa sổ; chặn lập, ghi sổ chứng từ thuộc thời gian ngừng khi chưa có Chủ tịch duyệt; cung cấp việc tồn cho danh sách kiểm tra |
| Kiểm tra kế toán hằng tuần | Không chấm điểm công ty đang ngừng; bỏ nhiệm vụ nộp tờ khai của kỳ ngừng trọn |
| Hồ sơ pháp lý công ty | Gửi hồ sơ sang phần mềm kế toán qua cùng đường kết nối |
