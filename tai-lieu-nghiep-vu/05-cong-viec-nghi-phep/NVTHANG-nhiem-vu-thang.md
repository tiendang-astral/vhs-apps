# Nhiệm vụ tháng `NVTHANG`

> **Căn cứ:** Quy định Chủ tịch ngày 19/12/2026 và 20/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần nhiệm vụ tháng) · **Cập nhật:** 22/12/2026

**Mô tả:** Đầu mỗi tháng, mỗi người đăng ký các nhiệm vụ của mình và gửi cấp trên trực tiếp duyệt. Cấp trên bổ sung nhiệm vụ, chọn mức ưu tiên và độ phức tạp rồi duyệt hoặc trả lại. Trong tháng, việc được giao tự vào bản nhiệm vụ; người đăng ký ghi tiến độ và tự đánh giá. Cuối tháng, cấp trên chấm từng nhiệm vụ và chốt; phần mềm tính kết quả tháng, xếp mức và áp dụng các khoản trừ do trễ hạn. Kết quả tháng là cơ sở cho Đánh giá cuối năm, Bảng xếp hạng và Hiệu suất.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên đăng ký nhiệm vụ, gửi"] --> B{"Cấp trên trực tiếp"}
    B -- "Trả lại" --> A
    B -- "Duyệt" --> C["Nhân viên thực hiện, ghi tiến độ, tự đánh giá"]
    subgraph GV["Giao việc"]
        G["Người giao giao việc phát sinh"]
    end
    G --> C
    C -. "Đăng ký bổ sung" .-> S{"Cấp trên trực tiếp"}
    S -- "Chấp nhận / Không chấp nhận" --> C
    C --> D["Cấp trên chấm từng nhiệm vụ, chốt"]
    D --> F["Nhân viên xem kết quả, phản hồi"]
    F -. "Cấp trên mở lại, chấm lại" .-> E{"Cấp trên của người chấm"}
    E -- "Duyệt: ghi kết quả mới / Không duyệt: giữ kết quả cũ" --> F
    F --> H(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Người đăng ký có cấp trên trực tiếp được khai báo | Cấp trên trực tiếp duyệt, chấm, chốt | `manager_of()` |
| Chưa khai cấp trên, thuộc công ty đã phân Giám đốc | Giám đốc của công ty đó; nhiều Giám đốc thì ai cũng duyệt được | `plan_approvers()` |
| Giám đốc, người của phòng ban dùng chung (phục vụ toàn tập đoàn), hoặc công ty chưa có Giám đốc | Chủ tịch | `chairman` |
| Chủ tịch | Không cần duyệt; gửi là có hiệu lực; Chủ tịch tự chấm và chốt bản của mình | – |

## 2. Sơ đồ trạng thái

### 2.1. Bản nhiệm vụ tháng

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

**Ghi chú**

- Người chưa lập bản cho tháng hiện là "Chưa đăng ký".
- Bản của Chủ tịch, hoặc của người không tìm được người duyệt, chuyển thẳng từ Nháp sang Đang thực hiện khi gửi.
- Việc được giao, nhiệm vụ chuyển tiếp tự tạo bản Nháp cho người đó nếu họ chưa lập bản tháng đó.
- Cấp trên của người chấm không duyệt kết quả mới → bản về Đã chốt đánh giá với kết quả cũ (R8).
- Đăng ký bổ sung là đơn gắn vào bản, không đổi trạng thái bản (xem 2.2).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | Người đăng ký đang soạn, chưa gửi | `draft` | `save_plan()` · `recall` · `_link_task()` · `carry_items()` |
| Chờ duyệt | Đã gửi, chờ cấp trên trực tiếp duyệt | `submitted` | `submit` |
| Bị trả lại | Cấp trên trả lại kèm lý do; người đăng ký sửa rồi gửi lại | `rejected` | `reject` |
| Đang thực hiện | Đã duyệt; người đăng ký thực hiện, tự đánh giá; cấp trên chấm | `approved` | `approve` · `submit` (không cần duyệt) · `reopen` |
| Đã chốt đánh giá | Cấp trên đã chốt; kết quả tháng được ghi nhận | `closed` | `close` · `review_ok` · `review_no` |
| Kết quả mở lại – chờ cấp trên duyệt | Cấp trên đã mở lại và chấm lại; chờ cấp trên của người chấm duyệt kết quả mới | `review` | `close` (bản đã từng mở lại) |

### 2.2. Đăng ký bổ sung

```mermaid
stateDiagram-v2
    state "Chờ chấp nhận" as wait
    state "Đã chấp nhận" as ok
    state "Không chấp nhận" as no
    state "Bị bỏ" as drop
    [*] --> wait: Người đăng ký thêm nhiệm vụ sau khi bản đã duyệt
    wait --> ok: Cấp trên chấp nhận
    wait --> no: Cấp trên không chấp nhận
    wait --> drop: Dòng bị xóa trước khi trả lời
    ok --> [*]
    no --> [*]
    drop --> [*]
```

**Ghi chú**

- Chỉ người đăng ký gửi, khi bản đang ở Đang thực hiện. Mỗi nhiệm vụ thêm vào nhóm A là một đơn.
- Chấp nhận phải chọn ưu tiên và độ phức tạp (R3). Không chấp nhận phải ghi lý do.
- Còn đơn chờ chấp nhận thì bản không chốt được (R5).
- Bị bỏ khi người đăng ký hoặc cấp trên xóa dòng đó trước khi chấp nhận.
- Dòng Không chấp nhận vẫn nằm trên bản nhưng không tính vào kết quả tháng.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ chấp nhận | Nhiệm vụ mới, chưa tính vào kết quả tháng | `extra_status = pending` |
| Đã chấp nhận | Được tính vào kết quả tháng như nhiệm vụ nhóm A | `extra_status = ok` |
| Không chấp nhận | Không tính vào kết quả tháng, cấp trên ghi lý do | `extra_status = rejected` |
| Bị bỏ | Dòng bị xóa, đơn không còn | dòng `work_items` bị xóa |

## 3. Input & Output

**Input** – thông tin nhập vào bản nhiệm vụ tháng. Mỗi bản gồm các hạng mục, mỗi hạng mục gồm các nhiệm vụ; mỗi nhiệm vụ có hai cột song song, cột cá nhân do người đăng ký ghi và cột cấp trên do cấp trên ghi:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tháng | Có | Mỗi người một bản cho mỗi tháng | `month` |
| Hạng mục | Không | Tên tối đa 200 ký tự; thuộc nhóm A, B hoặc C (bảng Theo loại) | `work_sections` |
| Trọng số hạng mục | Không | Từ 0 đến 100; có ô cá nhân và ô cấp trên. Chỉ trọng số cấp trên được dùng để tính kết quả | `weight_self` · `weight_mgr` |
| Nội dung nhiệm vụ | Có | Tối đa 1.000 ký tự; dòng để trống bị bỏ qua | `description` |
| Ngày bắt đầu, ngày kết thúc | Không | Ngày kết thúc sau tháng đang đăng ký thì là nhiệm vụ nhiều tháng; kéo dài tối đa 36 tháng | `start_date` · `end_date` |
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
| Cảnh báo Không đạt hai tháng liền | Khi chốt mà tháng này và tháng trước đều dưới 50% | Cảnh báo nguy cơ bị cho nghỉ việc, gửi người đó, cấp trên trực tiếp, người chốt, Trưởng phòng HCNS | `low_streak()` |
| Việc chờ xử lý | Mỗi khi xem, bản tin nhắc việc hằng ngày | Việc chờ tôi duyệt và bản tin: số bản chờ duyệt, chờ chấm, đăng ký bổ sung chờ chấp nhận, kết quả mở lại chờ duyệt | – |
| Đánh giá cuối năm | Mỗi khi xem | Mức cả năm từ các tháng đã chốt: cần từ 6 tháng có kết quả; từ 3 tháng Không đạt thì không vượt mức Chưa đạt. Giám đốc và Chủ tịch ghi thêm xếp loại cuối năm | `year_review()` |
| Bảng xếp hạng | Mỗi khi xem | Xếp hạng công khai theo năm (cần từ 6 tháng có kết quả) và theo quý (cần từ 2 tháng), toàn tập đoàn và trong từng công ty | `ranking()` |
| Thống kê Hiệu suất | Mỗi khi xem | Trang Hiệu suất: số nhiệm vụ theo 5 mức đánh giá, theo độ phức tạp và mức ưu tiên; điểm bình quân từng người; kèm việc được giao (xong, đúng hạn, quá hạn) và ngày nghỉ, đi muộn. Chỉ tính người mình được xem | `stats()` |
| Số liệu cho báo cáo khác | Mỗi khi xem | Điều hành nhân sự, Hiệu quả nhân sự: kết quả tháng theo người, phòng ban, công ty | `performance()` |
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

**Quy tắc**

*Đăng ký và duyệt*

- **R1** Chỉ cấp trên trực tiếp (TOCHUC-R2) được duyệt, trả lại, chấm, chốt và mở lại bản của một người, không vượt cấp.
  - Chủ tịch và Giám đốc không chấm người cách mình từ hai cấp trở lên.
  - Không ai tự duyệt, tự chấm bản của mình, trừ Chủ tịch.
- **R2** Bản phải có ít nhất một nhiệm vụ mới gửi được. Người đăng ký chỉ sửa kế hoạch khi bản ở Nháp hoặc Bị trả lại; sau khi duyệt chỉ ghi tiến độ, tự đánh giá và đăng ký bổ sung.
- **R3** Cấp trên phải tự chọn mức ưu tiên và độ phức tạp ở ô cấp trên, không lấy theo ô người đăng ký khai:
  - Khi duyệt bản: cho mọi nhiệm vụ nhóm A và B.
  - Khi chấp nhận đăng ký bổ sung: cho nhiệm vụ đó.
- **R4** Nhóm C đi theo Giao việc:
  - Việc được giao tự vào bản của người chính và từng người phối hợp.
  - Việc bị hủy → bỏ dòng chưa chấm. Việc bị dừng → giữ dòng, chấm phần đã làm (GIAOVIEC-R11).
  - Bản tháng này đã chốt → việc vào bản tháng sau (GIAOVIEC-E2).

*Chấm và tính kết quả*

- **R5** Chỉ chốt được khi mọi nhiệm vụ được tính đã được cấp trên chấm và không còn đăng ký bổ sung đang chờ.
- **R6** Kết quả tháng là bình quân kết quả cấp trên chấm, tính theo sức nặng từng nhiệm vụ.
  - Sức nặng = hệ số ưu tiên (Cao 3, Trung bình 2, Thấp 1) × hệ số độ phức tạp (Phức tạp 1,5; Bình thường 1; Đơn giản 0,75). Lấy ô cấp trên; ô cấp trên trống thì lấy ô cá nhân.
  - Có trọng số hạng mục thì chia theo hạng mục trước, rồi theo sức nặng trong từng hạng mục.
- **R7** Có nhiệm vụ ưu tiên Cao bị Không đạt → kết quả tháng cao nhất là Chưa hoàn thành, cần nỗ lực hơn. Từ một nửa sức nặng trở lên bị Không đạt → kết quả tháng là Không đạt.
- **R8** Mở lại bản đã chốt:
  - Bản về Đang thực hiện; kết quả, xác nhận đã xem và phản hồi cũ được lưu lại.
  - Chốt lại phải được cấp trên của người chấm duyệt. Không duyệt → khôi phục toàn bộ kết quả cũ.
  - Người chấm là Chủ tịch thì không cần bước duyệt.

*Hạn và khoản trừ*

- **R9** Hạn và khoản trừ áp dụng cho nhiệm vụ từ tháng 01/2027. Các tháng trước vẫn đăng ký, chấm và chốt được nhưng không bị nhắc hay trừ điểm.

  | Mốc | Hạn | Khi trễ | Mã |
  |---|---|---|---|
  | Đăng ký | Hết ngày 3 của tháng (tính cả Thứ Bảy, Chủ nhật). Người vào làm trong tháng: 3 ngày kể từ ngày vào làm | Trừ 5% kết quả tháng của người đăng ký. Ngày 1 và ngày 3 nhắc người chưa gửi; ngày 4 báo cấp trên danh sách người chưa đăng ký | `REG_DEADLINE_DAY` · `REG_PENALTY` |
  | Duyệt | 3 ngày kể từ ngày nhân viên gửi | Trừ 5% kết quả tháng đó của cấp trên | `APPROVE_DAYS` |
  | Ngày chấm | Ngày cuối tháng | Nhắc người chưa tự đánh giá đủ và nhắc cấp trên số bản chờ chấm | `month_last()` |
  | Chốt | Hết ngày 5 tháng sau | Trừ 5% kết quả tháng đó của cấp trên | `GRADE_DEADLINE_DAY` · `LATE_PENALTY` |

  - Người đăng ký chỉ bị trừ khi gửi lần đầu sau hạn.
  - Cấp trên mỗi tháng chỉ bị trừ một lần, dù chậm với bao nhiêu nhân viên, dù chậm cả duyệt lẫn chốt. Bản của cấp trên đã chốt vẫn bị trừ khi phát hiện chậm.
  - Chủ tịch không bị trừ.
- **R10** Tháng không đăng ký được tính 0 điểm khi đánh giá cuối năm và xếp hạng. Không áp dụng cho Chủ tịch. Tháng trước khi vào làm thì không bị nhắc, không bị tính 0 điểm.

*Chung*

- **R11** Nhiệm vụ nhiều tháng (ngày kết thúc ở tháng sau): mỗi tháng một dòng, chấm phần làm được trong tháng.
  - Nhiệm vụ tự đăng ký chưa đạt 100% tự chuyển sang bản tháng sau. Dòng chuyển tiếp không xóa được; muốn dừng thì cấp trên sửa ngày kết thúc.
  - Việc được giao còn dở: dòng tháng cũ ghi tiến độ lúc hết tháng, gợi ý mức theo mốc của tháng; bản tháng mới có dòng "chuyển tiếp" kèm số ngày trễ hạn.

**Edge case**

- **E1** Công ty có nhiều Giám đốc, nhân viên chưa khai cấp trên → Giám đốc nào cũng duyệt, chấm được. ⚠ Hiện khi chậm duyệt, chậm chốt, tất cả các Giám đốc này đều bị trừ 5%.
- **E2** Nhân viên và cấp trên cùng mở, cùng lưu một bản → mỗi người chỉ ghi phần của mình. ⚠ Hiện người lưu sau có thể làm mất nhiệm vụ người kia vừa thêm (kể cả đăng ký bổ sung) mà không báo.
- **E3** Cấp trên xóa nhiệm vụ của bản đã duyệt (kể cả bổ sung đã chấp nhận) → phải ghi lại nhiệm vụ nào bị xóa. ⚠ Hiện xóa được mà lịch sử chỉ ghi "Cấp trên cập nhật".
- **E4** Đổi cấp trên giữa tháng → người duyệt, chấm là cấp trên tại lúc thao tác; bản đang chờ chuyển sang cấp trên mới (TOCHUC-E1).
- **E5** Cấp trên chấm khi bản còn Nháp hoặc Chờ duyệt → phải bị chặn. ⚠ Hiện màn hình không cho, nhưng gửi thẳng lên phần mềm từ trang Nhiệm vụ tháng thì điểm vẫn được ghi.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người đăng ký | Lập, sửa, gửi bản của mình khi ở Nháp hoặc Bị trả lại; rút lại khi đang chờ duyệt; sau khi duyệt: ghi tiến độ, tự đánh giá, đăng ký bổ sung; sau khi chốt: xác nhận đã xem và phản hồi | `user_id` |
| Cấp trên trực tiếp | Sửa nội dung, thêm nhóm B (trước khi duyệt), ghi các ô cấp trên, duyệt hoặc trả lại, chấp nhận hoặc không chấp nhận đăng ký bổ sung, chấm, chốt, mở lại bản của người mình quản lý trực tiếp | `plan_approvers()` |
| Cấp trên của người chấm | Duyệt hoặc không duyệt kết quả đánh giá lại sau mở lại | `review_approvers()` |
| Cấp trên các cấp, Giám đốc | Xem bản nhiệm vụ của người thuộc quyền (Giám đốc: nhân viên các công ty mình phụ trách); không duyệt, chấm nếu không phải cấp trên trực tiếp | `can_view()` |
| Chủ tịch | Xem tất cả; duyệt, chấm người mình quản lý trực tiếp; bản của chính mình không cần duyệt và tự chốt | `chairman` |
| Quản trị hệ thống, tài khoản đã tắt chức năng Công việc | Không dùng chức năng này | `admin` · `work_off` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| ├ Nhiệm vụ tháng | Lập, gửi, rút lại, ghi tiến độ, tự đánh giá, đăng ký bổ sung, xem kết quả, phản hồi; cấp trên duyệt, trả lại, chấp nhận bổ sung, chấm, chốt, mở lại |
| ├ Chấm điểm | Chấm từng nhiệm vụ của cấp dưới (dùng được trên điện thoại) |
| ├ Đánh giá cuối năm | Xem kết quả 12 tháng, ghi xếp loại cuối năm |
| ├ Bảng xếp hạng | Xem hạng theo năm, theo quý |
| └ Hiệu suất | Xem thống kê theo khoảng tháng, lọc người, phòng ban, công ty |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người đăng ký | Bất kỳ vai trò nào trừ Quản trị hệ thống | Có cấp trên trực tiếp | test.nhanvien |
| Cấp trên trực tiếp (duyệt, chấm, chốt, mở lại) | Bất kỳ vai trò nào | Là cấp trên trực tiếp của người đăng ký | test.truongbp |
| Cấp trên của người chấm (duyệt kết quả sau mở lại) | Bất kỳ vai trò nào | Là cấp trên trực tiếp của test.truongbp | test.giamdoc |
| Giám đốc đăng ký bản của mình | Giám đốc khối (màn hình phân quyền ghi "Giám đốc nhóm") | Bản của Giám đốc do Chủ tịch duyệt | test.giamdoc |
| Chủ tịch | Chủ tịch | Duyệt, chấm bản của Giám đốc; bản của mình không cần duyệt | test.chutich |
| Người xem Đánh giá cuối năm, nhận cảnh báo Không đạt hai tháng liền | Trưởng phòng HCNS, Nhân viên HCNS | Cả hai xem Đánh giá cuối năm; chỉ Trưởng phòng HCNS nhận cảnh báo | test.truonghcns · test.hcns |
| Người chưa khai cấp trên (mục 1, Các trường hợp) | Bất kỳ | Không có cấp trên, phòng ban không có trưởng phòng | test.khongcaptren (không thuộc phòng ban nào, không khai cấp trên) |
| Người vào làm giữa tháng (R10) | Bất kỳ | Ngày vào làm trong tháng đang thử | test.thuviec (vào làm 15/12/2026) |
| Hai Giám đốc cùng một công ty (E1) | Giám đốc khối | Hai Giám đốc cùng được giao một công ty, nhân viên chưa khai cấp trên | Chưa có – cần tạo thêm |

**Kịch bản thử nhanh:**

1. Đăng nhập test.nhanvien → Công việc & Nghỉ phép › Nhiệm vụ tháng → tháng hiện tại → thêm một hạng mục với hai nhiệm vụ → Gửi. Mong đợi: Chờ duyệt.
2. Đăng nhập test.truongbp → Đề nghị › Việc chờ tôi duyệt (hoặc Nhóm của tôi) → mở bản → bấm Duyệt khi chưa chọn ưu tiên, độ phức tạp. Mong đợi: bị chặn (R3). Chọn đủ hai ô ở cột cấp trên, Lưu, Duyệt. Mong đợi: Đang thực hiện.
3. test.nhanvien tự đánh giá từng nhiệm vụ và thêm một nhiệm vụ đăng ký bổ sung. test.truongbp chấp nhận nhiệm vụ bổ sung (chọn ưu tiên, độ phức tạp).
4. test.truongbp → Công việc & Nghỉ phép › Chấm điểm → chọn mức cho từng nhiệm vụ → Chốt. Mong đợi: Đã chốt đánh giá, có mức tháng; test.nhanvien bấm "Tôi đã xem kết quả".
5. test.truongbp mở lại bản (ghi lý do), chấm lại, chốt. Mong đợi: Kết quả mở lại – chờ cấp trên duyệt. Đăng nhập test.giamdoc → Đề nghị › Việc chờ tôi duyệt → duyệt. Mong đợi: kết quả mới được ghi nhận.
6. Lưu ý: hạn đăng ký, duyệt, chốt và khoản trừ chỉ áp dụng từ tháng 01/2027, nên khi thử ở tháng 12/2026 sẽ không có nhắc hạn hay trừ 5%.
