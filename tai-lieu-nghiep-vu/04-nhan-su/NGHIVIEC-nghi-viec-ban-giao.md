# Nghỉ việc & bàn giao `NGHIVIEC`

> **Căn cứ:** Quy định Chủ tịch ngày 14/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/offboard.py` (ghi nghỉ việc trực tiếp: `app/services/hrmaster.py`) · **Cập nhật:** 22/12/2026

**Mô tả:** Nhân viên nộp đơn xin nghỉ việc trên phần mềm, kèm bản đơn viết tay đã ký và bảng kê khai phần mềm tự lập (tạm ứng còn nợ, thiết bị đang giữ, việc đang dở, phép còn lại). Trưởng bộ phận đồng ý và phân công người nhận bàn giao; HCNS thu hồi thiết bị và xác nhận đủ hồ sơ; Giám đốc phê duyệt. Hết ngày làm việc cuối, phần mềm tự khóa tài khoản, chuyển việc cho người nhận, xếp lại cấp dưới và chấm dứt hợp đồng lao động. Trường hợp không có đơn (sa thải, hết hạn hợp đồng…), HCNS ghi nghỉ việc trực tiếp và cũng phải chọn người nhận bàn giao.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên nộp đơn kèm bản đã ký"] --> B{"Trưởng bộ phận"}
    B -- "Không đồng ý" --> X(["Kết thúc"])
    B -- "Đồng ý, phân công bàn giao" --> C
    subgraph K["Kho thiết bị"]
        C["HCNS thu hồi thiết bị"]
    end
    C --> D{"HCNS rà hồ sơ"}
    D -- "Xác nhận đủ hồ sơ" --> E{"Giám đốc"}
    E -- "Không đồng ý" --> X
    E -- "Phê duyệt" --> F["Nhân viên làm việc đến hết ngày cuối"]
    F --> G(["Kết thúc"])
    H["HCNS ghi nghỉ việc trực tiếp"] --> F
```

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

**Ghi chú**

- Nhân viên rút đơn được ở cả ba trạng thái đang chờ.
- Bước HCNS xác nhận không có "Không đồng ý": hồ sơ thiếu thì HCNS chờ bổ sung.
- HCNS ghi nghỉ việc trực tiếp trong lúc đơn đang mở → đơn chuyển Đã phê duyệt nghỉ việc.
- Đơn đã đóng không mở lại được; muốn đổi ngày nghỉ thì rút đơn và nộp đơn mới.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ Trưởng bộ phận | Đơn vừa nộp, chờ Trưởng bộ phận đồng ý và phân công bàn giao | `mgr` | `resign_create()` |
| Đang bàn giao – chờ HCNS xác nhận | Nhân viên đang bàn giao, trả thiết bị, hoàn tạm ứng; HCNS rà hồ sơ | `handover` | `approve` |
| Chờ Giám đốc phê duyệt | HCNS đã xác nhận đủ hồ sơ | `dir` | `confirm` |
| Đã phê duyệt nghỉ việc | Phần mềm đã ghi ngày làm việc cuối; hết ngày đó tài khoản bị khóa và việc được bàn giao | `done` | `decide` · `close_request()` (HCNS ghi nghỉ việc trực tiếp) |
| Không đồng ý | Trưởng bộ phận hoặc Giám đốc không đồng ý, có ghi lý do | `rejected` | `reject` |
| Đã rút đơn | Nhân viên đã rút đơn | `withdrawn` | `withdraw` |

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
| Bàn giao tự động | Từ ngày sau ngày làm việc cuối | Xem R9; mỗi người nhận được một thông báo liệt kê việc mình nhận | `apply_one()` |
| Lịch sử | Mỗi thao tác | Lịch sử đơn và lịch sử hồ sơ nhân sự, công việc, phòng ban, hợp đồng | `log()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Mỗi nhân viên chỉ có một đơn xin nghỉ việc đang mở. Đang có đơn chưa xong thì bị chặn, phần mềm hướng dẫn rút đơn cũ rồi nộp lại. Chủ tịch không nộp đơn trên phần mềm.
- **R2** Người giữ từng bước phụ thuộc vào người xin nghỉ:

  | Bước | Người giữ |
  |---|---|
  | Trưởng bộ phận | Cấp trên trực tiếp (TOCHUC-R2), không tính Chủ tịch. Chưa có thì: nhân viên HCNS → Trưởng phòng HCNS; người khác (trừ Giám đốc khối, KTTH, Kế toán trưởng nhóm) → Giám đốc khối của công ty; không có ai → Chủ tịch |
  | HCNS xác nhận hồ sơ | Nhân viên HCNS phụ trách công ty của người xin nghỉ và Trưởng phòng HCNS. Người xin nghỉ là Trưởng phòng HCNS và không có ai khác thì mọi nhân viên HCNS; không có ai → Chủ tịch |
  | Giám đốc phê duyệt | Giám đốc khối của công ty. Người xin nghỉ là Giám đốc khối, KTTH hoặc Kế toán trưởng nhóm, hoặc công ty chưa có Giám đốc khối → Chủ tịch |

  - Chỉ người giữ bước hiện tại được xử lý. Người xin nghỉ không xử lý bước nào trên đơn của mình.
  - Chủ tịch chỉ xử lý khi chính mình giữ bước; không duyệt thay khi công ty đã có Giám đốc khối.
- **R3** Không đồng ý phải ghi lý do.
- **R4** Khi còn việc dở, việc đã giao hoặc cấp dưới, phải chọn người nhận tương ứng; chưa chọn thì bị chặn ngay ở ô đó. Người nhận phải đang làm việc và không phải người xin nghỉ.
- **R5** HCNS chỉ xác nhận được khi đủ năm mục; thiếu mục nào thì bị chặn và chỉ ra mục đó:

  | Mục | Đạt khi | Mã |
  |---|---|---|
  | Đơn xin nghỉ việc | Có bản đơn đã ký đính kèm và Trưởng bộ phận đã đồng ý | `don` |
  | Biên bản bàn giao công việc | Trưởng bộ phận đã lập kế hoạch bàn giao | `congviec` |
  | Biên bản thanh toán công nợ tạm ứng | Không còn tạm ứng chưa quyết toán, hoặc HCNS đã ghi cách xử lý (đã thu hồi, trừ vào kỳ lương cuối…) | `tamung` |
  | Chi phí cần thanh toán | Trưởng bộ phận đã ghi các khoản cần thanh toán / thu hồi | `chiphi` |
  | Biên bản bàn giao thiết bị, công cụ | Người xin nghỉ không còn giữ thiết bị nào; HCNS thu hồi hết ở Kho thiết bị, kể cả ghi nhận hỏng / mất | `congcu` |

- **R6** Thời hạn báo trước (số ngày tối thiểu phải báo trước theo loại hợp đồng) chỉ để cảnh báo, không chặn nộp hay duyệt; hai bên có thể thỏa thuận. Báo trước ít hơn luật định thì thông báo gửi Trưởng bộ phận ghi rõ số ngày đã báo trước và quy định.
- **R7** Công nợ của nhân viên lấy từ cả đề nghị tạm ứng trên TIMORI ONE lẫn sổ kế toán ở mọi công ty người đó làm: tạm ứng, phải thu khác (nhân viên còn nợ); lương, phải trả khác (công ty còn phải trả). Số liệu sổ kế toán có thể chậm tối đa 1 phút.
- **R8** Tài khoản bị khóa từ ngày sau ngày làm việc cuối (ngày cuối cùng còn làm việc). Tài khoản đã được Chủ tịch hoặc Quản trị hệ thống mở lại sau ngày đó thì không bị khóa lại, trừ khi HCNS khai ngày nghỉ việc mới.
- **R9** Hết ngày làm việc cuối, phần mềm bàn giao:
  - Việc đang giữ và vai trò phối hợp → người nhận việc dở. Việc giữ nguyên tiến độ, người nhận phải bấm nhận lại.
  - Việc đã giao cho người khác → người theo dõi. Việc con của việc vừa chuyển do người nhận việc gốc theo dõi.
  - Vị trí trưởng phòng và cấp trên trực tiếp → người thay quản lý.
  - Hợp đồng lao động đang hiệu lực chấm dứt tại ngày làm việc cuối.
  - Dòng nhiệm vụ tháng của người nghỉ giữ nguyên để cấp trên chấm điểm tháng cuối.
- **R10** Người nhận đã chọn không còn làm việc lúc bàn giao → giao cho cấp trên trực tiếp của người nghỉ, không có thì cho Chủ tịch. Áp dụng cả khi khai báo nghỉ việc trực tiếp được duyệt lúc người nhận đã không còn hợp lệ.
- **R11** Ghi nghỉ việc trực tiếp (không qua đơn):
  - Phải ghi lý do hoặc số quyết định; ngày làm việc cuối không trước ngày vào làm.
  - Phần mềm liệt kê những thứ còn treo và bắt chọn người nhận bàn giao như R4.
  - Nhân viên HCNS ghi thì phải được Trưởng phòng HCNS duyệt (xem HOSONS); Trưởng phòng HCNS, Chủ tịch ghi là có hiệu lực ngay.
  - Đơn xin nghỉ việc đang mở của người đó được đóng lại.
- **R12** Người đã nghỉ mà còn giữ thiết bị thì bảng lương có người đó không chốt được (xem THIETBI).

**Edge case**

*Khi nộp và duyệt*

- **E1** HCNS đã ghi nghỉ việc cho người này → nộp đơn bị chặn, phần mềm cho biết ngày làm việc cuối đã ghi.
- **E2** Tệp bị đổi đuôi (ví dụ tệp chạy được đổi thành .pdf) → phải bị từ chối. ⚠ Hiện chỉ kiểm tra đuôi tệp.
- **E3** Không lấy được số liệu từ sổ kế toán → hồ sơ hiện "Sổ kế toán chưa lấy được" kèm lỗi. ⚠ Hiện HCNS vẫn xác nhận được chỉ dựa vào tạm ứng trên TIMORI ONE, khoản nợ chỉ có trên sổ kế toán có thể bị bỏ sót.
- **E4** Hai người cùng xử lý một bước một lúc (ví dụ hai nhân viên HCNS cùng xác nhận) → chỉ lần đầu có hiệu lực. ⚠ Hiện có thể ghi hai lần và gửi thông báo trùng.
- **E5** Có hơn 500 đơn → danh sách "Tất cả" vẫn phải hiện đủ đơn người dùng được xem. ⚠ Hiện chỉ lấy 500 đơn mới nhất rồi mới lọc theo quyền.

*Sau phê duyệt*

- **E6** Giám đốc phê duyệt khi ngày làm việc cuối đã qua → lần kiểm tra kế tiếp khóa tài khoản và bàn giao ngay.
- **E7** Khóa tài khoản và bàn giao chạy khi có người đăng nhập, mở danh mục phòng ban, ghi nghỉ việc, hoặc phần mềm kế toán lấy danh sách nhân sự. ⚠ Hiện không có lịch chạy riêng: không có thao tác nào thì khóa và bàn giao chậm lại.
- **E8** Người nhận việc chính là người đã giao việc đó → việc thành việc tự theo dõi của người nhận.
- **E9** Đã ghi nghỉ việc nhưng thực tế là điều chuyển → HCNS lập điều chuyển; đến ngày hiệu lực, ngày nghỉ việc bị hủy (xem DIEUCHUYEN).

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người xin nghỉ | Xem trước bảng kê khai, tải mẫu đơn, nộp đơn, bổ sung tệp và rút đơn khi đơn đang chờ; xem trạng thái và hồ sơ đơn của mình (không xem danh sách người nhận và bảng nội bộ) | `user_id` |
| Trưởng bộ phận | Đồng ý (kèm phân công bàn giao và chi phí) hoặc không đồng ý ở bước Trưởng bộ phận; xem đơn của cấp dưới | `mgr` |
| Nhân viên HCNS | Xác nhận hồ sơ ở bước HCNS cho người thuộc công ty mình phụ trách; xem các đơn đó; ghi nghỉ việc trực tiếp (chờ Trưởng phòng HCNS duyệt) | `hr` |
| Trưởng phòng HCNS | Như nhân viên HCNS cho mọi công ty; ghi nghỉ việc trực tiếp có hiệu lực ngay; duyệt khai báo nghỉ việc của nhân viên HCNS | `hr_head` |
| Giám đốc khối | Phê duyệt hoặc không đồng ý ở bước Giám đốc cho người thuộc công ty mình; xem đơn của công ty mình | `director` |
| Chủ tịch | Xử lý bước khi chính mình là người giữ bước (R2); ghi nghỉ việc trực tiếp; xem tất cả | `chairman` |
| Quản trị hệ thống | Không dùng chức năng này | `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| └ Nghỉ phép › tab Xin nghỉ việc | Xem bảng kê khai, tải mẫu đơn, nộp, bổ sung tệp, rút đơn; đồng ý, xác nhận, phê duyệt, không đồng ý |
| **Nhân sự** | |
| └ Phòng ban & cấp trên | Ghi nghỉ việc trực tiếp (nút Nghỉ việc), chọn người nhận bàn giao |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người xin nghỉ | Nhân viên | Có cấp trên trực tiếp là trưởng phòng; chưa bị ghi nghỉ việc | test.nhanvien |
| Trưởng bộ phận | Nhân viên (là trưởng phòng) | Cấp trên trực tiếp của người xin nghỉ | test.truongbp |
| Người nhận việc dở, người theo dõi việc đã giao | Nhân viên | Cùng công ty, đang làm việc | test.nhanvien2 |
| HCNS xác nhận hồ sơ, thu hồi thiết bị | Nhân viên HCNS | Được giao công ty của người xin nghỉ (VHS) | test.hcns |
| Duyệt ghi nghỉ việc trực tiếp; xác nhận hồ sơ thay | Trưởng phòng HCNS | Phụ trách mọi công ty | test.truonghcns |
| Giám đốc phê duyệt | Giám đốc khối | Được giao công ty của người xin nghỉ | test.giamdoc |
| Người giữ bước khi không có ai khác (người xin nghỉ là Giám đốc khối, KTTH, Kế toán trưởng nhóm) | Chủ tịch | – | test.chutich |

**Kịch bản thử nhanh:**

1. Đăng nhập test.nhanvien → Công việc & Nghỉ phép › Nghỉ phép › tab Xin nghỉ việc → xem bảng kê khai, tải mẫu đơn → nộp đơn với ngày làm việc cuối cách hôm nay ít nhất vài tuần, đính kèm một tệp ảnh hoặc PDF.
2. Đăng nhập test.truongbp → Đề nghị › Việc chờ tôi duyệt → mở đơn → Đồng ý, chọn test.nhanvien2 nhận việc dở và theo dõi việc đã giao, ghi chi phí (có thể ghi "Không có").
3. Đăng nhập test.hcns → mở đơn từ Việc chờ tôi duyệt → kiểm tra đủ năm mục hồ sơ → Xác nhận (test.nhanvien không giữ thiết bị, không có tạm ứng nên mục thiết bị và tạm ứng đạt sẵn).
4. Đăng nhập test.giamdoc → Việc chờ tôi duyệt → Phê duyệt. Kết quả: hồ sơ test.nhanvien có ngày nghỉ việc; tài khoản vẫn dùng được tới hết ngày làm việc cuối.
5. Thử không đồng ý: test.nhanvien2 nộp đơn, test.truongbp không đồng ý có ghi lý do → đơn kết thúc, hồ sơ không đổi.

Lưu ý: đừng chọn ngày làm việc cuối là hôm nay hoặc ngày đã qua. Đơn đã được phê duyệt thì sau ngày làm việc cuối test.nhanvien bị khóa và việc của test.nhanvien được chuyển cho test.nhanvien2; muốn dùng lại tài khoản thì nhờ test.chutich hoặc test.it mở lại (R8).
