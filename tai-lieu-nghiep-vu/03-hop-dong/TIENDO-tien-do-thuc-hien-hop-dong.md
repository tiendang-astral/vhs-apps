# Tiến độ thực hiện hợp đồng `TIENDO`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Chỉ đạo của Chủ tịch ngày 23/11/2026 ghi trong mã nguồn; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/contract_schedule.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Người phụ trách hợp đồng và Người quản lý hợp đồng (QLHĐ) lập kế hoạch thực hiện hợp đồng theo các hạng mục (ngày bắt đầu, hạn, tỷ trọng, giá trị, người phụ trách). Khi hợp đồng có hiệu lực, kế hoạch gốc được chốt; mọi lần đổi hạn sau đó phải ghi lý do và bên gây chậm, lùi hạn dài phải được Giám đốc phụ trách hoặc Chủ tịch duyệt. Phần mềm so sánh tiến độ thực tế với kế hoạch gốc, nhắc hạn, báo cấp trên khi quá hạn lâu, và tạm tính phạt chậm tiến độ để khấu trừ khi thanh toán.

**Yêu cầu kỹ thuật:** Mỗi lần lưu tối đa 60 hạng mục. Nhắc và tổng hợp chạy mỗi ngày một lần sau 6 giờ sáng; ảnh chụp % tiến độ lưu mỗi ngày để vẽ đường cong S. Các mốc nhắc, mức lùi hạn phải duyệt và mức trần phạt đặt trong cấu hình của phần mềm. Chưa có số liệu về khối lượng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người phụ trách / QLHĐ lập kế hoạch hạng mục"] --> B
    subgraph HD["Quản lý hợp đồng"]
        B{"Duyệt ký hợp đồng"}
    end
    B -- "Có hiệu lực, chốt kế hoạch gốc" --> C["Người phụ trách hạng mục cập nhật % hoàn thành"]
    C --> D["Người phụ trách báo cáo tuần"]
    C --> E["Người phụ trách / QLHĐ đổi hạn, ghi lý do và bên gây chậm"]
    E --> F{"Giám đốc phụ trách / Chủ tịch"}
    F -- "Duyệt hoặc không duyệt" --> C
    C --> G["Hạng mục hoàn thành"]
    subgraph TT["Quản lý hợp đồng – Thanh toán"]
        H["Người phụ trách lập đề nghị thanh toán, khấu trừ phạt"]
    end
    G --> H
    H --> I(["Kết thúc"])
```

Khi hợp đồng còn soạn thảo, người phụ trách hoặc QLHĐ lập kế hoạch các hạng mục; kế hoạch gốc đi theo kế hoạch đang lập (có thể dùng mẫu kế hoạch theo loại hợp đồng). Khi hợp đồng được duyệt ký, kế hoạch gốc bị chốt. Người phụ trách từng hạng mục tự cập nhật % hoàn thành, ngày hoàn thành và ghi chú; người phụ trách hợp đồng gửi báo cáo tuần. Khi cần đổi hạn, người sửa kế hoạch phải ghi lý do và bên gây chậm; lùi hạn ngắn có hiệu lực ngay, lùi dài hoặc vượt ngày kết thúc hợp đồng phải chờ Giám đốc phụ trách hoặc Chủ tịch duyệt. Khi hạng mục xong, đợt thanh toán gắn hạng mục đó mới được đề nghị, và phạt chậm tạm tính phải được khấu trừ hoặc giải trình.

**Tuyến duyệt đổi hạn**

Việc đổi kế hoạch sau khi hợp đồng có hiệu lực xử lý theo mức thay đổi:

| Thay đổi | Xử lý | Mã |
|---|---|---|
| Đổi hạn sớm hơn, hoặc lùi hạn đến 15 ngày và không vượt ngày kết thúc hợp đồng | Có hiệu lực ngay, ghi lịch sử | `applied` |
| Lùi hạn quá 15 ngày, hoặc hạn mới vượt ngày kết thúc hợp đồng | Chờ Giám đốc phụ trách (Giám đốc được gán cho hợp đồng hoặc Giám đốc của công ty) hoặc Chủ tịch duyệt; trong lúc chờ giữ hạn cũ. Người sửa là Giám đốc / Chủ tịch thì có hiệu lực ngay | `pending` → `approved` · `CT_MS_APPROVE_DAYS` |
| Bổ sung hạng mục | Có hiệu lực ngay; kế hoạch gốc của hạng mục mới là kế hoạch lúc thêm | `add` |
| Bỏ hạng mục | Phải ghi lý do | `remove` |
| Phụ lục gia hạn có hiệu lực | Phần mềm đề xuất dời các hạng mục chưa xong có hạn từ hôm nay trở đi thêm đúng số ngày gia hạn; QLHĐ hoặc người phụ trách áp dụng hay bỏ qua | `proposed` |

**Nhắc và báo cấp trên**

| Khi nào | Ai nhận | Mã |
|---|---|---|
| Còn 7, 3 và 0 ngày đến hạn hạng mục | Người phụ trách hạng mục và người phụ trách hợp đồng | `CT_MS_REMIND_DAYS` |
| Quá hạn từ 1 ngày, nhắc lại mỗi tuần | QLHĐ đôn đốc | `ms-mgr` |
| Mỗi ngày khi hạng mục còn quá hạn (hợp đồng đang thực hiện) | QLHĐ, người phụ trách hợp đồng và người phụ trách hạng mục | `late_milestones()` |
| Quá hạn từ 7 ngày, nhắc lại mỗi tuần | Giám đốc phụ trách | `CT_MS_ESC_DIR_DAYS` |
| Quá hạn từ 15 ngày, hoặc từ 7 ngày với hợp đồng từ ngưỡng N | Chủ tịch | `CT_MS_ESC_CHAIR_DAYS` |
| Thứ Sáu, hợp đồng chưa có báo cáo tuần | Người phụ trách hợp đồng | `weekly()` |
| Thứ Hai | Chủ tịch, Giám đốc, QLHĐ: bản tổng hợp tuần trước (số hợp đồng chậm, quá hạn, phạt tạm tính, chưa báo cáo, 10 hợp đồng chậm nhất) | `weekly()` |

## 2. Sơ đồ trạng thái

Trạng thái dưới đây là của một lần điều chỉnh kế hoạch (đổi hạn, thêm, bỏ hạng mục). Trạng thái của hạng mục (đang làm, sắp đến hạn, quá hạn, xong, xong trễ) được phần mềm tính từ hạn và ngày hoàn thành, không lưu riêng.

```mermaid
stateDiagram-v2
    state "Đã áp dụng" as applied
    state "Chờ duyệt" as pending
    state "Đề xuất theo phụ lục" as proposed
    state "Đã duyệt" as approved
    state "Không duyệt" as rejected
    state "Thay bằng đề xuất mới" as superseded
    [*] --> applied: Đổi hạn ngắn, thêm, bỏ
    [*] --> pending: Lùi hạn dài
    [*] --> proposed: Phụ lục gia hạn
    pending --> approved: Giám đốc / Chủ tịch duyệt
    pending --> rejected: Không duyệt
    pending --> superseded: Gửi đề nghị mới
    proposed --> approved: Áp dụng
    proposed --> rejected: Bỏ qua
    applied --> [*]
    approved --> [*]
```

Lùi hạn dài do chính Giám đốc / Chủ tịch nhập thì ghi thẳng Đã duyệt. Một hạng mục có đề nghị chờ duyệt mà người dùng gửi đề nghị mới thì đề nghị cũ chuyển Thay bằng đề xuất mới; tương tự với đề xuất theo phụ lục khi có phụ lục gia hạn mới.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Đã áp dụng | Thay đổi có hiệu lực ngay khi lưu | `applied` |
| Chờ duyệt | Lùi hạn dài, chờ Giám đốc phụ trách / Chủ tịch; hạng mục vẫn giữ hạn cũ | `pending` |
| Đề xuất theo phụ lục | Phần mềm đề xuất dời hạn sau phụ lục gia hạn, chờ áp dụng | `proposed` |
| Đã duyệt | Đã được duyệt hoặc áp dụng; hạng mục nhận hạn mới | `approved` |
| Không duyệt | Bị từ chối (có lý do) hoặc bỏ qua đề xuất; hạng mục giữ hạn cũ | `rejected` |
| Thay bằng đề xuất mới | Bị thay bằng một đề nghị / đề xuất mới hơn của cùng hạng mục | `superseded` |

## 3. Input & Output

**Input** – thông tin của mỗi hạng mục:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tên hạng mục | Có | Tối đa 300 ký tự; dòng không có tên bị bỏ qua | `name` |
| Bộ phận, người phụ trách (ghi tên) | Không | Tối đa 100 / 150 ký tự | `dept` · `owner` |
| Người phụ trách hạng mục (tài khoản) | Không | Tài khoản đang hoạt động; hạng mục hiện trong "Việc của tôi" của người này | `owner_id` |
| Ngày bắt đầu, hạn | Không | Ngày hợp lệ | `plan_start` · `plan_date` |
| Tỷ trọng | Không | Số; bỏ trống tính là 1 | `weight` |
| % hoàn thành | Không | 0–100; có ngày hoàn thành thì tự là 100% | `pct` |
| Ngày hoàn thành | Không | Người phụ trách hạng mục nhập thì không được sau hôm nay | `done_date` |
| Giá trị hạng mục | Không | Không âm; dùng để tính phạt và phân bổ giá trị theo năm | `value` |
| Đợt thanh toán gắn | Không | Đợt của chính hợp đồng | `term_id` |
| Làm sau hạng mục | Không | Số dòng của hạng mục làm trước; không được tự trỏ vào mình hay tạo vòng lặp | `after` → `after_id` |
| Lý do và bên gây chậm | Khi đổi hạn sau khi có hiệu lực | Bên gây chậm: do đối tác, do bên mình, bất khả kháng, hai bên thoả thuận; lý do tối đa 500 ký tự | `change_reason` · `change_party` |
| Lý do bỏ hạng mục | Khi bỏ hạng mục sau khi có hiệu lực | – | `removed[].reason` |

**Điều khoản phạt chậm** – QLHĐ ghi theo hợp đồng đã ký:

| Trường | Ràng buộc | Mã |
|---|---|---|
| Mức phạt | 0–5% mỗi ngày | `delay_rate` |
| Mức trần | 0–30%; bỏ trống dùng 8% (Luật Thương mại 2005, Điều 301) | `delay_cap` · `CT_DELAY_CAP_PCT` |
| Căn cứ tính | Giá trị hạng mục chậm (không ghi thì giá trị hợp đồng), hoặc giá trị hợp đồng | `delay_base` |

**Báo cáo tuần** – việc đã làm (bắt buộc), kế hoạch tuần tới, vướng mắc, kiến nghị; mỗi hợp đồng một báo cáo mỗi tuần, gửi lại thì ghi đè (`contract_progress_reports`).

**Theo loại** – phạt chậm khác nhau theo chiều hợp đồng:

| | Hợp đồng mua | Hợp đồng bán |
|---|---|---|
| Mã chiều | `buy` | `sell` |
| Bên bị phạt khi chậm | Đối tác | Bên mình |
| Phạt tạm tính dùng để | Khấu trừ vào đề nghị thanh toán kế tiếp hoặc ghi lý do không khấu trừ | Hiện là rủi ro bị phạt trên bảng tiến độ và bản tổng hợp tuần |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| % thực tế | Mỗi lần cập nhật | Bình quân % hoàn thành theo tỷ trọng; ghi lên hợp đồng | `actual_pct()` · `progress` |
| % phải đạt theo kế hoạch gốc / hiện tại | Khi xem | Tính tuyến tính từ ngày bắt đầu đến hạn từng hạng mục; độ lệch so với thực tế | `planned_pct()` |
| Đường cong S, biểu đồ Gantt | Khi xem | Thẻ Tiến độ | `curve()` · `gantt()` |
| Dự báo ngày hoàn thành | Khi xem | Theo thứ tự trước – sau: hạng mục làm sau bắt đầu khi hạng mục trước xong; báo số ngày trễ so với ngày kết thúc hợp đồng | `forecast()` |
| Phạt chậm tạm tính | Khi xem và khi kiểm tra đề nghị thanh toán | Từng hạng mục và tổng; đã khấu trừ, còn lại | `penalty()` |
| Lịch sử điều chỉnh | Mỗi lần đổi kế hoạch | Thẻ Tiến độ và Lịch sử hợp đồng | `contract_ms_changes` |
| Danh sách chậm | Khi xem dashboard | Hợp đồng chậm từ 10 điểm % so với kế hoạch gốc | `behind_list()` |
| Bảng tiến độ toàn tập đoàn | Khi xem | Mọi hợp đồng đang thực hiện / tạm dừng người dùng được xem | `board()` |
| Thông báo nhắc, báo cấp trên, tổng hợp tuần | Theo bảng Nhắc và báo cấp trên | Email / Zalo / thông báo trong phần mềm | `reminders()` · `weekly()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ người phụ trách hợp đồng hoặc QLHĐ được lập, sửa kế hoạch; hợp đồng đã Hoàn thành hoặc Hủy hồ sơ thì không sửa được.
- **R2** Khi hợp đồng chưa có hiệu lực, kế hoạch gốc luôn bằng kế hoạch đang lập.
- **R3** Từ khi hợp đồng có hiệu lực, kế hoạch gốc của hạng mục đã có không bao giờ thay đổi.
- **R4** Đổi hạn sau khi có hiệu lực phải ghi lý do và bên gây chậm.
- **R5** Lùi hạn quá 15 ngày hoặc vượt ngày kết thúc hợp đồng chỉ có hiệu lực khi Giám đốc phụ trách hoặc Chủ tịch duyệt; không duyệt phải ghi lý do.
- **R6** Bỏ hạng mục của kế hoạch đã ký phải ghi lý do.
- **R7** Người phụ trách hạng mục chỉ cập nhật % hoàn thành, ngày hoàn thành và ghi chú của hạng mục mình, khi hợp đồng đang thực hiện hoặc tạm dừng; không sửa hạn, tỷ trọng, giá trị.
- **R8** Ngày mốc tính phạt bằng hạn gốc cộng các lần đổi hạn đã có hiệu lực mà không do bên bị phạt gây ra.
- **R9** Phạt mỗi hạng mục bằng căn cứ tính × mức phạt × số ngày chậm, không quá căn cứ tính × mức trần; tổng phạt không quá giá trị hợp đồng × mức trần.
- **R10** Hạng mục chưa xong thì số ngày chậm tính đến hôm nay; đã xong thì tính đến ngày hoàn thành.
- **R11** Hợp đồng mua có phạt tạm tính: mỗi đề nghị thanh toán (trừ tạm ứng) phải khấu trừ phần phạt còn lại hoặc ghi lý do không khấu trừ; số khấu trừ không vượt phần còn lại.
- **R12** Đợt thanh toán gắn hạng mục chỉ được đề nghị khi hạng mục đã xong, và đã có nghiệm thu xác nhận nếu hợp đồng bắt buộc nghiệm thu.
- **R13** Thứ tự trước – sau không được tự trỏ vào mình hay tạo vòng lặp.
- **R14** Chỉ QLHĐ ghi điều khoản phạt chậm.
- **R15** Mọi thay đổi kế hoạch, cập nhật hạng mục và báo cáo tuần đều ghi vào lịch sử hợp đồng.

**Edge case**

*Khi lập và sửa kế hoạch*

- **E1** Đổi hạn mà không ghi lý do hoặc bên gây chậm → phần mềm chặn toàn bộ lần lưu và liệt kê hạng mục thiếu (R4).
- **E2** Lùi hạn dài khi chưa được duyệt → hạng mục giữ hạn cũ, phần mềm báo Giám đốc phụ trách (công ty chưa có Giám đốc thì Chủ tịch) (R5).
- **E3** Gửi đề nghị lùi hạn mới khi đề nghị cũ còn chờ → đề nghị cũ chuyển Thay bằng đề xuất mới.
- **E4** Hạng mục làm sau trỏ vòng lặp → phần mềm chặn (R13).
- **E5** Kế hoạch có hơn 60 hạng mục → phải lưu đủ hoặc báo vượt giới hạn. ⚠ Hiện phần mềm chỉ lấy 60 dòng đầu; các hạng mục cũ nằm ngoài 60 dòng bị coi là bỏ: hợp đồng chưa hiệu lực thì bị xoá không báo, hợp đồng đã hiệu lực thì bị chặn vì thiếu lý do bỏ.
- **E6** QLHĐ nhập ngày hoàn thành sau hôm nay ở bảng kế hoạch → phải bị chặn như khi người phụ trách hạng mục nhập. ⚠ Hiện chỉ màn hình cập nhật của người phụ trách hạng mục kiểm tra; bảng kế hoạch thì không.
- **E7** Hợp đồng đã chấm dứt mà vẫn sửa kế hoạch → kế hoạch gốc phải giữ nguyên (R3). ⚠ Hiện phần mềm coi hợp đồng Đã hủy / chấm dứt như chưa có hiệu lực: lưu kế hoạch sẽ ghi đè kế hoạch gốc bằng kế hoạch hiện tại và không ghi lịch sử điều chỉnh.
- **E8** Bỏ một hạng mục có đề nghị lùi hạn chờ duyệt → hạng mục bị xoá; đề nghị còn lại trong danh sách chờ, duyệt sau không còn tác dụng.

*Phạt chậm và thanh toán*

- **E9** Chậm do bất khả kháng, do bên mình hoặc hai bên thoả thuận (với hợp đồng mua) → các ngày lùi đó không tính phạt đối tác (R8).
- **E10** Đề nghị thanh toán không khấu trừ đủ phạt và không ghi lý do → phần mềm chặn khi gửi và khi Giám đốc duyệt (R11).
- **E11** QLHĐ sửa mức phạt, mức trần sau khi hợp đồng đã ký → nên đi qua đính chính như các thông tin về tiền khác. ⚠ Hiện QLHĐ sửa trực tiếp bất cứ lúc nào, chỉ ghi lịch sử, và số phạt tạm tính đổi ngay.
- **E12** Mức trần nhập trên 8% → phần mềm vẫn nhận (tối đa 30%); người nhập phải đảm bảo đúng điều khoản và luật áp dụng cho loại hợp đồng.

*Nhắc và báo cáo*

- **E13** Hạng mục quá hạn kéo dài → Giám đốc, Chủ tịch được nhắc lại mỗi tuần theo mốc; riêng QLHĐ, người phụ trách hợp đồng và người phụ trách hạng mục nhận thêm một thông báo quá hạn mỗi ngày cho đến khi xong.
- **E14** Hợp đồng không có hạng mục nào → không nhắc báo cáo tuần, không lưu ảnh chụp tiến độ.
- **E15** Hai người cùng lưu kế hoạch một lúc → lần lưu sau ghi đè lần trước; phần mềm không cảnh báo.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người phụ trách hợp đồng | Lập, sửa kế hoạch; đổi hạn (theo bảng Tuyến duyệt đổi hạn); áp dụng hoặc bỏ qua đề xuất theo phụ lục; cập nhật mọi hạng mục; báo cáo tuần | `executor_id` |
| QLHĐ của công ty | Như người phụ trách hợp đồng; ghi điều khoản phạt chậm | `contract_mgr` |
| Người phụ trách hạng mục | Cập nhật % hoàn thành, ngày hoàn thành, ghi chú hạng mục mình; báo cáo tuần; xem hợp đồng liên quan | `owner_id` |
| Giám đốc phụ trách / Giám đốc của công ty | Duyệt hoặc không duyệt lùi hạn dài; tự lùi hạn dài thì có hiệu lực ngay | `director` |
| Chủ tịch | Như Giám đốc, với mọi hợp đồng | `chairman` |
| Người xem hợp đồng | Xem thẻ Tiến độ và bảng tiến độ theo quyền xem hợp đồng (HOPDONG) | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Hạng mục | Một phần việc trong kế hoạch thực hiện hợp đồng | `contract_milestones` |
| Kế hoạch gốc | Ngày bắt đầu và hạn của hạng mục tại thời điểm hợp đồng có hiệu lực | `base_start` · `base_date` |
| Kế hoạch hiện tại | Ngày bắt đầu và hạn sau các lần điều chỉnh có hiệu lực | `plan_start` · `plan_date` |
| Bên gây chậm | Ai gây ra việc đổi hạn: đối tác, bên mình, bất khả kháng, hai bên thoả thuận | `party` |
| Bên bị phạt | Đối tác với hợp đồng mua; bên mình với hợp đồng bán | `penal_party()` |
| Ngày mốc tính phạt | Ngày từ đó bắt đầu tính ngày chậm (R8) | `ref_date()` |
| Phạt tạm tính | Số phạt phần mềm tính theo điều khoản; chưa phải số đã chốt với đối tác | `penalty()` |
| Đường cong S | Biểu đồ % lũy kế theo thời gian của kế hoạch gốc, kế hoạch hiện tại và thực tế | `curve()` |
| Giám đốc phụ trách | Giám đốc được gán cho hợp đồng; chưa gán thì Giám đốc của công ty | `director_id` |
| Ngưỡng N | Ngưỡng thẩm quyền của nhóm công ty; mặc định 200 triệu đồng | `threshold()` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Quản lý hợp đồng (HOPDONG) | Cung cấp hợp đồng, trạng thái hiệu lực, ngày kết thúc, đợt thanh toán, nghiệm thu. Nhận lại: hạng mục đã xong để cho thanh toán đợt gắn hạng mục, phạt phải khấu trừ, điều kiện "mọi hạng mục đã xong" khi xác nhận thực hiện xong và quyết toán; phụ lục gia hạn tạo đề xuất dời hạn ở đây |
| Phân bổ giá trị theo năm (trong HOPDONG) | Dùng ngày dự kiến và giá trị / tỷ trọng các hạng mục để chia giá trị hợp đồng xây dựng, thương mại theo năm |
| Việc của tôi | Hiện các hạng mục người dùng phụ trách chưa xong |
| Việc chờ tôi duyệt | Hiện đề nghị lùi hạn chờ Giám đốc / Chủ tịch |
| Thông báo email / Zalo | Gửi nhắc hạn, báo cấp trên, tổng hợp tuần |
| Dashboard hợp đồng | Lấy danh sách hợp đồng chậm so với kế hoạch gốc |
