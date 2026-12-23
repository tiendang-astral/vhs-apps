# Giao việc `GIAOVIEC`

> **Căn cứ:** Quy định Chủ tịch ngày 08/12/2026, 11/12/2026, 14/12/2026, 19/12/2026 và 20/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần giao việc) · **Cập nhật:** 22/12/2026

**Mô tả:** Cấp trên giao cho cấp dưới những việc lẻ có hạn hoàn thành, ngoài kế hoạch đã đăng ký đầu tháng. Người nhận bấm nhận việc, cập nhật tiến độ, trao đổi và gửi tệp ngay trong việc, rồi báo xong; người giao xác nhận hoàn thành hoặc trả lại. Việc có thể có người phối hợp, được giao lại cho cấp dưới, xin gia hạn hoặc dừng khi không còn cần. Mọi việc giao cho người khác tự vào nhiệm vụ tháng của người làm để cấp trên chấm điểm cuối tháng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người giao giao việc"] --> B["Người nhận nhận việc, cập nhật tiến độ"]
    B -. "Xin gia hạn" .-> G{"Người giao trả lời"}
    G -- "Đồng ý: đổi hạn / Từ chối" --> B
    B -. "Đề nghị dừng" .-> S{"Người giao trả lời"}
    S -- "Không đồng ý" --> B
    S -- "Đồng ý" --> X(["Đã dừng"])
    B --> C["Người nhận báo xong, ghi kết quả"]
    C --> D{"Người giao xác nhận"}
    D -- "Trả lại" --> B
    D -- "Xác nhận hoàn thành" --> E
    subgraph NV["Nhiệm vụ tháng"]
        E{"Cấp trên chấm điểm cuối tháng"}
    end
    E --> F(["Kết thúc"])
```

## 2. Sơ đồ trạng thái

### 2.1. Việc

```mermaid
stateDiagram-v2
    state "Mới giao" as open
    state "Đang làm" as doing
    state "Báo xong – chờ xác nhận" as reported
    state "Bị trả lại" as returned
    state "Hoàn thành" as done
    state "Đã dừng – không cần nữa" as stopped
    state "Đã hủy" as cancelled
    [*] --> open: Giao việc
    [*] --> doing: Tự tạo việc cho mình
    open --> doing: Nhận việc hoặc tự động nhận
    doing --> reported: Báo xong
    reported --> done: Xác nhận
    reported --> returned: Trả lại
    returned --> reported: Báo xong lại
    doing --> done: Người giao xác nhận thẳng
    doing --> stopped: Dừng
    doing --> cancelled: Hủy
    done --> [*]
    stopped --> [*]
    cancelled --> [*]
```

**Ghi chú**

- Xác nhận thẳng, dừng, hủy làm được cả ở Mới giao và Bị trả lại; dừng, hủy làm được cả ở Báo xong.
- Bị trả lại → Đang làm khi người nhận nhận lại hoặc cập nhật tiến độ.
- Đổi người nhận → về Mới giao.
- Việc giao nhầm có thể xóa hẳn (R12).
- Xin gia hạn, đề nghị dừng là đơn gắn vào việc, không đổi trạng thái việc (xem 2.2, 2.3).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Mới giao | Đã giao, người nhận chưa bấm Nhận việc | `open` | giao việc, đổi người nhận |
| Đang làm | Người nhận đã nhận (tự bấm hoặc phần mềm tự tính sau 8 giờ) và đang thực hiện | `doing` | `accept` · `progress` · `auto_accept()` |
| Báo xong – chờ xác nhận | Người nhận đã báo xong, chờ người giao xác nhận | `reported` | `report` |
| Bị trả lại | Người giao trả lại, người nhận cần làm tiếp | `returned` | `return` |
| Hoàn thành | Người giao đã xác nhận (hoặc người tự tạo việc đã báo xong) | `done` | `confirm` · `report` (việc tự tạo) |
| Đã dừng – không cần nữa | Việc không còn cần thiết; phần đã làm vẫn được chấm trong nhiệm vụ tháng | `stopped` | `stop` · `stop_ok` |
| Đã hủy | Việc bị hủy; không tính vào nhiệm vụ tháng | `cancelled` | `cancel` |

### 2.2. Đề nghị gia hạn

```mermaid
stateDiagram-v2
    state "Chờ trả lời" as wait
    state "Đồng ý" as ok
    state "Từ chối" as no
    state "Bị bỏ" as drop
    [*] --> wait: Người nhận xin gia hạn
    wait --> ok: Người giao đồng ý
    wait --> no: Người giao từ chối
    wait --> drop: Việc thay đổi trước khi trả lời
    ok --> [*]
    no --> [*]
    drop --> [*]
```

**Ghi chú**

- Chỉ xin được khi việc chưa kết thúc, có hạn, không phải việc tự tạo, và chưa có đề nghị gia hạn khác đang chờ.
- Bị bỏ khi: người giao tự đổi hạn, đổi người nhận, người nhận báo xong, người giao xác nhận hoàn thành, dừng hoặc hủy việc.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ trả lời | Đã gửi hạn mới và lý do, chờ người giao | `ext_due` có giá trị |
| Đồng ý | Hạn mới thay hạn cũ, cộng một lần gia hạn | `ext_ok` |
| Từ chối | Giữ hạn cũ, người giao ghi lý do | `ext_no` |
| Bị bỏ | Đơn hết hiệu lực, không cần trả lời | `ext_due` bị xóa |

### 2.3. Đề nghị dừng

```mermaid
stateDiagram-v2
    state "Chờ trả lời" as wait
    state "Đồng ý" as ok
    state "Không đồng ý" as no
    state "Bị bỏ" as drop
    [*] --> wait: Người nhận đề nghị dừng
    wait --> ok: Người giao đồng ý
    wait --> no: Người giao không đồng ý
    wait --> drop: Việc kết thúc trước khi trả lời
    ok --> [*]
    no --> [*]
    drop --> [*]
```

**Ghi chú**

- Chỉ người chịu trách nhiệm chính gửi, khi việc chưa kết thúc và chưa có đề nghị dừng khác đang chờ.
- Người giao trả lời được cả khi việc đang Báo xong – chờ xác nhận.
- Đồng ý thì việc chuyển Đã dừng; người giao không ghi lý do thì lấy lý do của người nhận.
- Bị bỏ khi: người giao xác nhận hoàn thành, tự dừng hoặc hủy việc.
- ⚠ Đổi người nhận chưa bỏ đề nghị dừng đang chờ: người mới "thừa hưởng" đề nghị của người cũ.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ trả lời | Đã gửi lý do, chờ người giao | `stop_req` có giá trị |
| Đồng ý | Việc chuyển Đã dừng | `stop_ok` |
| Không đồng ý | Người nhận làm tiếp, người giao ghi lý do | `stop_no` |
| Bị bỏ | Đơn hết hiệu lực, không cần trả lời | `stop_req` bị xóa |

## 3. Input & Output

**Input** – thông tin nhập vào việc:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tên việc | Có | Tối đa 300 ký tự | `title` |
| Nội dung | Không | Tối đa 4.000 ký tự | `detail` |
| Người chịu trách nhiệm chính | Không | Bỏ trống là tự tạo việc cho mình. Chỉ chọn người trong phạm vi được giao việc (R1) | `assignee_id` |
| Người phối hợp | Không | Một hay nhiều người, trong phạm vi được chọn phối hợp (R1) | `coord_users` |
| Công ty của việc | Không | Công ty trong phạm vi người giao phụ trách. Bỏ trống thì lấy công ty của người nhận nếu họ chỉ thuộc một công ty. Chọn nhiều công ty (tối đa 30) thì mỗi công ty thành một việc riêng | `company_id` · `company_ids` |
| Hạn hoàn thành | Không | Ngày hợp lệ. Không có hạn thì không xin gia hạn được | `due_date` |
| Mức ưu tiên | Không | Cao, Trung bình (mặc định) hoặc Thấp | `priority` |
| Mốc từng tháng | Không | Chỉ với việc kéo dài nhiều tháng: tiến độ lũy kế cần đạt cuối mỗi tháng. Bỏ trống thì chia đều; mốc sau không thấp hơn mốc trước; tháng cuối luôn là 100% | `milestones` |
| Tiến độ | Không | Người nhận ghi từ 0 đến 99%; báo xong thì thành 100% | `progress` |
| Kết quả thực hiện | Khi báo xong | – | `result_note` |
| Hạn mới và lý do xin gia hạn | Khi xin gia hạn | Hạn mới sau hạn hiện tại và sau hôm nay (R6) | `ext_due` · `ext_reason` |
| Mức đánh giá | Không | Người giao chọn một trong 5 mức khi xác nhận hoàn thành (xem NVTHANG) | `level_key` |
| Trao đổi | Khi gửi trao đổi | Tối đa 2.000 ký tự | `work_events` |
| Tệp đính kèm | Không | PDF, ảnh, Word, Excel, PowerPoint, CSV, TXT, ZIP hoặc RAR; mỗi tệp tối đa 10 MB; mỗi việc tối đa 20 tệp | `doc_files` |

**Theo loại** – điểm khác nhau giữa các loại việc:

| | Việc giao cho người khác | Việc tự tạo cho mình | Việc giao lại (việc con) |
|---|---|---|---|
| Mã loại | `assigner_id ≠ assignee_id` | `assigner_id = assignee_id` | `parent_id` |
| Trạng thái khi tạo | Mới giao | Đang làm | Mới giao |
| Báo xong | Chờ người giao xác nhận | Hoàn thành ngay | Chờ người giao lại xác nhận |
| Xin gia hạn | Được | Không | Được, nhưng không sau hạn của việc gốc |
| Vào nhiệm vụ tháng | Có, nhóm C của người chính và người phối hợp | Không | Có, nhóm C của người nhận việc con |
| Ràng buộc riêng | – | – | Hạn không sau hạn việc gốc; tối đa 2 lần giao lại; cùng công ty với việc gốc. Việc gốc tự nâng tiến độ theo bình quân các việc con, tối đa 95% |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Việc | Khi giao, khi giao lại | Thẻ Việc của tôi, Việc tôi giao, Việc của nhóm; mỗi lần xem hiện tối đa 500 việc | `work_tasks` |
| Dòng nhiệm vụ tháng | Khi giao, khi thêm người phối hợp, và đầu mỗi tháng với việc còn dở | Nhóm C trong bản nhiệm vụ tháng của người chính và từng người phối hợp; dòng tháng cũ được ghi tiến độ lúc hết tháng và gợi ý mức tự đánh giá | `_link_task()` · `carry_tasks()` |
| Thông báo giao việc | Khi giao, đổi người nhận, thêm hoặc bỏ người phối hợp | Người nhận, người phối hợp; cấp trên trực tiếp của họ nếu khác người giao | `_notify()` · `_tell_manager()` |
| Thông báo trong quá trình làm | Khi nhận tự động, nhắc nhận việc, đổi hạn, trao đổi, thêm tệp, báo xong, xin gia hạn, đề nghị dừng | Bên còn lại (người giao hoặc người nhận), người phối hợp khi có trao đổi | `_notify()` |
| Thông báo kết thúc | Khi xác nhận, trả lại, dừng, hủy, xóa | Người nhận; người phối hợp khi dừng, hủy hoặc người giao xác nhận thẳng; người nhận việc con khi việc gốc bị dừng hoặc hủy | `_notify()` |
| Bản tin nhắc việc hằng ngày | Mỗi ngày | Người nhận: việc chưa nhận, đứng yên, quá hạn, đến hạn hôm nay hoặc ngày mai. Người giao: việc chờ xác nhận, xin gia hạn, đề nghị dừng, đứng yên, có nguy cơ trễ | `digest_lines()` |
| Bảng tổng hợp theo người nhận | Mỗi khi xem | Người giao và cấp trên: số việc đang giữ, quá hạn, đứng yên, tự động nhận, xin gia hạn, tỷ lệ xong đúng hạn 90 ngày gần nhất | `task_summary()` · `task_overview()` |
| Lịch sử | Mỗi thao tác, kể cả thao tác phần mềm tự làm | Ai làm, lúc nào, ghi chú | `log()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Chỉ giao việc và chọn người phối hợp trong phạm vi sau. Ai cũng tự tạo được việc cho mình. Cấp dưới các cấp, phòng ban dùng chung: xem TOCHUC-R3, TOCHUC-R5.

  | Người giao | Giao việc cho | Chọn phối hợp |
  |---|---|---|
  | Chủ tịch | Mọi người | Mọi người |
  | Giám đốc | Nhân viên công ty mình phụ trách; người phòng ban dùng chung được gán công ty đó | Nhân viên công ty mình phụ trách; người phòng ban dùng chung |
  | Người khác | Cấp dưới các cấp | Cấp dưới các cấp |

- **R2** Quá 8 giờ kể từ lúc giao mà chưa bấm Nhận việc thì tự tính là đã nhận. Không tính ngày nghỉ hằng tuần (mặc định Thứ Bảy, Chủ nhật): giao chiều thứ Sáu thì thứ Hai mới tự nhận.
- **R3** Chỉ nhắc nhận việc khi việc còn Mới giao. Hai lần nhắc cách nhau ít nhất 4 giờ.
- **R4** Báo xong phải ghi kết quả. Trả lại, từ chối gia hạn, đề nghị dừng, không đồng ý dừng, dừng, hủy phải ghi lý do. ⚠ Hiện hủy chưa bắt buộc ghi lý do.
- **R5** Bị trả lại thì tiến độ còn tối đa 90%.
- **R6** Mỗi việc chỉ một đề nghị gia hạn đang chờ. Hạn mới phải sau hạn cũ và sau hôm nay. Việc con không gia hạn quá hạn việc gốc; muốn vậy phải gia hạn việc gốc trước.
- **R7** Đề nghị đang chờ bị bỏ khi:
  - Người giao tự đổi hạn, đổi người nhận, hoặc người nhận báo xong: bỏ đề nghị gia hạn.
  - Người giao xác nhận hoàn thành, dừng hoặc hủy việc: bỏ cả đề nghị gia hạn và đề nghị dừng.
- **R8** Giao lại tối đa 2 lần (việc gốc → con → cháu). Chỉ cho cấp dưới của mình, cùng công ty, hạn không quá hạn việc gốc. Người giao lại vẫn chịu trách nhiệm và được chấm việc gốc.
- **R9** Còn việc con chưa kết thúc thì:
  - Người chính không được báo xong.
  - Không được đổi người chính.
  - Không được bỏ người phối hợp đó.
- **R10** Việc giao cho người khác tự vào nhóm C nhiệm vụ tháng của người chính và từng người phối hợp. Việc kéo dài thì mỗi tháng chấm một lần.
- **R11** Dừng: phần đã làm vẫn được chấm trong nhiệm vụ tháng. Hủy: không chấm. Cả hai áp dụng luôn cho việc con, việc cháu.
- **R12** Chỉ xóa hẳn việc chưa có tiến độ, chưa báo xong, không có việc con. Còn lại phải hủy để giữ lịch sử.

**Edge case**

*Khi giao và đổi người*

- **E1** Giao một việc cho nhiều công ty → mỗi công ty một việc riêng, theo dõi và chấm riêng. Tối đa 30 công ty.
- **E2** Nhiệm vụ tháng này đã chốt → việc vào nhiệm vụ tháng sau.
- **E3** Đổi người nhận → việc về Mới giao, tiến độ về 0, tính lại 8 giờ tự nhận. Người cũ được báo và không bị chấm việc này.
- **E4** Người nhận nghỉ việc → mọi việc của họ chuyển cho người nhận bàn giao.

*Trong quá trình làm*

- **E5** Quá 2 ngày làm việc không cập nhật → việc đứng yên, nhắc người nhận và báo người giao. Cập nhật ở việc con cũng tính.
- **E6** Việc ưu tiên Cao còn ≤ 2 ngày mà tiến độ dưới 50% → báo người giao có nguy cơ trễ.
- **E7** Ngày lễ → phải tính là ngày nghỉ. ⚠ Hiện vẫn tính là ngày làm việc.
- **E8** Tệp giả dạng (đổi đuôi) → phải bị từ chối. ⚠ Hiện chưa phát hiện được.

*Khi kết thúc việc*

- **E9** Người giao xác nhận khi người nhận chưa báo xong → được. Ngày hoàn thành là ngày xác nhận.
- **E10** Người giao chọn mức đánh giá khi xác nhận → là gợi ý cho cấp trên chấm nhiệm vụ tháng. Nếu người giao chính là cấp trên đó thì thành luôn kết quả chấm.
- **E11** Người giao xác nhận đúng lúc người nhận báo xong lại → chỉ tính một thao tác. ⚠ Hiện việc đã Hoàn thành có thể bị đưa về Báo xong.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người giao | Giao việc theo R1; sửa, đổi hạn, đổi người nhận, chọn người phối hợp khi việc chưa kết thúc; nhắc nhận việc; trả lời đề nghị gia hạn, đề nghị dừng; xác nhận, trả lại, dừng, hủy, xóa; trao đổi, đính kèm và xóa mọi tệp của việc | `assigner_id` |
| Người chịu trách nhiệm chính | Nhận việc, cập nhật tiến độ, báo xong khi việc chưa kết thúc; xin gia hạn; đề nghị dừng; giao lại cho cấp dưới (nếu có cấp dưới); trao đổi, đính kèm tệp và xóa tệp mình tải lên | `assignee_id` |
| Người phối hợp | Xem việc, trao đổi, đính kèm tệp, giao lại cho cấp dưới; không báo xong | `work_task_parts` |
| Người liên quan ở việc gốc | Người giao, người chính và người phối hợp của việc gốc (và các tầng trên) xem được việc con, việc cháu | `parent_id` |
| Cấp trên các cấp của người nhận | Xem việc và bảng tổng hợp của người thuộc quyền | `chain()` |
| Giám đốc | Xem việc của nhân viên các công ty mình phụ trách; giao việc theo R1 | `director` |
| Chủ tịch | Xem mọi việc và làm được mọi thao tác của người giao | `chairman` |
| Quản trị hệ thống, tài khoản đã tắt chức năng Công việc | Không dùng chức năng này | `admin` · `work_off` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| ├ Giao việc | Giao việc, nhận việc, cập nhật tiến độ, báo xong, xác nhận, trả lại, dừng, hủy. Tab Việc của tôi, Việc tôi giao, Việc của nhóm, Tổng hợp |
| └ Việc của tôi | Tạo việc, giao việc; xem việc đang làm, việc phối hợp, việc chờ xác nhận, xin gia hạn, đề nghị dừng |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người giao | Bất kỳ vai trò nào trừ Quản trị hệ thống | Là cấp trên (trực tiếp hoặc các cấp) của người nhận | test.truongbp |
| Người chịu trách nhiệm chính | Bất kỳ vai trò nào trừ Quản trị hệ thống | Thuộc quyền người giao | test.nhanvien |
| Người phối hợp | Bất kỳ vai trò nào trừ Quản trị hệ thống | Thuộc quyền người giao | test.nhanvien2 |
| Người giao lại cho cấp dưới | Bất kỳ vai trò nào | Nhận việc từ cấp trên và có cấp dưới của mình | test.truongbp (nhận việc từ test.giamdoc) |
| Giám đốc | Giám đốc khối (màn hình phân quyền ghi "Giám đốc nhóm") | Được giao công ty VHS; giao được cho mọi nhân viên VHS | test.giamdoc |
| Chủ tịch | Chủ tịch | Làm được mọi thao tác của người giao trên mọi việc | test.chutich |
| Người ngoài phạm vi (thử chặn R1) | Bất kỳ | Không thuộc quyền người giao | test.ketoan (khác phòng với test.truongbp) |

**Kịch bản thử nhanh:**

1. Đăng nhập test.truongbp → Công việc & Nghỉ phép › Giao việc → giao một việc cho test.nhanvien, người phối hợp test.nhanvien2, hạn 3 ngày tới, ưu tiên Cao. Thử giao thêm một việc cho test.ketoan. Mong đợi: việc đầu ở Mới giao; việc thứ hai bị chặn (R1).
2. Đăng nhập test.nhanvien → Công việc & Nghỉ phép › Việc của tôi → mở việc → Nhận việc, ghi tiến độ 50%, xin gia hạn. test.truongbp mở việc từ Đề nghị › Việc chờ tôi duyệt → đồng ý gia hạn.
3. test.nhanvien báo xong, ghi kết quả. test.truongbp trả lại có lý do. Mong đợi: Bị trả lại, tiến độ còn tối đa 90% (R5). test.nhanvien báo xong lại → test.truongbp Xác nhận, chọn mức đánh giá. Mong đợi: Hoàn thành.
4. test.nhanvien và test.nhanvien2 mở Công việc & Nghỉ phép › Nhiệm vụ tháng. Mong đợi: việc hiện ở nhóm C của cả hai (R10).
5. Đăng nhập test.giamdoc → giao một việc cho test.truongbp. test.truongbp giao lại một phần cho test.nhanvien, rồi thử báo xong việc gốc khi việc con chưa xong. Mong đợi: bị chặn (R9).
