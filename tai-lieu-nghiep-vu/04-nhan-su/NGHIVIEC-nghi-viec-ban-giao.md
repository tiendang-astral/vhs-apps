# Nghỉ việc & bàn giao `NGHIVIEC`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 14/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/offboard.py` (ghi nghỉ việc trực tiếp: `app/services/hrmaster.py`) · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Nhân viên nộp đơn xin nghỉ việc trên phần mềm, kèm bản đơn viết tay đã ký và bảng kê khai phần mềm tự lập (tạm ứng còn nợ, thiết bị đang giữ, việc đang dở, phép còn lại). Trưởng bộ phận đồng ý và phân công người nhận bàn giao; HCNS thu hồi thiết bị và xác nhận đủ hồ sơ; Giám đốc phê duyệt. Hết ngày làm việc cuối, phần mềm tự khóa tài khoản, chuyển việc cho người nhận, xếp lại cấp dưới và chấm dứt hợp đồng lao động. Trường hợp không có đơn (sa thải, hết hạn hợp đồng…), HCNS ghi nghỉ việc trực tiếp và cũng phải chọn người nhận bàn giao.

**Yêu cầu kỹ thuật:** Tệp đơn đã ký tối đa 10 MB. Số liệu công nợ lấy từ phần mềm kế toán được nhớ tạm 60 giây. Chưa có số liệu về khối lượng đơn.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên nộp đơn kèm bản đã ký"] --> B{"Trưởng bộ phận đồng ý, phân công bàn giao"}
    B -- "Không đồng ý" --> X(["Kết thúc"])
    B -- "Đồng ý" --> C
    subgraph K["Kho thiết bị"]
        C["HCNS thu hồi thiết bị"]
    end
    C --> D{"HCNS xác nhận đủ hồ sơ"}
    D --> E{"Giám đốc phê duyệt"}
    E -- "Không đồng ý" --> X
    E -- "Phê duyệt" --> F["Nhân viên làm việc đến hết ngày cuối"]
    F --> G(["Kết thúc"])
    H["HCNS ghi nghỉ việc trực tiếp"] --> F
```

Trước khi nộp, nhân viên tải mẫu đơn đã điền sẵn thông tin và bảng kê khai, in ra, viết tay lý do, ký rồi chụp hoặc scan đính kèm. Đơn tới Trưởng bộ phận. Trưởng bộ phận đồng ý, chọn người nhận các việc còn dở, người theo dõi các việc nhân viên đã giao cho người khác, người thay vị trí quản lý (nếu nhân viên là trưởng phòng hoặc có cấp dưới), và ghi các khoản chi phí cần thanh toán hay thu hồi. Sau đó HCNS thu hồi thiết bị ở Kho thiết bị, rà năm mục hồ sơ (bảng dưới) và xác nhận để trình Giám đốc. Giám đốc phê duyệt thì phần mềm ghi ngày nghỉ việc. Hết ngày làm việc cuối, phần mềm tự thực hiện bàn giao. Trưởng bộ phận và Giám đốc có thể không đồng ý (phải ghi lý do); nhân viên có thể rút đơn khi đơn chưa được phê duyệt.

HCNS cũng có thể ghi nghỉ việc trực tiếp mà không cần đơn. Khi đó phần mềm liệt kê những thứ còn treo và bắt chọn người nhận bàn giao. Nếu người ghi là nhân viên HCNS, khai báo phải được Trưởng phòng HCNS duyệt mới có hiệu lực; Trưởng phòng HCNS và Chủ tịch ghi là có hiệu lực ngay. Đơn xin nghỉ việc đang mở của người đó (nếu có) được đóng lại.

**Tuyến duyệt**

Người giữ từng bước phụ thuộc vào người xin nghỉ:

| Bước | Người xử lý | Mã |
|---|---|---|
| Trưởng bộ phận | Cấp trên trực tiếp trên phần mềm (không tính Chủ tịch). Chưa có thì: nhân viên HCNS → Trưởng phòng HCNS; người khác (trừ Giám đốc khối, KTTH, Kế toán trưởng nhóm) → Giám đốc khối của công ty; không có ai → Chủ tịch | `mgr` |
| HCNS xác nhận hồ sơ | Nhân viên HCNS phụ trách công ty của người xin nghỉ và Trưởng phòng HCNS. Người xin nghỉ là Trưởng phòng HCNS và không có ai khác thì mọi nhân viên HCNS; không có ai → Chủ tịch | `handover` |
| Giám đốc phê duyệt | Giám đốc khối của công ty. Người xin nghỉ là Giám đốc khối, KTTH hoặc Kế toán trưởng nhóm, hoặc công ty chưa có Giám đốc khối → Chủ tịch | `dir` |

- Chủ tịch chỉ xử lý đơn khi chính mình là người giữ bước; Chủ tịch không duyệt thay khi công ty đã có Giám đốc khối.
- Chủ tịch không nộp đơn xin nghỉ việc trên phần mềm.

**Hồ sơ HCNS rà trước khi trình Giám đốc**

HCNS chỉ xác nhận được khi cả năm mục dưới đều đạt:

| Mục | Đạt khi | Mã |
|---|---|---|
| Đơn xin nghỉ việc | Có bản đơn đã ký đính kèm và Trưởng bộ phận đã đồng ý | `don` |
| Biên bản bàn giao công việc | Trưởng bộ phận đã lập kế hoạch bàn giao | `congviec` |
| Biên bản thanh toán công nợ tạm ứng | Không còn tạm ứng chưa quyết toán, hoặc HCNS đã ghi cách xử lý (đã thu hồi, trừ vào kỳ lương cuối…) | `tamung` |
| Chi phí cần thanh toán | Trưởng bộ phận đã ghi các khoản cần thanh toán / thu hồi | `chiphi` |
| Biên bản bàn giao thiết bị, công cụ | Người xin nghỉ không còn giữ thiết bị nào của Kho thiết bị | `congcu` |

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ Trưởng bộ phận" as mgr
    state "Đang bàn giao – chờ HCNS xác nhận" as handover
    state "Chờ Giám đốc phê duyệt" as dir
    state "Đã phê duyệt nghỉ việc" as done
    state "Không đồng ý" as rejected
    state "Đã rút đơn" as withdrawn
    [*] --> mgr: Nộp đơn
    mgr --> handover: Đồng ý, lập bàn giao
    handover --> dir: Xác nhận đủ hồ sơ
    dir --> done: Phê duyệt
    mgr --> rejected: Không đồng ý
    dir --> rejected: Không đồng ý
    mgr --> withdrawn: Rút đơn
    done --> [*]
    rejected --> [*]
    withdrawn --> [*]
```

Nhân viên rút đơn được ở cả ba trạng thái đang chờ. Ở bước HCNS xác nhận không có thao tác "không đồng ý": hồ sơ thiếu thì HCNS chờ bổ sung. Khi HCNS ghi nghỉ việc trực tiếp trong lúc đơn đang mở, đơn chuyển sang Đã phê duyệt nghỉ việc. Đơn đã đóng không mở lại được; muốn đổi ngày nghỉ thì rút đơn và nộp đơn mới.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Trưởng bộ phận | Đơn vừa nộp, chờ Trưởng bộ phận đồng ý và phân công bàn giao | `mgr` |
| Đang bàn giao – chờ HCNS xác nhận | Nhân viên đang bàn giao, trả thiết bị, hoàn tạm ứng; HCNS rà hồ sơ | `handover` |
| Chờ Giám đốc phê duyệt | HCNS đã xác nhận đủ hồ sơ | `dir` |
| Đã phê duyệt nghỉ việc | Phần mềm đã ghi ngày làm việc cuối; hết ngày đó tài khoản bị khóa và việc được bàn giao | `done` |
| Không đồng ý | Trưởng bộ phận hoặc Giám đốc không đồng ý, có ghi lý do | `rejected` |
| Đã rút đơn | Nhân viên đã rút đơn | `withdrawn` |

## 3. Input & Output

**Input** – thông tin nhập vào ở từng bước:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày làm việc cuối | Có | Không ở quá khứ | `last_day` |
| Lý do xin nghỉ | Có | Tối đa 1.000 ký tự | `reason` |
| Đơn viết tay đã ký | Có | PDF, ảnh (JPG, PNG, WEBP, HEIC) hoặc Word; tối đa 10 MB. Bổ sung hoặc thay được khi đơn còn đang chờ | `file` |
| Người nhận việc dở | Khi người xin nghỉ còn giữ hoặc đang phối hợp việc chưa xong | Trưởng bộ phận chọn; người đang làm việc, khác người xin nghỉ; có thể là chính Trưởng bộ phận | `task_to` |
| Người theo dõi việc đã giao | Khi người xin nghỉ đã giao việc cho người khác mà việc chưa xong | Như trên | `follow_to` |
| Người thay vị trí quản lý | Khi người xin nghỉ là trưởng phòng hoặc có cấp dưới | Như trên | `manager_to` |
| Chi phí cần thanh toán / thu hồi | Có, khi Trưởng bộ phận đồng ý | Tối đa 1.000 ký tự; không có thì ghi "Không có" | `cost_note` |
| Cách xử lý công nợ tạm ứng | Khi còn tạm ứng chưa quyết toán | HCNS ghi khi xác nhận; tối đa 500 ký tự | `adv_note` |
| Lý do không đồng ý | Khi không đồng ý | Tối đa 1.000 ký tự | `note` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Mẫu đơn xin nghỉ việc | Khi nhân viên tải mẫu | Tệp Word điền sẵn họ tên, mã, chức danh, bộ phận, ngày vào làm, Trưởng bộ phận, và bảng kê khai (tạm ứng, số dư trên sổ kế toán, thiết bị, việc dở, phép còn) | `resign_template()` |
| Bảng kê khai kèm đơn | Khi nộp đơn | Chốt lại tại thời điểm nộp và lưu cùng đơn | `snapshot` |
| Cảnh báo thời hạn báo trước | Khi xem trước, nộp và duyệt đơn | Theo Bộ luật Lao động 2019 Điều 35: hợp đồng không xác định thời hạn 45 ngày; xác định thời hạn từ 12 tháng 30 ngày; dưới 12 tháng 3 ngày làm việc | `notice()` |
| Thông báo theo từng bước | Khi nộp, đồng ý, xác nhận, phê duyệt, không đồng ý, rút đơn | Người giữ bước tiếp theo; người xin nghỉ; Trưởng bộ phận; HCNS phụ trách | `_notify()` |
| Danh sách thiết bị phải thu hồi | Khi Trưởng bộ phận đồng ý và khi Giám đốc phê duyệt | HCNS, Trưởng bộ phận, Giám đốc khối và Kế toán trưởng của công ty | `equipment.on_resign()` |
| Ngày nghỉ việc trên hồ sơ | Khi Giám đốc phê duyệt hoặc HCNS ghi trực tiếp | Hồ sơ nhân sự (ngày làm việc cuối, lý do, kế hoạch bàn giao); gửi sang phần mềm kế toán trong danh sách nhân sự | `end_date` |
| Khóa tài khoản | Từ ngày sau ngày làm việc cuối | Tài khoản bị khóa, mọi phiên đăng nhập bị đăng xuất | `sweep()` |
| Bàn giao tự động | Từ ngày sau ngày làm việc cuối | Xem R10; mỗi người nhận được một thông báo liệt kê việc mình nhận | `apply_one()` |
| Lịch sử | Mỗi thao tác | Lịch sử đơn và lịch sử hồ sơ nhân sự, công việc, phòng ban, hợp đồng | `log()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Mỗi nhân viên chỉ có một đơn xin nghỉ việc đang mở.
- **R2** Người xin nghỉ không xử lý bước duyệt nào trên đơn của mình.
- **R3** Chỉ người giữ bước hiện tại mới được đồng ý, xác nhận, phê duyệt hoặc không đồng ý.
- **R4** Không đồng ý phải ghi lý do; chỉ Trưởng bộ phận và Giám đốc được không đồng ý.
- **R5** Khi còn việc dở, việc đã giao hoặc cấp dưới, phải chọn người nhận tương ứng; người nhận phải đang làm việc và không phải người xin nghỉ.
- **R6** HCNS chỉ xác nhận được khi đủ năm mục hồ sơ.
- **R7** Thời hạn báo trước chỉ để cảnh báo, không chặn nộp hay duyệt đơn (hai bên có thể thỏa thuận).
- **R8** Công nợ của nhân viên được lấy từ cả đề nghị tạm ứng trên TIMORI ONE lẫn sổ kế toán ở mọi công ty người đó làm: tạm ứng, phải thu khác (nhân viên còn nợ) và lương, phải trả khác (công ty còn phải trả).
- **R9** Tài khoản bị khóa từ ngày sau ngày làm việc cuối. Tài khoản đã được Chủ tịch hoặc Quản trị hệ thống mở lại sau ngày đó thì không bị khóa lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R10** Hết ngày làm việc cuối, phần mềm bàn giao: việc đang giữ chuyển cho người nhận việc dở (giữ nguyên tiến độ, người nhận phải bấm nhận lại); vai trò phối hợp chuyển cho người nhận việc dở; việc đã giao cho người khác chuyển cho người theo dõi; vị trí trưởng phòng và cấp trên trực tiếp chuyển cho người thay quản lý; hợp đồng lao động đang hiệu lực chấm dứt tại ngày làm việc cuối.
- **R11** Nếu người nhận đã chọn không còn làm việc lúc bàn giao, phần mềm giao cho cấp trên trực tiếp của người nghỉ, không có thì cho Chủ tịch.
- **R12** Việc con của một việc vừa được chuyển thì do người nhận việc gốc theo dõi.
- **R13** Dòng nhiệm vụ tháng của người nghỉ được giữ nguyên để cấp trên chấm điểm tháng cuối.
- **R14** Mọi thao tác trên đơn đều được ghi vào lịch sử.

**Edge case**

*Khi nộp đơn*

- **E1** Ngày làm việc cuối ở quá khứ → phần mềm chặn.
- **E2** HCNS đã ghi nghỉ việc cho người này → phần mềm chặn và cho biết ngày làm việc cuối đã ghi.
- **E3** Đang có đơn chưa xử lý xong → phần mềm chặn, hướng dẫn rút đơn cũ rồi nộp lại (R1).
- **E4** Không đính kèm đơn đã ký → phần mềm chặn.
- **E5** Báo trước ít hơn thời hạn luật định → đơn vẫn nộp được; thông báo gửi Trưởng bộ phận ghi rõ số ngày đã báo trước và quy định (R7).
- **E6** Tệp bị đổi đuôi (ví dụ tệp chạy được đổi thành .pdf) → phải bị từ chối dựa trên nội dung tệp. ⚠ Hiện phần mềm chỉ kiểm tra đuôi tệp.

*Khi duyệt và rà hồ sơ*

- **E7** Trưởng bộ phận chưa chọn người nhận khi còn việc dở → phần mềm chặn ngay ở ô đó (R5).
- **E8** Người xin nghỉ còn giữ thiết bị → HCNS không xác nhận được cho tới khi thu hồi hết ở Kho thiết bị (kể cả ghi nhận hỏng / mất) (R6).
- **E9** Còn tạm ứng chưa quyết toán mà HCNS chưa ghi cách xử lý → phần mềm chặn và chỉ ra ô cần ghi (R6).
- **E10** Không lấy được số liệu từ sổ kế toán → hồ sơ hiện "Sổ kế toán chưa lấy được" kèm lỗi. ⚠ Hiện HCNS vẫn xác nhận được chỉ dựa vào tạm ứng trên TIMORI ONE, nên khoản nợ chỉ có trên sổ kế toán có thể bị bỏ sót.
- **E11** Giám đốc phê duyệt khi ngày làm việc cuối đã qua → lần kiểm tra kế tiếp khóa tài khoản và bàn giao ngay.
- **E12** Hai người cùng xử lý một bước một lúc (ví dụ hai nhân viên HCNS cùng xác nhận) → chỉ lần đầu có hiệu lực. ⚠ Hiện phần mềm chưa chặn trường hợp này, nên có thể ghi hai lần và gửi thông báo trùng.

*Sau ngày làm việc cuối*

- **E13** Việc khóa tài khoản và bàn giao chạy khi có người đăng nhập, mở danh mục phòng ban, ghi nghỉ việc, hoặc phần mềm kế toán lấy danh sách nhân sự. ⚠ Hiện phần mềm không có lịch chạy riêng; nếu không có thao tác nào ở trên, việc khóa và bàn giao chậm lại.
- **E14** Người nhận được chọn đã nghỉ việc trước khi bàn giao → phần mềm giao cho cấp trên trực tiếp hoặc Chủ tịch (R11).
- **E15** Người nhận việc chính là người đã giao việc đó → việc trở thành việc tự theo dõi của người nhận.
- **E16** Nhân viên HCNS ghi nghỉ việc, nhưng tới lúc Trưởng phòng HCNS duyệt thì người nhận đã chọn không còn hợp lệ → khai báo vẫn được thực hiện; khi bàn giao, phần mềm áp dụng R11.

*Danh sách*

- **E17** Có hơn 500 đơn → danh sách "Tất cả" vẫn phải hiện đủ những đơn người dùng được xem. ⚠ Hiện phần mềm chỉ lấy 500 đơn mới nhất rồi mới lọc theo quyền.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người xin nghỉ | Xem trước bảng kê khai, tải mẫu đơn, nộp đơn, bổ sung tệp và rút đơn khi đơn đang chờ; xem trạng thái và hồ sơ đơn của mình (không xem danh sách người nhận và bảng nội bộ) | `user_id` |
| Trưởng bộ phận | Đồng ý (kèm phân công bàn giao và chi phí) hoặc không đồng ý ở bước Trưởng bộ phận; xem đơn của cấp dưới | `mgr` |
| Nhân viên HCNS | Xác nhận hồ sơ ở bước HCNS cho người thuộc công ty mình phụ trách; xem các đơn đó; ghi nghỉ việc trực tiếp (chờ Trưởng phòng HCNS duyệt) | `hr` |
| Trưởng phòng HCNS | Như nhân viên HCNS cho mọi công ty; ghi nghỉ việc trực tiếp có hiệu lực ngay; duyệt khai báo nghỉ việc của nhân viên HCNS | `hr_head` |
| Giám đốc khối | Phê duyệt hoặc không đồng ý ở bước Giám đốc cho người thuộc công ty mình; xem đơn của công ty mình | `director` |
| Chủ tịch | Xử lý bước khi chính mình là người giữ bước (R3); ghi nghỉ việc trực tiếp; xem tất cả | `chairman` |
| Quản trị hệ thống | Không dùng chức năng này | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Ngày làm việc cuối | Ngày cuối cùng nhân viên còn làm việc; tài khoản bị khóa từ ngày hôm sau | `last_day` · `end_date` |
| Trưởng bộ phận | Cấp trên trực tiếp của người xin nghỉ, xác định theo tuyến duyệt ở mục 1 | `mgr` |
| Kế hoạch bàn giao | Người nhận việc dở, người theo dõi việc đã giao và người thay quản lý do Trưởng bộ phận (hoặc HCNS) chọn | `plan` · `end_handover` |
| Bảng kê khai | Những thứ người xin nghỉ còn treo do phần mềm tự thống kê: tạm ứng, số dư trên sổ kế toán, thiết bị, việc dở, phép còn | `outstanding()` |
| Thời hạn báo trước | Số ngày tối thiểu phải báo trước khi nghỉ theo loại hợp đồng lao động | `NOTICE` |
| HĐLĐ | Hợp đồng lao động | `hr_contracts` |
| Ghi nghỉ việc trực tiếp | HCNS khai ngày nghỉ việc cho nhân viên mà không qua đơn | `employee_quit` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Kho thiết bị | Cung cấp danh sách thiết bị người xin nghỉ đang giữ; HCNS thu hồi ở đó. Người đã nghỉ còn giữ thiết bị bị chặn chốt bảng lương |
| Đề nghị tạm ứng / thanh toán | Cung cấp số tạm ứng chưa quyết toán của người xin nghỉ |
| Giao việc, Nhiệm vụ tháng | Nhận các việc được bàn giao khi người nghỉ hết ngày làm việc cuối |
| Hồ sơ nhân sự | Nhận ngày nghỉ việc, kế hoạch bàn giao; cung cấp cấp trên, phòng ban, hợp đồng lao động. Ghi nghỉ việc trực tiếp đi theo luồng duyệt khai báo HCNS |
| Nghỉ phép | Cung cấp số phép năm còn lại tới ngày làm việc cuối |
| Điều chuyển công ty | Người đã ghi nghỉ việc nhầm mà thực tế là điều chuyển được chuyển sang điều chuyển |
| Tài khoản & phân quyền | Tài khoản bị khóa sau ngày làm việc cuối; Chủ tịch hoặc Quản trị hệ thống có thể mở lại |
| Phần mềm kế toán | Cung cấp số dư tạm ứng, phải thu khác, lương, phải trả khác của nhân viên; nhận ngày nghỉ việc trong danh sách nhân sự |
| Việc chờ tôi duyệt | Hiện các đơn xin nghỉ việc đang chờ người dùng xử lý |
