# Nghỉ phép `NGHIPHEP`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 19/11/2026, 20/12/2026 và 21/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần nghỉ phép), `app/services/hrmaster.py` (quỹ phép năm) · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Nhân viên gửi đơn nghỉ (phép năm, nghỉ bù, nghỉ không lương, nghỉ chế độ) hoặc đơn đi muộn / về sớm trên phần mềm. Trưởng bộ phận duyệt đơn; đợt nghỉ trên 2 ngày thì trưởng bộ phận xác nhận rồi Giám đốc duyệt. Phần mềm tự tính quỹ phép năm của từng người, tự chuyển phần nghỉ vượt quỹ phép thành nghỉ không lương, và cung cấp số ngày nghỉ đã duyệt cho bảng lương, bảng chấm công.

**Yêu cầu kỹ thuật:** Ngày làm việc được tính theo các thứ nghỉ hằng tuần do quản trị cấu hình (mặc định nghỉ Thứ Bảy và Chủ nhật). Danh sách đơn hiển thị tối đa 1.000 đơn mỗi lần xem. Chưa có số liệu về khối lượng đơn.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên lập đơn nghỉ, gửi"] --> B{"Trưởng bộ phận"}
    B -- "Đợt nghỉ đến 2 ngày: Duyệt" --> F
    B -- "Đợt nghỉ trên 2 ngày: Xác nhận" --> C{"Giám đốc duyệt"}
    C -- "Duyệt" --> F
    B -- "Từ chối" --> X(["Kết thúc"])
    C -- "Từ chối" --> X
    subgraph BL["Bảng lương"]
        F["HCNS lấy ngày nghỉ vào bảng chấm công"]
    end
    F --> X
```

Nhân viên chọn loại nghỉ, ngày nghỉ và ghi lý do rồi gửi đơn. Đơn đến trưởng bộ phận (cấp trên trực tiếp). Nếu cả đợt nghỉ không quá 2 ngày, trưởng bộ phận duyệt là xong. Nếu đợt nghỉ trên 2 ngày, trưởng bộ phận chỉ xác nhận, sau đó đơn chuyển lên Giám đốc duyệt. Ở bước nào người duyệt cũng có thể từ chối và phải ghi lý do. Khi đơn được duyệt, phần mềm báo cho người nghỉ và những người cần biết; đến kỳ lương, HCNS lấy các ngày nghỉ đã duyệt vào bảng chấm công.

HCNS, cấp trên trực tiếp hoặc Chủ tịch có thể ghi đơn thay cho nhân viên (người không có tài khoản, hoặc báo nghỉ bằng lời).

**Tuyến duyệt**

Tuyến duyệt phụ thuộc vào người nghỉ và độ dài của cả đợt nghỉ:

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Đợt nghỉ đến 2 ngày, hoặc đơn đi muộn / về sớm | Trưởng bộ phận | `head` |
| Đợt nghỉ trên 2 ngày | Trưởng bộ phận xác nhận → Giám đốc duyệt | `head → dir` |
| Người chưa được khai báo cấp trên | Chủ tịch duyệt | `approvers()` |
| Chủ tịch nghỉ | Không cần duyệt; gửi là duyệt xong | – |

- **Đợt nghỉ** là đơn đang gửi cộng với các đơn chờ duyệt hoặc đã duyệt của cùng người nằm liền trước hoặc liền sau (chỉ cách nhau bởi ngày nghỉ hằng tuần). Nhờ đó, tách một đợt nghỉ dài thành nhiều đơn ngắn vẫn phải qua Giám đốc.
- **Trưởng bộ phận** là cấp trên trực tiếp: người được chỉ định riêng cho nhân viên; nếu không có thì là trưởng phòng của nhân viên; nếu phòng chưa có trưởng phòng thì là trưởng phòng cấp trên.
- **Giám đốc** ở bước thứ hai là Giám đốc của công ty người nghỉ thuộc về. Nếu nhiều Giám đốc cùng được giao công ty đó, phần mềm chọn người phụ trách ít công ty nhất. Công ty chưa phân Giám đốc thì lấy Giám đốc của các công ty cùng nhóm (Giám đốc khối). Người nghỉ là Giám đốc, thuộc phòng ban dùng chung, hoặc không tìm được Giám đốc nào thì Chủ tịch duyệt.
- Chủ tịch duyệt được mọi đơn ở mọi bước, và Chủ tịch duyệt là duyệt xong. Trưởng bộ phận đồng thời là Giám đốc của bước hai thì một lần duyệt là xong.
- Cấp trên trực tiếp hoặc Chủ tịch ghi đơn thay thì đơn coi như đã qua bước của chính họ: đơn ngắn được duyệt ngay; đơn trên 2 ngày do trưởng bộ phận ghi thay chuyển thẳng tới Giám đốc. Đơn do HCNS ghi thay vẫn đi đủ tuyến như nhân viên tự gửi.

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ duyệt" as pending
    state "Đã duyệt" as approved
    state "Từ chối" as rejected
    state "Đã hủy" as cancelled
    [*] --> pending: Gửi đơn
    [*] --> approved: Chủ tịch / cấp trên ghi thay
    pending --> pending: Trưởng bộ phận xác nhận, chuyển Giám đốc
    pending --> approved: Duyệt
    pending --> rejected: Từ chối
    pending --> cancelled: Người nghỉ hủy
    approved --> cancelled: Hủy
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

Đơn không có trạng thái Nháp: bấm gửi là đơn vào Chờ duyệt ngay (hoặc Đã duyệt nếu không cần duyệt). Trong trạng thái Chờ duyệt, đơn đợt dài đi qua hai bước nhỏ: chờ trưởng bộ phận xác nhận, rồi chờ Giám đốc duyệt. Đơn Đã duyệt vẫn hủy được (xem R10); đơn Từ chối và Đã hủy không mở lại được.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ duyệt | Đơn đang chờ trưởng bộ phận duyệt hoặc xác nhận | `pending` |
| Chờ duyệt – chờ Giám đốc | Trưởng bộ phận đã xác nhận đợt nghỉ trên 2 ngày, đang chờ Giám đốc duyệt | `pending` + `stage = dir` |
| Đã duyệt | Đơn có hiệu lực; được tính vào quỹ phép và bảng chấm công | `approved` |
| Từ chối | Người duyệt không đồng ý, có ghi lý do | `rejected` |
| Đã hủy | Người nghỉ hoặc người có quyền đã hủy đơn | `cancelled` |

## 3. Input & Output

**Input** – thông tin nhập vào đơn nghỉ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Người nghỉ | Có | Mặc định là người lập. Chọn người khác khi ghi thay (xem Phân quyền) | `user_id` |
| Loại nghỉ | Có | Một trong năm loại ở bảng Theo loại | `kind` |
| Từ ngày | Có | Không được là ngày đã qua nếu tự gửi (R2) | `from_date` |
| Đến ngày | Không | Bỏ trống là nghỉ một ngày; không được trước Từ ngày | `to_date` |
| Buổi | Không | Cả ngày, Buổi sáng hoặc Buổi chiều. Nghỉ nửa ngày chỉ áp dụng cho đơn một ngày | `half` |
| Từ giờ – Đến giờ | Với loại Đi muộn / Về sớm | Dạng giờ:phút, giờ kết thúc sau giờ bắt đầu | `from_time` · `to_time` |
| Lý do | Có | Tối đa 1.000 ký tự | `reason` |
| Số ngày | – | Phần mềm tự đếm số ngày làm việc trong khoảng đã chọn; nửa ngày tính 0,5 | `days` |

**Theo loại** – điểm khác nhau giữa các loại nghỉ:

| | Nghỉ phép năm | Nghỉ bù | Nghỉ không lương | Nghỉ chế độ | Đi muộn / Về sớm |
|---|---|---|---|---|---|
| Mã loại | `annual` | `comp` | `unpaid` | `policy` | `late` |
| Trừ vào quỹ phép năm | Có | Không | Không | Không | Không |
| Kiểm tra khi gửi | Đối chiếu quỹ phép còn được dùng; phần thiếu chuyển thành nghỉ không lương (R6) | – | – | – | Chỉ một ngày, phải có giờ từ – đến |
| Ghi thay cho ngày đã qua | Không | Không | Được | Được (ốm đau, thai sản… có giấy tờ) | Không |
| Tính vào đợt nghỉ trên 2 ngày | Có | Có | Có | Có | Không |
| Báo cho người cần biết khi duyệt | Có | Có | Có | Có | Không |
| Ký hiệu trên bảng chấm công | NP (nửa ngày 1/2P) | NB (nửa ngày 1/2P) | KL (nửa ngày 1/2K) | CĐ | Chỉ đếm số lần |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Đơn nghỉ | Khi gửi. Đơn phép năm vượt quỹ được tách thành hai đơn: phép năm và nghỉ không lương | Danh sách đơn của người nghỉ; mục Chờ tôi duyệt của người duyệt | `work_leaves` · `split_annual()` |
| Thông báo chờ duyệt | Khi gửi đơn và khi trưởng bộ phận xác nhận đơn đợt dài | Trưởng bộ phận, hoặc Giám đốc ở bước hai | `_notify()` |
| Thông báo kết quả | Khi duyệt, từ chối, trưởng bộ phận xác nhận, hoặc người khác hủy đơn | Người nghỉ; trưởng bộ phận đã xác nhận cũng được báo khi Giám đốc từ chối | `_notify()` |
| Thông báo cho người cần biết | Khi đơn nghỉ được duyệt (trừ đi muộn / về sớm) | Giám đốc duyệt đơn của người đó, Trưởng phòng HCNS phụ trách, Chủ tịch, cấp trên trực tiếp | `leave_fyi()` |
| Thông báo hủy đơn đã duyệt | Khi người nghỉ tự hủy đơn đã duyệt | Cấp trên trực tiếp (hoặc Chủ tịch) | `_notify()` |
| Quỹ phép năm | Mỗi khi xem | Ô quỹ phép của nhân viên; bảng Quỹ phép cho HCNS và cấp trên | `balance()` · `quota_report()` |
| Ngày nghỉ theo tháng | Khi bảng lương yêu cầu | Từng ngày nghỉ đã duyệt theo loại, để điền bảng chấm công ở Bảng lương (TIMORI ONE) và Lương (TIMORI ONE · Kế toán) | `leaves_export()` |
| Đề nghị của tôi đang ở đâu | Mỗi khi xem | Người nghỉ thấy đơn đang chờ ai | `mytrack._leaves()` |
| Lịch sử | Mỗi thao tác | Ai làm, lúc nào, ghi chú | `log()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Người nghỉ không được tự duyệt, tự xác nhận hoặc tự từ chối đơn của mình.
- **R2** Đơn nghỉ phải gửi tại hoặc trước ngày nghỉ. Ngày nghỉ không có đơn được tính là nghỉ không lương.
- **R3** Với ngày đã qua, chỉ HCNS phụ trách, cấp trên trực tiếp hoặc Chủ tịch được ghi thay, và chỉ được ghi Nghỉ không lương hoặc Nghỉ chế độ.
- **R4** Một người không được có hai đơn nghỉ chờ duyệt hoặc đã duyệt trùng ngày, trừ trường hợp một đơn buổi sáng và một đơn buổi chiều của cùng một ngày.
- **R5** Đợt nghỉ trên 2 ngày phải được trưởng bộ phận xác nhận và Giám đốc duyệt; đợt nghỉ tính cả các đơn nối liền.
- **R6** Phép năm chỉ dùng trong phạm vi số ngày còn được dùng. Người đang thử việc chưa có phép năm. Phần vượt được ghi thành nghỉ không lương và phần mềm báo rõ cho người gửi.
- **R7** Phép năm tính theo năm dương lịch: hết mỗi tháng làm chính thức được cộng 1 ngày, tối đa 12 ngày một năm; hết năm số còn lại bị bỏ, không chuyển sang năm sau.
- **R8** Số phép còn được dùng bằng số phép đã có trừ số đã nghỉ và số đang chờ duyệt.
- **R9** Từ chối đơn, hoặc hủy đơn đã duyệt của người khác, phải ghi lý do.
- **R10** Người nghỉ được hủy đơn đang chờ duyệt, hoặc đơn đã duyệt mà chưa tới ngày nghỉ. Cấp trên trực tiếp, Chủ tịch và HCNS phụ trách được hủy đơn đã duyệt ở bất kỳ ngày nào.
- **R11** Chỉ đơn đã duyệt mới được đưa vào bảng chấm công.
- **R12** Mọi thao tác trên đơn đều được ghi vào lịch sử.

**Edge case**

*Khi gửi đơn*

- **E1** Nhân viên tự gửi đơn cho ngày đã qua → phần mềm chặn và hướng dẫn báo HCNS nếu là nghỉ chế độ (R2).
- **E2** Ghi thay đơn phép năm cho ngày đã qua → phần mềm chặn, chỉ cho chọn Nghỉ không lương hoặc Nghỉ chế độ (R3).
- **E3** Chọn khoảng ngày chỉ toàn ngày nghỉ hằng tuần → phần mềm chặn vì không có ngày làm việc nào.
- **E4** Xin nửa ngày cho đơn nhiều ngày → phần mềm chặn.
- **E5** Đơn trùng ngày với đơn đã có → phần mềm chặn và cho biết đơn bị trùng (R4).
- **E6** Phép năm còn 2,5 ngày mà xin 4 ngày → phần mềm tách thành 2 ngày phép năm đầu và 2 ngày nghỉ không lương sau. Phần lẻ nửa ngày không được dùng (R6).
- **E7** Xin nửa ngày phép năm khi còn dưới nửa ngày phép, hoặc còn dưới 1 ngày khi xin nhiều ngày → cả đơn ghi thành nghỉ không lương (R6).
- **E8** Người đang thử việc xin phép năm → cả đơn ghi thành nghỉ không lương và báo ngày bắt đầu làm chính thức (R6).
- **E9** HCNS chưa khai ngày vào làm hoặc ngày hết thử việc → đơn vẫn ghi phép năm, phần mềm nhắc HCNS bổ sung để tính phép.
- **E10** Nhân viên xin 2 ngày, sau đó xin thêm 1 ngày nối liền → đơn sau cần Giám đốc duyệt (R5). ⚠ Hiện đơn trước, nếu còn đang chờ, vẫn chỉ cần trưởng bộ phận duyệt.
- **E11** Đơn nửa ngày chọn đúng Thứ Bảy hoặc Chủ nhật → phải bị chặn như E3. ⚠ Hiện phần mềm không kiểm tra ngày nghỉ hằng tuần với đơn nửa ngày và vẫn tính 0,5 ngày.
- **E12** Đơn nghỉ trùng ngày lễ, Tết → ngày lễ không được trừ vào số ngày nghỉ. ⚠ Hiện phần mềm chỉ bỏ qua các thứ nghỉ hằng tuần, chưa có lịch nghỉ lễ nên ngày lễ vẫn bị tính.
- **E13** Đơn nghỉ kéo qua năm mới (ví dụ 30/12 đến 02/01) → mỗi ngày phải trừ vào phép của năm chứa ngày đó. ⚠ Hiện cả đơn được tính vào năm của ngày bắt đầu.
- **E14** Xin nghỉ bù → phần mềm không kiểm tra số ngày được nghỉ bù. ⚠ Hiện chưa có chỗ theo dõi quỹ nghỉ bù.
- **E15** Hai đơn trùng ngày được gửi cùng lúc (ví dụ nhân viên tự gửi và HCNS ghi thay) → chỉ một đơn được nhận. ⚠ Hiện việc kiểm tra trùng không khóa dữ liệu nên cả hai đơn có thể cùng được lưu.

*Khi duyệt và hủy*

- **E16** Người nghỉ chưa được khai cấp trên → đơn nằm trong mục Chờ tôi duyệt của Chủ tịch.
- **E17** Giám đốc từ chối đơn trưởng bộ phận đã xác nhận → người nghỉ và trưởng bộ phận đều được báo (R9).
- **E18** Người nghỉ muốn hủy đơn đã duyệt khi đã tới ngày nghỉ → không hủy được; cấp trên trực tiếp, Chủ tịch hoặc HCNS hủy thay và ghi lý do (R10).
- **E19** Đơn bị từ chối mà nhân viên vẫn nghỉ → khi HCNS lấy ngày nghỉ vào bảng lương, những ngày này được ghi nghỉ không lương với nhãn "Nghỉ không được đồng ý"; đơn còn chờ duyệt thì bảng lương để chờ và báo HCNS (R11).
- **E20** Người nghỉ đã nghỉ việc (quá ngày nghỉ việc) hoặc tài khoản bị khóa → đơn không còn hiện trong mục chờ duyệt và không ai thao tác được nữa.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người nghỉ | Gửi đơn của mình; xem đơn và quỹ phép của mình; hủy đơn theo R10 | `user_id` |
| Trưởng bộ phận (cấp trên trực tiếp) | Duyệt hoặc xác nhận, từ chối đơn đang chờ mình; ghi thay đơn cho người thuộc quyền (được tính là đã duyệt bước của mình); hủy đơn đã duyệt; xem đơn và quỹ phép của người thuộc quyền | `manager_of()` |
| Giám đốc | Duyệt hoặc từ chối đơn đợt dài ở bước Giám đốc; xem đơn và quỹ phép của nhân viên các công ty mình phụ trách | `director` |
| Chủ tịch | Duyệt, từ chối mọi đơn ở mọi bước; ghi thay cho bất kỳ ai; hủy đơn đã duyệt; xem tất cả; khai số phép còn | `chairman` |
| Hành chính nhân sự | Ghi thay đơn cho người các công ty mình phụ trách (đơn vẫn đi đủ tuyến duyệt); hủy đơn đã duyệt; xem đơn và bảng quỹ phép trong phạm vi phụ trách; khai số phép còn (nhân viên HCNS khai thì chờ Trưởng phòng HCNS duyệt) | `hr` · `hr_head` |
| Quản trị hệ thống | Không dùng chức năng này | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Trưởng bộ phận | Cấp trên trực tiếp của người nghỉ, khai báo ở mục Phòng ban & cấp trên | `manager_of()` |
| Đợt nghỉ | Đơn đang gửi cộng các đơn chờ duyệt hoặc đã duyệt nối liền trước, sau của cùng người | `leave_run()` |
| Ghi thay | HCNS, cấp trên hoặc Chủ tịch lập đơn nghỉ đứng tên nhân viên | `user_id` khác người lập |
| Ngày làm chính thức | Ngày sau ngày hết thử việc; không thử việc thì là ngày vào làm | `official_start()` |
| Số phép còn tại ngày chốt | Số phép năm HCNS khai tay cho người đã làm trước khi dùng phần mềm; từ ngày chốt phần mềm cộng tiếp mỗi tháng 1 ngày, chỉ có hiệu lực trong năm đó | `leave_open_date` · `leave_open_days` |
| Phòng ban dùng chung | Phòng ban phục vụ toàn tập đoàn, không thuộc riêng công ty nào (kế toán dùng chung, HCNS, pháp chế, kiểm soát nội bộ…) | `company_id = 0` |
| HCNS | Hành chính nhân sự | `hr` · `hr_head` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Hồ sơ nhân sự | Cung cấp ngày vào làm, ngày hết thử việc, ngày nghỉ việc và số phép còn tại ngày chốt để tính quỹ phép; cung cấp phòng ban và cấp trên trực tiếp để xác định người duyệt |
| Bảng lương | HCNS lấy ngày nghỉ đã duyệt để điền bảng chấm công; đơn chờ duyệt được để chờ, đơn bị từ chối tính nghỉ không lương |
| Phần mềm kế toán (Lương) | Lấy số ngày nghỉ đã duyệt theo tháng để điền ký hiệu nghỉ vào bảng chấm công |
| Nghỉ việc & bàn giao | Khi nhân viên nghỉ việc, đơn của họ không còn được xử lý |
| Đề nghị của tôi đang ở đâu, Việc chờ tôi duyệt, bản tin nhắc việc hằng ngày | Hiện đơn đang chờ ai và số đơn chờ từng người duyệt |
| Hiệu quả nhân sự, Hiệu suất | Lấy thời gian xử lý đơn của người duyệt và số lần đi muộn / về sớm |
