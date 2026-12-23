# Tiến độ thực hiện hợp đồng `TIENDO`

> **Căn cứ:** Chỉ đạo của Chủ tịch ngày 23/11/2026 ghi trong mã nguồn; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/contract_schedule.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Người phụ trách hợp đồng và Người quản lý hợp đồng (QLHĐ) lập kế hoạch thực hiện hợp đồng theo các hạng mục (ngày bắt đầu, hạn, tỷ trọng, giá trị, người phụ trách). Khi hợp đồng có hiệu lực, kế hoạch gốc được chốt; mọi lần đổi hạn sau đó phải ghi lý do và bên gây chậm, lùi hạn dài phải được Giám đốc phụ trách hoặc Chủ tịch duyệt. Phần mềm so sánh tiến độ thực tế với kế hoạch gốc, nhắc hạn, báo cấp trên khi quá hạn lâu, và tạm tính phạt chậm tiến độ để khấu trừ khi thanh toán.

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
    F -- "Duyệt: nhận hạn mới" --> C
    F -- "Không duyệt: giữ hạn cũ" --> C
    C --> G["Hạng mục hoàn thành"]
    subgraph TT["Quản lý hợp đồng – Thanh toán"]
        H["Người phụ trách lập đề nghị thanh toán, khấu trừ phạt"]
    end
    G --> H
    H --> I(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Đổi hạn sớm hơn, hoặc lùi hạn đến 15 ngày và không vượt ngày kết thúc hợp đồng | Có hiệu lực ngay | `applied` |
| Lùi hạn quá 15 ngày, hoặc hạn mới vượt ngày kết thúc hợp đồng | Giám đốc phụ trách hoặc Chủ tịch duyệt | `pending → approved` · `pending → rejected` |
| Lùi hạn dài do chính Giám đốc phụ trách / Chủ tịch nhập | Có hiệu lực ngay | `approved` |
| Bổ sung hạng mục, bỏ hạng mục | Có hiệu lực ngay | `add` · `remove` |
| Phụ lục gia hạn có hiệu lực | QLHĐ hoặc người phụ trách áp dụng hay bỏ qua đề xuất dời hạn | `proposed → approved` · `proposed → rejected` |

## 2. Sơ đồ trạng thái

### 2.1. Hạng mục

```mermaid
stateDiagram-v2
    state "Đang làm" as open
    state "Sắp đến hạn" as soon
    state "Quá hạn" as late
    state "Xong" as done
    state "Xong trễ" as late_done
    [*] --> open: Lập hạng mục
    open --> soon: Còn 7 ngày đến hạn
    soon --> late: Qua hạn
    open --> done: Nhập ngày hoàn thành
    soon --> done: Nhập ngày hoàn thành
    late --> late_done: Nhập ngày hoàn thành
    done --> [*]
    late_done --> [*]
```

**Ghi chú**

- Trạng thái hạng mục được tính từ hạn và ngày hoàn thành, không lưu riêng. Đổi hạn thì trạng thái tính lại theo hạn mới.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Đang làm | Chưa xong, còn hơn 7 ngày đến hạn (hoặc chưa có hạn) | `open` | tính bởi `milestone_state()` |
| Sắp đến hạn | Chưa xong, còn từ 7 ngày trở xuống đến hạn | `soon` | tính bởi `milestone_state()` |
| Quá hạn | Chưa xong, đã qua hạn | `late` | tính bởi `milestone_state()` |
| Xong | Có ngày hoàn thành không sau hạn | `done` | `save_milestones()` · `update_own()` (nhập ngày hoàn thành) |
| Xong trễ | Có ngày hoàn thành sau hạn | `late_done` | `save_milestones()` · `update_own()` (nhập ngày hoàn thành) |

### 2.2. Điều chỉnh kế hoạch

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
    pending --> approved: Duyệt
    pending --> rejected: Không duyệt
    pending --> superseded: Gửi đề nghị mới
    proposed --> approved: Áp dụng
    proposed --> rejected: Bỏ qua
    applied --> [*]
    approved --> [*]
```

**Ghi chú**

- Mỗi lần đổi hạn, thêm, bỏ hạng mục sau khi hợp đồng có hiệu lực là một lần điều chỉnh, gắn vào hạng mục.
- Lùi hạn dài do chính Giám đốc phụ trách / Chủ tịch nhập thì ghi thẳng Đã duyệt.
- Đang có đề nghị chờ duyệt mà gửi đề nghị mới cho cùng hạng mục → đề nghị cũ thành Thay bằng đề xuất mới. Tương tự với đề xuất theo phụ lục khi có phụ lục gia hạn mới.
- Chờ duyệt thì hạng mục giữ hạn cũ; Đã duyệt thì nhận hạn mới.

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
| Tên hạng mục | Có | Tối đa 300 ký tự; dòng không có tên bị bỏ qua. Mỗi kế hoạch tối đa 60 hạng mục (E1) | `name` |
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
| Đường cong S, biểu đồ Gantt | Khi xem; ảnh chụp % tiến độ lưu mỗi ngày | Thẻ Tiến độ | `curve()` · `gantt()` |
| Dự báo ngày hoàn thành | Khi xem | Theo thứ tự trước – sau: hạng mục làm sau bắt đầu khi hạng mục trước xong; báo số ngày trễ so với ngày kết thúc hợp đồng | `forecast()` |
| Phạt chậm tạm tính | Khi xem và khi kiểm tra đề nghị thanh toán | Từng hạng mục và tổng; đã khấu trừ, còn lại | `penalty()` |
| Lịch sử | Mỗi lần đổi kế hoạch, cập nhật hạng mục, báo cáo tuần | Thẻ Tiến độ và Lịch sử hợp đồng | `contract_ms_changes` |
| Danh sách chậm | Khi xem dashboard | Hợp đồng chậm từ 10 điểm % so với kế hoạch gốc | `behind_list()` |
| Bảng tiến độ toàn tập đoàn | Khi xem | Mọi hợp đồng đang thực hiện / tạm dừng người dùng được xem | `board()` |
| Thông báo nhắc, báo cấp trên, tổng hợp tuần | Theo R11 | Email / Zalo / thông báo trong phần mềm | `reminders()` · `weekly()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Hợp đồng đã Hoàn thành hoặc Hủy hồ sơ thì không sửa kế hoạch được.
- **R2** Kế hoạch gốc là ngày bắt đầu và hạn của hạng mục lúc hợp đồng có hiệu lực:
  - Hợp đồng chưa có hiệu lực: kế hoạch gốc luôn bằng kế hoạch đang lập. Có thể lập từ mẫu kế hoạch theo loại hợp đồng.
  - Từ khi có hiệu lực: kế hoạch gốc của hạng mục đã có không bao giờ thay đổi.
  - Hạng mục bổ sung sau đó: kế hoạch gốc là kế hoạch lúc thêm.
- **R3** Sau khi hợp đồng có hiệu lực, đổi hạn phải ghi lý do và bên gây chậm; bỏ hạng mục phải ghi lý do. Thiếu ở bất kỳ hạng mục nào thì cả lần lưu bị chặn, phần mềm liệt kê hạng mục thiếu.
- **R4** Lùi hạn dài (theo Các trường hợp) chỉ có hiệu lực khi được duyệt:
  - Giám đốc phụ trách là Giám đốc được gán cho hợp đồng; chưa gán thì Giám đốc của công ty.
  - Phần mềm báo Giám đốc phụ trách; công ty chưa có Giám đốc thì báo Chủ tịch.
  - Không duyệt phải ghi lý do.
- **R5** Phụ lục gia hạn có hiệu lực → phần mềm đề xuất dời các hạng mục chưa xong, có hạn từ hôm nay trở đi, thêm đúng số ngày gia hạn.
- **R6** Người phụ trách hạng mục chỉ cập nhật hạng mục mình khi hợp đồng đang thực hiện hoặc tạm dừng; không sửa hạn, tỷ trọng, giá trị.
- **R7** Phạt chậm tạm tính là số phần mềm tính theo điều khoản, chưa phải số đã chốt với đối tác:
  - Ngày mốc tính phạt (ngày bắt đầu tính ngày chậm) = hạn gốc cộng các lần đổi hạn đã có hiệu lực mà không do bên bị phạt gây ra. Với hợp đồng mua: chậm do bất khả kháng, do bên mình hoặc hai bên thoả thuận thì không tính phạt đối tác.
  - Phạt mỗi hạng mục = căn cứ tính × mức phạt × số ngày chậm, không quá căn cứ tính × mức trần. Tổng phạt không quá giá trị hợp đồng × mức trần.
  - Hạng mục chưa xong: ngày chậm tính đến hôm nay. Đã xong: tính đến ngày hoàn thành.
- **R8** Hợp đồng mua có phạt tạm tính: mỗi đề nghị thanh toán (trừ tạm ứng) phải khấu trừ phần phạt còn lại hoặc ghi lý do không khấu trừ. Số khấu trừ không vượt phần còn lại. Thiếu thì bị chặn khi gửi và khi Giám đốc duyệt.
- **R9** Đợt thanh toán gắn hạng mục chỉ được đề nghị khi hạng mục đã xong, và đã có nghiệm thu xác nhận nếu hợp đồng bắt buộc nghiệm thu.
- **R10** Hợp đồng chỉ được xác nhận thực hiện xong và quyết toán khi mọi hạng mục đã xong.
- **R11** Nhắc và báo cấp trên, chạy mỗi ngày một lần sau 6 giờ sáng:

  | Khi nào | Ai nhận | Mã |
  |---|---|---|
  | Còn 7, 3 và 0 ngày đến hạn hạng mục | Người phụ trách hạng mục và người phụ trách hợp đồng | `CT_MS_REMIND_DAYS` |
  | Quá hạn từ 1 ngày, nhắc lại mỗi tuần | QLHĐ đôn đốc | `ms-mgr` |
  | Mỗi ngày khi hạng mục còn quá hạn (hợp đồng đang thực hiện), đến khi xong | QLHĐ, người phụ trách hợp đồng và người phụ trách hạng mục | `late_milestones()` |
  | Quá hạn từ 7 ngày, nhắc lại mỗi tuần | Giám đốc phụ trách | `CT_MS_ESC_DIR_DAYS` |
  | Quá hạn từ 15 ngày, hoặc từ 7 ngày với hợp đồng từ ngưỡng thẩm quyền của nhóm công ty (mặc định 200 triệu đồng) | Chủ tịch | `CT_MS_ESC_CHAIR_DAYS` · `threshold()` |
  | Thứ Sáu, hợp đồng chưa có báo cáo tuần | Người phụ trách hợp đồng | `weekly()` |
  | Thứ Hai | Chủ tịch, Giám đốc, QLHĐ: bản tổng hợp tuần trước (số hợp đồng chậm, quá hạn, phạt tạm tính, chưa báo cáo, 10 hợp đồng chậm nhất) | `weekly()` |

**Edge case**

*Khi lập và sửa kế hoạch*

- **E1** Kế hoạch có hơn 60 hạng mục → phải lưu đủ hoặc báo vượt giới hạn. ⚠ Hiện chỉ lấy 60 dòng đầu; hạng mục cũ ngoài 60 dòng bị coi là bỏ:
  - Hợp đồng chưa hiệu lực: bị xoá, không báo.
  - Hợp đồng đã hiệu lực: bị chặn vì thiếu lý do bỏ.
- **E2** QLHĐ nhập ngày hoàn thành sau hôm nay ở bảng kế hoạch → phải bị chặn như khi người phụ trách hạng mục nhập. ⚠ Hiện chỉ màn hình cập nhật của người phụ trách hạng mục chặn; bảng kế hoạch thì không.
- **E3** Hợp đồng đã chấm dứt mà vẫn sửa kế hoạch → kế hoạch gốc phải giữ nguyên (R2). ⚠ Hiện hợp đồng Đã hủy / chấm dứt bị coi như chưa có hiệu lực: lưu kế hoạch ghi đè kế hoạch gốc và không ghi lịch sử điều chỉnh.
- **E4** Bỏ một hạng mục đang có đề nghị lùi hạn chờ duyệt → hạng mục bị xoá; đề nghị vẫn nằm trong danh sách chờ, duyệt sau không còn tác dụng.
- **E5** Hai người cùng lưu kế hoạch một lúc → lần lưu sau ghi đè lần trước, không có cảnh báo.

*Phạt chậm*

- **E6** QLHĐ sửa mức phạt, mức trần sau khi hợp đồng đã ký → nên đi qua đính chính như các thông tin về tiền khác. ⚠ Hiện QLHĐ sửa thẳng bất cứ lúc nào, chỉ ghi lịch sử, số phạt tạm tính đổi ngay.
- **E7** Mức trần nhập trên 8% → phần mềm vẫn nhận (tối đa 30%); người nhập phải đảm bảo đúng điều khoản và luật áp dụng cho loại hợp đồng.

*Nhắc và báo cáo*

- **E8** Hợp đồng không có hạng mục nào → không nhắc báo cáo tuần, không lưu ảnh chụp tiến độ.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người phụ trách hợp đồng | Lập, sửa kế hoạch; đổi hạn (theo Các trường hợp); áp dụng hoặc bỏ qua đề xuất theo phụ lục; cập nhật mọi hạng mục; báo cáo tuần | `executor_id` |
| QLHĐ của công ty | Như người phụ trách hợp đồng; ghi điều khoản phạt chậm | `contract_mgr` |
| Người phụ trách hạng mục | Cập nhật % hoàn thành, ngày hoàn thành, ghi chú hạng mục mình; báo cáo tuần; xem hợp đồng liên quan | `owner_id` |
| Giám đốc phụ trách / Giám đốc của công ty | Duyệt hoặc không duyệt lùi hạn dài; tự lùi hạn dài thì có hiệu lực ngay | `director` |
| Chủ tịch | Như Giám đốc, với mọi hợp đồng | `chairman` |
| Người xem hợp đồng | Xem thẻ Tiến độ và bảng tiến độ theo quyền xem hợp đồng (HOPDONG) | – |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Hợp đồng** | |
| ├ Quản lý hợp đồng › hợp đồng › tab Tiến độ | Lập kế hoạch, đổi hạn, duyệt lùi hạn, áp dụng đề xuất theo phụ lục, cập nhật % hoàn thành, báo cáo tuần, ghi điều khoản phạt chậm, xem đường cong S |
| └ Quản lý hợp đồng › tab Tiến độ tổng hợp | Xem tiến độ mọi hợp đồng được xem |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người phụ trách hợp đồng: lập kế hoạch, đổi hạn, báo cáo tuần | Phụ trách hợp đồng | Là người phụ trách của hợp đồng; được giao VHS | test.phutrachhd |
| Người quản lý hợp đồng: sửa kế hoạch, ghi điều khoản phạt chậm | Quản lý hợp đồng | Được giao VHS | test.qlhd |
| Người phụ trách hạng mục: cập nhật % hoàn thành | Vai trò dùng được Quản lý hợp đồng | Được chọn làm người phụ trách hạng mục | test.qlhd |
| Giám đốc phụ trách: duyệt lùi hạn dài | Giám đốc | Là Giám đốc của VHS hoặc được gán cho hợp đồng | test.giamdoc |
| Chủ tịch: duyệt lùi hạn thay Giám đốc | Chủ tịch | – | test.chutich |
| Người chỉ xem bảng tiến độ | CFO | – | test.cfo |

**Kịch bản thử nhanh:**

1. Chuẩn bị: một hợp đồng của VHS còn Soạn thảo, do test.phutrachhd phụ trách (bước 2 kịch bản của Quản lý hợp đồng, chưa trình).
2. Đăng nhập test.phutrachhd → mở hợp đồng → tab Tiến độ → thêm 2 hạng mục có hạn trước ngày kết thúc hợp đồng, người phụ trách hạng mục 2 là test.qlhd → lưu. Trình và duyệt ký theo kịch bản của Quản lý hợp đồng. Mong đợi: kế hoạch gốc được chốt.
3. test.phutrachhd lùi hạn hạng mục 1 thêm 10 ngày, ghi lý do và bên gây chậm. Mong đợi: hạn mới có hiệu lực ngay, có dòng lịch sử.
4. test.phutrachhd lùi hạn hạng mục 1 thêm 20 ngày. Mong đợi: thay đổi chờ duyệt, hạng mục vẫn giữ hạn cũ.
5. test.giamdoc → Đề nghị › Việc chờ tôi duyệt → mục Duyệt lùi hạn tiến độ → duyệt. Mong đợi: hạn mới có hiệu lực.
6. test.qlhd → tab Việc của tôi → mở hạng mục 2 → cập nhật 100% và ngày hoàn thành. Mong đợi: hạng mục xong; tab Tiến độ tổng hợp của test.cfo hiện đúng % thực tế.
