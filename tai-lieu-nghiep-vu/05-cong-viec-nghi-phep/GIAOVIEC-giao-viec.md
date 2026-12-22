# Giao việc `GIAOVIEC`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 08/12/2026, 11/12/2026, 14/12/2026, 19/12/2026 và 20/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần giao việc) · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Cấp trên giao cho cấp dưới những việc lẻ có hạn hoàn thành, ngoài kế hoạch đã đăng ký đầu tháng. Người nhận bấm nhận việc, cập nhật tiến độ, trao đổi và gửi tệp ngay trong việc, rồi báo xong; người giao xác nhận hoàn thành hoặc trả lại. Việc có thể có người phối hợp, được giao lại cho cấp dưới, xin gia hạn hoặc dừng khi không còn cần. Mọi việc giao cho người khác tự vào nhiệm vụ tháng của người làm để cấp trên chấm điểm cuối tháng.

**Yêu cầu kỹ thuật:** Mỗi tệp đính kèm tối đa 10 MB, mỗi việc tối đa 20 tệp. Ngày làm việc tính theo các thứ nghỉ hằng tuần do quản trị cấu hình (mặc định nghỉ Thứ Bảy và Chủ nhật). Danh sách hiển thị tối đa 500 việc mỗi lần xem. Chưa có số liệu về khối lượng việc.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người giao giao việc, chọn người phối hợp"] --> B["Người nhận nhận việc, cập nhật tiến độ"]
    B --> C["Người nhận báo xong, ghi kết quả"]
    C --> D{"Người giao xác nhận"}
    D -- "Trả lại" --> B
    D -- "Hoàn thành" --> E
    subgraph NV["Nhiệm vụ tháng"]
        E{"Cấp trên chấm điểm cuối tháng"}
    end
    E --> F(["Kết thúc"])
```

Người giao ghi tên việc, hạn, mức ưu tiên, người chịu trách nhiệm chính và người phối hợp (nếu có). Người nhận được báo ngay và bấm "Nhận việc"; quá 8 giờ chưa bấm thì phần mềm tự tính là đã nhận. Trong lúc làm, người nhận cập nhật tiến độ, trao đổi và đính kèm tệp; nếu cần thì xin gia hạn, đề nghị dừng việc hoặc giao lại một phần cho cấp dưới của mình. Khi xong, người nhận báo xong kèm kết quả. Người giao xác nhận hoàn thành (có thể chọn luôn mức đánh giá) hoặc trả lại để làm tiếp. Người giao cũng có thể tự xác nhận hoàn thành khi người nhận chưa báo xong, hoặc dừng, hủy việc bất cứ lúc nào trước khi hoàn thành.

Cuối tháng, việc đã giao hiện trong nhóm C ("Nhiệm vụ giao phát sinh trong tháng") của bản nhiệm vụ tháng của người chịu trách nhiệm chính và từng người phối hợp, để cấp trên trực tiếp chấm điểm (xem NVTHANG).

**Tuyến duyệt**

Giao việc chỉ có một bước xác nhận, do chính người giao thực hiện. Ngoài ra có hai đề nghị nhỏ từ người nhận, cũng do người giao trả lời:

| Đề nghị | Ai gửi | Ai trả lời | Mã |
|---|---|---|---|
| Báo xong | Người chịu trách nhiệm chính | Người giao: xác nhận hoặc trả lại | `report → confirm / return` |
| Xin gia hạn | Người chịu trách nhiệm chính | Người giao: đồng ý hoặc từ chối | `extend → ext_ok / ext_no` |
| Đề nghị dừng việc | Người chịu trách nhiệm chính | Người giao: đồng ý hoặc không đồng ý | `stop_ask → stop_ok / stop_no` |

- Chủ tịch làm được mọi thao tác của người giao trên mọi việc.
- Việc tự tạo cho mình không cần xác nhận: báo xong là hoàn thành.

## 2. Sơ đồ trạng thái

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

Ngoài các mũi tên trên: người giao xác nhận thẳng, dừng hoặc hủy được việc ở cả trạng thái Mới giao và Bị trả lại; dừng và hủy được cả việc đang chờ xác nhận. Việc Bị trả lại về Đang làm khi người nhận bấm nhận lại hoặc cập nhật tiến độ. Đổi người nhận đưa việc về Mới giao. Việc giao nhầm (chưa có tiến độ, chưa từng báo xong) có thể bị xóa hẳn thay vì hủy. Đề nghị gia hạn và đề nghị dừng không đổi trạng thái việc; chúng hiện như một yêu cầu đang chờ người giao trả lời.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Mới giao | Đã giao, người nhận chưa bấm Nhận việc | `open` |
| Đang làm | Người nhận đã nhận (tự bấm hoặc phần mềm tự tính sau 8 giờ) và đang thực hiện | `doing` |
| Báo xong – chờ xác nhận | Người nhận đã báo xong, chờ người giao xác nhận | `reported` |
| Bị trả lại | Người giao trả lại, người nhận cần làm tiếp | `returned` |
| Hoàn thành | Người giao đã xác nhận (hoặc người tự tạo việc đã báo xong) | `done` |
| Đã dừng – không cần nữa | Việc không còn cần thiết; phần đã làm vẫn được chấm trong nhiệm vụ tháng | `stopped` |
| Đã hủy | Việc bị hủy; không tính vào nhiệm vụ tháng | `cancelled` |

## 3. Input & Output

**Input** – thông tin nhập vào việc:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tên việc | Có | Tối đa 300 ký tự | `title` |
| Nội dung | Không | Tối đa 4.000 ký tự | `detail` |
| Người chịu trách nhiệm chính | Không | Bỏ trống là tự tạo việc cho mình. Chỉ chọn người trong phạm vi được giao việc (R1) | `assignee_id` |
| Người phối hợp | Không | Một hay nhiều người, trong phạm vi được chọn phối hợp (R2) | `coord_users` |
| Công ty của việc | Không | Công ty trong phạm vi người giao phụ trách. Bỏ trống thì lấy công ty của người nhận nếu họ chỉ thuộc một công ty. Chọn nhiều công ty (tối đa 30) thì mỗi công ty thành một việc riêng | `company_id` · `company_ids` |
| Hạn hoàn thành | Không | Ngày hợp lệ. Không có hạn thì không xin gia hạn được | `due_date` |
| Mức ưu tiên | Không | Cao, Trung bình (mặc định) hoặc Thấp | `priority` |
| Mốc từng tháng | Không | Chỉ với việc kéo dài nhiều tháng: tiến độ lũy kế cần đạt cuối mỗi tháng. Bỏ trống thì chia đều; mốc sau không thấp hơn mốc trước; tháng cuối luôn là 100% | `milestones` |
| Tiến độ | Không | Người nhận ghi từ 0 đến 99%; báo xong thì thành 100% | `progress` |
| Kết quả thực hiện | Khi báo xong | – | `result_note` |
| Hạn mới và lý do xin gia hạn | Khi xin gia hạn | Hạn mới sau hạn hiện tại và sau hôm nay (R8) | `ext_due` · `ext_reason` |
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
| Việc | Khi giao, khi giao lại | Thẻ Việc của tôi, Việc tôi giao, Việc của nhóm | `work_tasks` |
| Dòng nhiệm vụ tháng | Khi giao, khi thêm người phối hợp, và đầu mỗi tháng với việc còn dở | Nhóm C trong bản nhiệm vụ tháng của người chính và từng người phối hợp; dòng tháng cũ được ghi tiến độ lúc hết tháng và gợi ý mức tự đánh giá | `_link_task()` · `carry_tasks()` |
| Thông báo giao việc | Khi giao, đổi người nhận, thêm hoặc bỏ người phối hợp | Người nhận, người phối hợp; cấp trên trực tiếp của họ nếu khác người giao | `_notify()` · `_tell_manager()` |
| Thông báo trong quá trình làm | Khi nhận tự động, nhắc nhận việc, đổi hạn, trao đổi, thêm tệp, báo xong, xin gia hạn, đề nghị dừng | Bên còn lại (người giao hoặc người nhận), người phối hợp khi có trao đổi | `_notify()` |
| Thông báo kết thúc | Khi xác nhận, trả lại, dừng, hủy, xóa | Người nhận; người phối hợp khi dừng, hủy hoặc người giao xác nhận thẳng; người nhận việc con khi việc gốc bị dừng hoặc hủy | `_notify()` |
| Bản tin nhắc việc hằng ngày | Mỗi ngày | Người nhận: việc chưa nhận, đứng yên, quá hạn, đến hạn hôm nay hoặc ngày mai. Người giao: việc chờ xác nhận, xin gia hạn, đề nghị dừng, đứng yên, có nguy cơ trễ | `digest_lines()` |
| Bảng tổng hợp theo người nhận | Mỗi khi xem | Người giao và cấp trên: số việc đang giữ, quá hạn, đứng yên, tự động nhận, xin gia hạn, tỷ lệ xong đúng hạn 90 ngày gần nhất | `task_summary()` · `task_overview()` |
| Lịch sử | Mỗi thao tác, kể cả thao tác phần mềm tự làm | Ai làm, lúc nào, ghi chú | `log()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ giao việc cho người thuộc quyền quản lý của mình hoặc tự tạo việc cho mình. Chủ tịch giao được cho mọi người; Giám đốc giao được cho nhân viên các công ty mình phụ trách và người của phòng ban dùng chung đã được gán công ty đó; người khác giao được cho cấp dưới các cấp của mình.
- **R2** Người phối hợp do người giao chọn: Chủ tịch chọn được bất kỳ ai; Giám đốc chọn được người các công ty mình phụ trách và người của phòng ban dùng chung; người khác chọn được người thuộc quyền quản lý của mình.
- **R3** Chỉ người giao hoặc Chủ tịch được sửa việc, đổi hạn, đổi người nhận, xác nhận, trả lại, dừng, hủy và xóa việc.
- **R4** Quá 8 giờ kể từ lúc giao (không tính ngày nghỉ hằng tuần) mà người nhận chưa bấm Nhận việc, phần mềm tự tính là đã nhận và báo cho người nhận.
- **R5** Người giao chỉ nhắc nhận việc khi việc còn Mới giao, và hai lần nhắc cách nhau ít nhất 4 giờ.
- **R6** Báo xong phải ghi kết quả. Trả lại, từ chối gia hạn, đề nghị dừng, không đồng ý dừng và dừng việc phải ghi lý do.
- **R7** Người chịu trách nhiệm chính chỉ được báo xong khi mọi việc con mình đã giao lại đều đã hoàn thành, dừng hoặc hủy.
- **R8** Mỗi việc chỉ có một đề nghị gia hạn đang chờ. Hạn mới phải sau hạn hiện tại, sau hôm nay và không sau hạn của việc gốc. Khi người giao tự đổi hạn, đề nghị đang chờ hết hiệu lực.
- **R9** Việc chỉ được giao lại tối đa 2 lần (việc gốc → việc con → việc cháu), chỉ cho người thuộc quyền của người giao lại, với hạn không sau hạn của việc gốc. Người giao lại vẫn chịu trách nhiệm và được chấm điểm việc gốc.
- **R10** Mọi việc giao cho người khác tự có dòng trong nhóm C của nhiệm vụ tháng của người chịu trách nhiệm chính và từng người phối hợp. Việc kéo dài sang tháng sau thì mỗi tháng có một dòng riêng.
- **R11** Dừng việc giữ lại dòng nhiệm vụ tháng với tiến độ lúc dừng để cấp trên chấm phần đã làm. Hủy việc gỡ các dòng nhiệm vụ tháng chưa chấm. Cả hai đều áp dụng cho các việc con, việc cháu còn mở.
- **R12** Chỉ được xóa hẳn việc khi việc chưa có tiến độ, chưa từng báo xong và không có việc con; các trường hợp khác phải hủy để giữ lịch sử.
- **R13** Người phối hợp được xem, trao đổi, đính kèm tệp và giao lại cho cấp dưới của mình, nhưng không báo xong thay người chịu trách nhiệm chính.
- **R14** Khi bị trả lại, tiến độ của việc giảm về tối đa 90%.
- **R15** Mọi thao tác trên việc đều được ghi vào lịch sử, kể cả thao tác phần mềm tự làm.

**Edge case**

*Khi giao và đổi người*

- **E1** Giao cho người ngoài phạm vi, hoặc chọn người phối hợp ngoài phạm vi → phần mềm chặn và nêu tên những người không chọn được (R1, R2).
- **E2** Giao cùng một việc cho nhiều công ty → phần mềm tạo mỗi công ty một việc riêng, cùng tên, cùng hạn, theo dõi và chấm điểm riêng; tối đa 30 công ty một lần.
- **E3** Bản nhiệm vụ tháng hiện tại của người nhận đã chốt → dòng việc được ghi sang bản tháng sau để vẫn được chấm (R10).
- **E4** Đổi người nhận khi người chịu trách nhiệm chính đã giao lại việc con chưa xong → phần mềm chặn.
- **E5** Đổi người nhận → việc về Mới giao, tiến độ về 0, đếm lại 8 giờ tự nhận; đề nghị gia hạn đang chờ bị bỏ; người cũ được báo không phải làm nữa và dòng nhiệm vụ tháng chưa chấm của họ bị gỡ.
- **E6** Bỏ một người phối hợp đang có việc con giao lại chưa xong → phần mềm chặn.
- **E7** Người nhận nghỉ việc → việc đang giữ, việc phối hợp và việc đã giao đi được chuyển cho người nhận bàn giao trong quy trình nghỉ việc.

*Trong quá trình làm*

- **E8** Người nhận không cập nhật gì quá 2 ngày làm việc → việc được đánh dấu đứng yên; bản tin hằng ngày nhắc người nhận và báo người giao. Cập nhật ở việc con cũng tính là có cập nhật cho việc gốc.
- **E9** Việc ưu tiên Cao còn từ 2 ngày trở xuống tới hạn mà tiến độ dưới 50% → bản tin hằng ngày báo người giao.
- **E10** Xin gia hạn việc con sau hạn việc gốc → phần mềm chặn và hướng dẫn người giao lại xin gia hạn việc gốc trước (R8).
- **E11** Việc giao chiều thứ Sáu → thời điểm tự nhận được dời qua ngày nghỉ hằng tuần sang thứ Hai (R4). ⚠ Hiện phần mềm chưa có lịch nghỉ lễ nên ngày lễ vẫn được tính là ngày làm việc.
- **E12** Tệp quá 10 MB, quá 20 tệp hoặc sai loại → phần mềm chặn. Tệp bị đổi đuôi (ví dụ tệp chạy được đổi thành .pdf) cần bị từ chối theo nội dung. ⚠ Hiện phần mềm chỉ kiểm tra đuôi tệp.

*Khi kết thúc việc*

- **E13** Người giao xác nhận khi người nhận chưa báo xong → được, ngày hoàn thành là ngày xác nhận; đề nghị gia hạn, đề nghị dừng đang chờ bị bỏ; người nhận và người phối hợp được báo.
- **E14** Người giao chọn mức đánh giá khi xác nhận → mức này hiện như gợi ý "người giao đánh giá" trên dòng nhiệm vụ tháng; nếu người giao cũng là cấp trên trực tiếp chấm nhiệm vụ tháng của người đó thì phần mềm ghi luôn thành kết quả cấp trên chấm (với dòng chưa chấm).
- **E15** Người nhận đề nghị dừng → người giao đồng ý thì việc Đã dừng, không đồng ý thì phải ghi lý do và người nhận tiếp tục làm (R6).
- **E16** Hủy việc → lý do hủy nên được ghi như khi dừng. ⚠ Hiện phần mềm cho hủy mà không bắt buộc ghi lý do.
- **E17** Người giao bấm Xác nhận đúng lúc người nhận bấm Báo xong lại → chỉ một thao tác được tính. ⚠ Hiện phần mềm không khóa việc khi cập nhật nên thao tác sau có thể đưa việc đã hoàn thành trở lại Báo xong – chờ xác nhận.
- **E18** Xóa việc giao nhầm → việc, tệp đính kèm và dòng nhiệm vụ tháng chưa chấm bị xóa hẳn; người nhận được báo (R12).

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

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Người chịu trách nhiệm chính | Người được giao và phải báo xong việc | `assignee_id` |
| Người phối hợp | Người hỗ trợ người chính; việc cũng vào nhiệm vụ tháng và được chấm điểm | `work_task_parts` |
| Giao lại | Người nhận có cấp dưới chia việc thành việc con cho cấp dưới; người giao lại vẫn chịu trách nhiệm việc gốc | `delegate_task()` |
| Tự động nhận | Phần mềm tự chuyển việc sang Đang làm khi quá 8 giờ người nhận chưa bấm Nhận việc | `auto_accept()` |
| Việc đứng yên | Việc đang làm hoặc bị trả lại mà người nhận không cập nhật gì quá 2 ngày làm việc | `stalled` |
| Nguy cơ trễ | Việc ưu tiên Cao còn từ 2 ngày trở xuống tới hạn mà tiến độ dưới 50% | `at_risk` |
| Dừng việc | Kết thúc việc vì không còn cần thiết; phần đã làm vẫn được chấm | `stopped` |
| Mốc từng tháng | Tiến độ lũy kế cần đạt cuối mỗi tháng của việc kéo dài nhiều tháng, dùng để gợi ý mức đánh giá tháng | `milestones` |
| Phòng ban dùng chung | Phòng ban phục vụ toàn tập đoàn, không thuộc riêng công ty nào | `company_id = 0` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Nhiệm vụ tháng | Nhận việc được giao vào nhóm C để cấp trên chấm điểm cuối tháng; nhận mức đánh giá người giao chọn khi xác nhận; nhận tiến độ lúc hết tháng của việc còn dở |
| Phòng ban & cấp trên (Hồ sơ nhân sự) | Cung cấp cây phòng ban, cấp trên trực tiếp và công ty của từng người để xác định ai giao được cho ai, ai xem được việc của ai |
| Nghỉ việc & bàn giao | Chuyển việc đang giữ, việc phối hợp và việc đã giao của người nghỉ việc cho người nhận bàn giao |
| Bản tin nhắc việc hằng ngày, Việc chờ tôi duyệt, Trang đầu, Dashboard | Hiện số việc chờ nhận, chờ xác nhận, xin gia hạn, đề nghị dừng, quá hạn, đứng yên |
| Hiệu quả nhân sự, Hiệu suất | Lấy tỷ lệ việc được giao hoàn thành đúng hạn |
