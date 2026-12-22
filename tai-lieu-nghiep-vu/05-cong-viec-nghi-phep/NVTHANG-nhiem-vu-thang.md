# Nhiệm vụ tháng `NVTHANG`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 19/12/2026 và 20/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần nhiệm vụ tháng) · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Đầu mỗi tháng, mỗi người đăng ký các nhiệm vụ của mình và gửi cấp trên trực tiếp duyệt. Cấp trên bổ sung nhiệm vụ, chọn mức ưu tiên và độ phức tạp rồi duyệt hoặc trả lại. Trong tháng, việc được giao tự vào bản nhiệm vụ; người đăng ký ghi tiến độ và tự đánh giá. Cuối tháng, cấp trên chấm từng nhiệm vụ và chốt; phần mềm tính kết quả tháng, xếp mức và áp dụng các khoản trừ do trễ hạn. Kết quả tháng là cơ sở cho Đánh giá cuối năm, Bảng xếp hạng và Hiệu suất.

**Yêu cầu kỹ thuật:** Các hạn đăng ký, duyệt, chốt và khoản trừ điểm áp dụng cho nhiệm vụ từ tháng 01/2027; các tháng trước vẫn đăng ký và chấm được nhưng không bị nhắc hay trừ điểm. Nhiệm vụ kéo dài nhiều tháng khai được tối đa 36 tháng. Chưa có số liệu về khối lượng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên đăng ký nhiệm vụ, gửi"] --> B{"Cấp trên trực tiếp duyệt"}
    B -- "Trả lại" --> A
    B -- "Duyệt" --> C["Nhân viên thực hiện, ghi tiến độ, tự đánh giá"]
    subgraph GV["Giao việc"]
        G["Người giao giao việc phát sinh"]
    end
    G --> C
    C --> D{"Cấp trên chấm và chốt"}
    D -- "Mở lại" --> E{"Cấp trên của người chấm duyệt kết quả mới"}
    D -- "Chốt" --> F["Nhân viên xem kết quả, phản hồi"]
    E --> F
    F --> H(["Kết thúc"])
```

Trước hết ngày 3 của tháng, nhân viên lập bản đăng ký gồm các hạng mục và nhiệm vụ, tự khai chỉ tiêu, mức ưu tiên, độ phức tạp, rồi gửi duyệt. Cấp trên trực tiếp có 3 ngày để xem: có thể bổ sung nhiệm vụ của cấp trên, phải chọn mức ưu tiên và độ phức tạp cho từng nhiệm vụ, rồi duyệt hoặc trả lại kèm lý do. Sau khi duyệt, việc được giao trong tháng tự hiện trong bản; nhân viên được đăng ký bổ sung nhiệm vụ mới nhưng phải chờ cấp trên chấp nhận.

Ngày cuối tháng là ngày chấm điểm: nhân viên tự đánh giá từng nhiệm vụ, cấp trên chọn mức cho từng nhiệm vụ rồi chốt trước hết ngày 5 tháng sau. Nhân viên xem kết quả, bấm "Tôi đã xem kết quả" và có thể ghi phản hồi. Nếu cần sửa kết quả đã chốt, cấp trên mở lại, chấm lại và chốt lại; kết quả mới chỉ được ghi nhận khi cấp trên của người chấm duyệt.

**Tuyến duyệt**

Người duyệt, chấm và chốt là cấp trên trực tiếp của người đăng ký, không vượt cấp:

| Người đăng ký | Người duyệt và chấm | Mã |
|---|---|---|
| Có cấp trên trực tiếp được khai báo | Cấp trên trực tiếp | `manager_of()` |
| Chưa khai cấp trên, thuộc công ty đã phân Giám đốc | Giám đốc của công ty đó; nhiều Giám đốc thì ai cũng duyệt được | `plan_approvers()` |
| Giám đốc, người của phòng ban dùng chung, hoặc công ty chưa có Giám đốc | Chủ tịch | `chairman` |
| Chủ tịch | Không cần duyệt; gửi là có hiệu lực; Chủ tịch tự chấm và chốt bản của mình | – |

- Chủ tịch và Giám đốc chỉ duyệt, chấm người mình quản lý trực tiếp, không chấm người cách mình từ hai cấp trở lên.
- Kết quả đánh giá lại sau khi mở lại một bản đã chốt cần cấp trên của người chấm duyệt. Người chấm là Chủ tịch thì không cần bước này.

**Mốc thời gian** – áp dụng từ tháng 01/2027:

| Mốc | Hạn | Khi trễ | Mã |
|---|---|---|---|
| Đăng ký | Hết ngày 3 của tháng (tính cả Thứ Bảy, Chủ nhật). Người vào làm trong tháng: 3 ngày kể từ ngày vào làm | Trừ 5% kết quả tháng của người đăng ký. Ngày 1 và ngày 3 nhắc người chưa gửi; ngày 4 báo cấp trên danh sách người chưa đăng ký | `REG_DEADLINE_DAY` · `REG_PENALTY` |
| Duyệt | 3 ngày kể từ ngày nhân viên gửi | Trừ 5% kết quả tháng đó của cấp trên | `APPROVE_DAYS` |
| Ngày chấm | Ngày cuối tháng | Nhắc người chưa tự đánh giá đủ và nhắc cấp trên số bản chờ chấm | `month_last()` |
| Chốt | Hết ngày 5 tháng sau | Trừ 5% kết quả tháng đó của cấp trên | `GRADE_DEADLINE_DAY` · `LATE_PENALTY` |

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ duyệt" as submitted
    state "Bị trả lại" as rejected
    state "Đang thực hiện" as approved
    state "Đã chốt đánh giá" as closed
    state "Kết quả mở lại – chờ cấp trên duyệt" as review
    [*] --> draft: Lập
    draft --> submitted: Gửi
    submitted --> draft: Rút lại
    submitted --> approved: Duyệt
    submitted --> rejected: Trả lại
    rejected --> submitted: Gửi lại
    approved --> closed: Chốt
    closed --> approved: Mở lại
    approved --> review: Chốt lại sau mở lại
    review --> closed: Duyệt hoặc không duyệt
    closed --> [*]
```

Người chưa lập bản cho tháng hiện là "Chưa đăng ký". Bản của Chủ tịch, hoặc của người không tìm được người duyệt, chuyển thẳng từ Nháp sang Đang thực hiện khi gửi. Việc được giao có thể tự tạo bản Nháp cho người nhận nếu họ chưa lập bản tháng đó. Khi cấp trên của người chấm không duyệt kết quả mới, bản trở về Đã chốt đánh giá với kết quả cũ.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | Người đăng ký đang soạn, chưa gửi | `draft` |
| Chờ duyệt | Đã gửi, chờ cấp trên trực tiếp duyệt | `submitted` |
| Bị trả lại | Cấp trên trả lại kèm lý do; người đăng ký sửa rồi gửi lại | `rejected` |
| Đang thực hiện | Đã duyệt; người đăng ký thực hiện, tự đánh giá; cấp trên chấm | `approved` |
| Đã chốt đánh giá | Cấp trên đã chốt; kết quả tháng được ghi nhận | `closed` |
| Kết quả mở lại – chờ cấp trên duyệt | Cấp trên đã mở lại và chấm lại; chờ cấp trên của người chấm duyệt kết quả mới | `review` |

## 3. Input & Output

**Input** – thông tin nhập vào bản nhiệm vụ tháng. Mỗi bản gồm các hạng mục, mỗi hạng mục gồm các nhiệm vụ; mỗi nhiệm vụ có hai cột song song, cột cá nhân do người đăng ký ghi và cột cấp trên do cấp trên ghi:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tháng | Có | Mỗi người một bản cho mỗi tháng | `month` |
| Hạng mục | Không | Tên tối đa 200 ký tự; thuộc nhóm A, B hoặc C (bảng Theo loại) | `work_sections` |
| Trọng số hạng mục | Không | Từ 0 đến 100; có ô cá nhân và ô cấp trên. Chỉ trọng số cấp trên được dùng để tính kết quả | `weight_self` · `weight_mgr` |
| Nội dung nhiệm vụ | Có | Tối đa 1.000 ký tự; dòng để trống bị bỏ qua | `description` |
| Ngày bắt đầu, ngày kết thúc | Không | Ngày kết thúc sau tháng đang đăng ký thì là nhiệm vụ nhiều tháng | `start_date` · `end_date` |
| Kết quả mong đợi | Không | Tối đa 1.000 ký tự | `expected` |
| Mốc từng tháng | Không | Chỉ với nhiệm vụ nhiều tháng: tiến độ lũy kế cần đạt cuối mỗi tháng; bỏ trống thì chia đều, tháng cuối là 100% | `milestones` |
| Chỉ tiêu | Không | Tối đa 200 ký tự; ô cá nhân và ô cấp trên | `self_target` · `mgr_target` |
| Mức ưu tiên | Ô cấp trên bắt buộc khi duyệt | Cao, Trung bình hoặc Thấp; ô cá nhân và ô cấp trên | `self_priority` · `mgr_priority` |
| Độ phức tạp | Ô cấp trên bắt buộc khi duyệt | Phức tạp, Bình thường hoặc Đơn giản; ô cá nhân và ô cấp trên | `self_complexity` · `mgr_complexity` |
| Tiến độ lũy kế | Không | Từ 0 đến 100%, cho nhiệm vụ nhiều tháng tự đăng ký; việc được giao lấy theo tiến độ của việc | `month_progress` |
| Tự đánh giá kết quả | Không | Từ 0 đến 150%, chỉ ghi sau khi bản được duyệt | `self_result` |
| Ghi chú cá nhân | Không | Tối đa 1.000 ký tự | `note` |
| Kết quả cấp trên chấm | Khi chốt | Cấp trên chọn một trong 5 mức (bảng Mức đánh giá) và phần mềm ghi giá trị đại diện của mức; phần mềm vẫn nhận số từ 0 đến 150% | `mgr_result` |
| Nhận xét của cấp trên | Không | Tối đa 1.000 ký tự | `mgr_note` |
| Lý do | Khi trả lại, mở lại, không duyệt kết quả sau mở lại, không chấp nhận đăng ký bổ sung | – | `note` |
| Phản hồi kết quả | Không | Người được đánh giá ghi sau khi bản đã chốt; tối đa 2.000 ký tự | `feedback` |

**Theo loại** – điểm khác nhau giữa ba nhóm nhiệm vụ:

| | Nhóm A – Nhiệm vụ nhân viên đăng ký | Nhóm B – Nhiệm vụ cấp trên bổ sung | Nhóm C – Nhiệm vụ giao phát sinh trong tháng |
|---|---|---|---|
| Mã nhóm | `A` | `B` | `C` |
| Ai thêm | Người đăng ký, khi bản ở Nháp hoặc Bị trả lại; cấp trên sửa được đến trước khi chốt | Chỉ cấp trên, trước khi duyệt; khóa sau khi duyệt | Phần mềm tự thêm từ việc được giao; không ai thêm tay |
| Thêm sau khi duyệt | Người đăng ký thêm được, gọi là Đăng ký bổ sung, chờ cấp trên chấp nhận | Không | Tự thêm khi có việc mới được giao |
| Ưu tiên và độ phức tạp khi duyệt | Cấp trên phải chọn đủ | Cấp trên phải chọn đủ | Ưu tiên lấy theo việc giao; độ phức tạp bỏ trống tính Bình thường |
| Sang tháng sau | Nhiệm vụ nhiều tháng chưa đạt 100% tự chuyển sang bản tháng sau | Như nhóm A | Việc còn dở tự có dòng trong bản tháng sau |
| Gợi ý khi chấm | Mức theo tiến độ so với mốc của tháng (nếu là nhiệm vụ nhiều tháng) | Như nhóm A | Tình trạng việc, số ngày trễ hạn và mức người giao đánh giá khi xác nhận |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Bản nhiệm vụ tháng | Khi lập, hoặc khi phần mềm thêm việc được giao, nhiệm vụ chuyển tiếp | Màn Nhiệm vụ tháng của người đăng ký; màn Nhóm và Chấm điểm của cấp trên | `work_plans` |
| Kết quả tháng | Tạm tính mỗi khi xem; ghi nhận khi chốt | Trên bản nhiệm vụ, kèm mức xếp loại và lời giải thích các quy tắc khống chế, khoản trừ đã áp dụng | `score` · `plan_score_detail()` |
| Khoản trừ do trễ hạn | Khi gửi đăng ký sau hạn; khi phần mềm rà soát hằng ngày thấy cấp trên chậm duyệt, chậm chốt | Trừ vào kết quả tháng. Cấp trên bị trừ được báo, kèm báo Giám đốc khối và Chủ tịch; người đăng ký muộn thấy khoản trừ ghi trên bản của mình | `reg_late` · `work_grade_late` |
| Thông báo duyệt | Khi gửi, duyệt, trả lại, đăng ký bổ sung, chấp nhận hoặc không chấp nhận bổ sung, cấp trên cập nhật bản | Cấp trên trực tiếp hoặc người đăng ký | `_notify()` |
| Thông báo kết quả | Khi chốt, mở lại, trình duyệt và duyệt kết quả sau mở lại, khi nhân viên phản hồi | Người được đánh giá, cấp trên trực tiếp, cấp trên của người chấm | `_notify()` |
| Nhắc hạn | Ngày 1, 3, 4 của tháng và ngày cuối tháng | Người chưa đăng ký, chưa tự đánh giá; cấp trên có bản chờ chấm | `reg_remind()` · `grade_day_remind()` |
| Cảnh báo Không đạt hai tháng liền | Khi chốt mà tháng này và tháng trước đều dưới 50% | Người đó, cấp trên trực tiếp, người chốt, Trưởng phòng HCNS | `low_streak()` |
| Số liệu cho báo cáo | Mỗi khi xem | Đánh giá cuối năm, Bảng xếp hạng năm và quý, Hiệu suất, Điều hành nhân sự | `year_review()` · `ranking()` · `performance()` · `stats()` |
| Lịch sử | Mỗi thao tác, kể cả thao tác phần mềm tự làm | Ai làm, lúc nào, ghi chú | `log()` |

**Mức đánh giá** – năm mức dùng cho từng nhiệm vụ và cho kết quả tháng. Cấp trên chấm bằng cách chọn mức, không nhập con số; mỗi mức có một giá trị đại diện để tính bình quân:

| Mức | Khoảng kết quả | Giá trị đại diện | Mã |
|---|---|---|---|
| Hoàn thành | Từ 100% | 100% | `done` |
| Hoàn thành nhưng cần cố gắng hơn | 90% đến dưới 100% | 95% | `near` |
| Chưa hoàn thành, cần nỗ lực hơn | 70% đến dưới 90% | 80% | `effort` |
| Chưa đạt, cần cải thiện rõ rệt | 50% đến dưới 70% | 60% | `review` |
| Không đạt | Dưới 50% | 25% | `fail` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

*Đăng ký và duyệt*

- **R1** Mỗi người có một bản nhiệm vụ cho mỗi tháng.
- **R2** Chỉ cấp trên trực tiếp được duyệt, trả lại, chấm, chốt và mở lại bản của một người; người đăng ký không tự duyệt hay tự chấm, trừ Chủ tịch với bản của chính mình.
- **R3** Người đăng ký chỉ sửa nội dung kế hoạch khi bản ở Nháp hoặc Bị trả lại. Sau khi duyệt, người đăng ký chỉ ghi tiến độ, tự đánh giá và thêm nhiệm vụ đăng ký bổ sung.
- **R4** Phần mềm chỉ ghi những ô người lưu được phép sửa ở trạng thái hiện tại; các ô khác giữ nguyên.
- **R5** Nhóm B chỉ cấp trên thêm và sửa, và bị khóa sau khi duyệt. Nhóm C chỉ đến từ việc được giao, không ai thêm tay.
- **R6** Trước khi duyệt, cấp trên phải tự chọn mức ưu tiên và độ phức tạp cho mọi nhiệm vụ nhóm A và B; phần mềm không lấy theo ô người đăng ký khai.
- **R7** Trả lại, mở lại, không duyệt kết quả sau mở lại và không chấp nhận đăng ký bổ sung đều phải ghi lý do.
- **R8** Nhiệm vụ đăng ký bổ sung chỉ được tính vào kết quả tháng khi cấp trên chấp nhận; để chấp nhận, cấp trên phải chọn mức ưu tiên và độ phức tạp cho nhiệm vụ đó.

*Chấm và tính kết quả*

- **R9** Chỉ chốt được khi mọi nhiệm vụ được tính đã có kết quả cấp trên chấm và không còn nhiệm vụ đăng ký bổ sung nào đang chờ.
- **R10** Kết quả tháng là bình quân kết quả cấp trên chấm, tính theo sức nặng của từng nhiệm vụ. Sức nặng bằng hệ số ưu tiên (Cao 3, Trung bình 2, Thấp 1) nhân hệ số độ phức tạp (Phức tạp 1,5; Bình thường 1; Đơn giản 0,75), lấy theo ô cấp trên, ô cấp trên trống thì lấy ô cá nhân. Nếu cấp trên khai trọng số hạng mục, phần mềm chia theo trọng số hạng mục trước rồi mới chia theo sức nặng trong từng hạng mục.
- **R11** Có nhiệm vụ ưu tiên Cao bị Không đạt thì kết quả tháng cao nhất là mức Chưa hoàn thành, cần nỗ lực hơn. Từ một nửa sức nặng trở lên bị Không đạt thì kết quả tháng là Không đạt.
- **R12** Kết quả sau khi mở lại một bản đã chốt chỉ được ghi nhận khi cấp trên của người chấm duyệt; không duyệt thì giữ nguyên kết quả cũ.
- **R13** Không đạt (dưới 50%) hai tháng liền thì phần mềm cảnh báo nguy cơ bị cho nghỉ việc.

*Hạn và khoản trừ (từ tháng 01/2027)*

- **R14** Người đăng ký gửi lần đầu sau hạn đăng ký bị trừ 5% kết quả tháng đó. Chủ tịch không bị trừ.
- **R15** Cấp trên chậm duyệt (quá 3 ngày kể từ ngày nhân viên gửi) hoặc chậm chốt (quá ngày 5 tháng sau) bị trừ 5% kết quả tháng đó của chính mình. Mỗi tháng chỉ trừ một lần, dù chậm với bao nhiêu nhân viên và dù chậm cả hai việc. Chủ tịch không bị trừ.
- **R16** Tháng không đăng ký (người đã vào làm, không phải Chủ tịch) được tính 0 điểm khi đánh giá cuối năm và xếp hạng.

*Chung*

- **R17** Nhiệm vụ tự đăng ký kéo dài nhiều tháng, chưa đạt 100%, tự chuyển sang bản tháng sau; dòng chuyển tiếp không xóa được, muốn dừng thì cấp trên sửa ngày kết thúc.
- **R18** Mọi thao tác trên bản nhiệm vụ đều được ghi vào lịch sử.

**Edge case**

*Khi đăng ký và duyệt*

- **E1** Gửi bản chưa có nhiệm vụ nào → phần mềm chặn.
- **E2** Nhân viên muốn sửa bản đang chờ duyệt → rút lại về Nháp, sửa rồi gửi lại (R3).
- **E3** Cấp trên duyệt khi còn nhiệm vụ chưa chọn ưu tiên hoặc độ phức tạp → phần mềm chặn và cho biết còn bao nhiêu nhiệm vụ thiếu (R6).
- **E4** Người vào làm giữa tháng → hạn đăng ký là 3 ngày kể từ ngày vào làm; người vào làm sau tháng đó không bị nhắc và không bị tính 0 điểm cho tháng đó (R14, R16).
- **E5** Người chưa được khai cấp trên → bản đến Giám đốc công ty hoặc Chủ tịch theo bảng Tuyến duyệt.
- **E6** Công ty có nhiều Giám đốc cùng được giao và nhân viên chưa khai cấp trên → Giám đốc nào cũng duyệt, chấm được. ⚠ Hiện khi bản bị chậm duyệt hoặc chậm chốt, tất cả các Giám đốc này đều bị trừ 5%, kể cả người không phụ trách trực tiếp (R15).
- **E7** Nhân viên và cấp trên cùng mở và lưu một bản → mỗi người chỉ ghi phần của mình. ⚠ Hiện người lưu sau gửi lên toàn bộ danh sách nhiệm vụ đã mở trước đó, nên nhiệm vụ người kia vừa thêm (kể cả đăng ký bổ sung) có thể bị xóa mà không báo.
- **E8** Đổi cấp trên trực tiếp giữa tháng → người duyệt, chấm là cấp trên tại thời điểm thao tác; bản đang chờ chuyển sang cấp trên mới.

*Khi chấm và chốt*

- **E9** Chốt khi còn nhiệm vụ chưa chấm hoặc còn đăng ký bổ sung đang chờ → phần mềm chặn và cho biết còn bao nhiêu (R9).
- **E10** Nhân viên tự đánh giá đủ mọi nhiệm vụ → phần mềm ghi lịch sử; cấp trên được nhắc theo ngày chấm (ngày cuối tháng), không nhắc từng lần.
- **E11** Việc được giao bị hủy → dòng chưa chấm bị gỡ khỏi bản. Việc bị dừng → dòng được giữ với tiến độ lúc dừng để chấm phần đã làm (GIAOVIEC-R11).
- **E12** Việc được giao khi bản tháng hiện tại đã chốt → việc được ghi vào bản tháng sau (GIAOVIEC-E3).
- **E13** Việc được giao còn dở khi sang tháng mới → dòng tháng cũ được ghi tiến độ lúc hết tháng và gợi ý mức tự đánh giá theo mốc của tháng đó; bản tháng mới có dòng mới ghi rõ "chuyển tiếp" và số ngày trễ hạn nếu có.
- **E14** Cấp trên mở lại bản đã chốt → bản về Đang thực hiện, kết quả, xác nhận đã xem và phản hồi cũ được cất lại. Nếu cấp trên của người chấm không duyệt kết quả mới, toàn bộ kết quả cũ được khôi phục (R12).
- **E15** Bản của chính cấp trên đã chốt khi phần mềm phát hiện họ chậm duyệt, chậm chốt → khoản trừ 5% được trừ ngay vào kết quả đã chốt (R15).
- **E16** Bản của tháng trước 01/2027 → không nhắc hạn và không trừ điểm, nhưng vẫn chấm và chốt được.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người đăng ký | Lập, sửa, gửi bản của mình khi ở Nháp hoặc Bị trả lại; rút lại khi đang chờ duyệt; sau khi duyệt: ghi tiến độ, tự đánh giá, đăng ký bổ sung; sau khi chốt: xác nhận đã xem và phản hồi | `user_id` |
| Cấp trên trực tiếp | Sửa nội dung, thêm nhóm B (trước khi duyệt), ghi các ô cấp trên, duyệt hoặc trả lại, chấp nhận hoặc không chấp nhận đăng ký bổ sung, chấm, chốt, mở lại bản của người mình quản lý trực tiếp | `plan_approvers()` |
| Cấp trên của người chấm | Duyệt hoặc không duyệt kết quả đánh giá lại sau mở lại | `review_approvers()` |
| Cấp trên các cấp, Giám đốc | Xem bản nhiệm vụ của người thuộc quyền (Giám đốc: nhân viên các công ty mình phụ trách); không duyệt, chấm nếu không phải cấp trên trực tiếp | `can_view()` |
| Chủ tịch | Xem tất cả; duyệt, chấm người mình quản lý trực tiếp; bản của chính mình không cần duyệt và tự chốt | `chairman` |
| Quản trị hệ thống, tài khoản đã tắt chức năng Công việc | Không dùng chức năng này | `admin` · `work_off` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Cấp trên trực tiếp | Người được chỉ định riêng cho nhân viên; nếu không có thì là trưởng phòng của nhân viên, rồi trưởng phòng cấp trên | `manager_of()` |
| Hạng mục | Nhóm các nhiệm vụ cùng chủ đề trong bản đăng ký | `work_sections` |
| Sức nặng | Hệ số ưu tiên nhân hệ số độ phức tạp của một nhiệm vụ, dùng để tính bình quân | `item_weight()` |
| Đăng ký bổ sung | Nhiệm vụ người đăng ký thêm vào nhóm A sau khi bản đã duyệt; chờ cấp trên chấp nhận | `extra_status` |
| Nhiệm vụ nhiều tháng | Nhiệm vụ có ngày kết thúc ở tháng sau; mỗi tháng có một dòng và được chấm phần làm được trong tháng | `milestones` · `carried_from` |
| Mở lại | Cấp trên đưa bản đã chốt về Đang thực hiện để chấm lại | `reopen` |
| Ngày chấm | Ngày cuối cùng của tháng | `month_last()` |
| Phòng ban dùng chung | Phòng ban phục vụ toàn tập đoàn, không thuộc riêng công ty nào | `company_id = 0` |
| HCNS | Hành chính nhân sự | `hr` · `hr_head` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Giao việc | Đưa việc được giao vào nhóm C; cung cấp tiến độ, hạn, số ngày trễ và mức người giao đánh giá để cấp trên chấm |
| Phòng ban & cấp trên (Hồ sơ nhân sự) | Xác định cấp trên trực tiếp, Giám đốc công ty và ngày vào làm của từng người |
| Đánh giá cuối năm | Lấy kết quả các tháng đã chốt để tính mức cả năm (cần từ 6 tháng có kết quả; từ 3 tháng Không đạt thì không vượt mức Chưa đạt); Giám đốc và Chủ tịch ghi thêm xếp loại cuối năm |
| Bảng xếp hạng | Xếp hạng công khai theo năm (cần từ 6 tháng có kết quả) và theo quý (cần từ 2 tháng), toàn tập đoàn và trong từng công ty |
| Hiệu suất, Điều hành nhân sự, Hiệu quả nhân sự | Lấy kết quả tháng để thống kê theo người, phòng ban, công ty |
| Bản tin nhắc việc hằng ngày, Việc chờ tôi duyệt | Hiện số bản chờ duyệt, chờ chấm, đăng ký bổ sung chờ chấp nhận, kết quả mở lại chờ duyệt |
