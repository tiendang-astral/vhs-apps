# Bảng lương `BANGLUONG`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 20/11/2026 và các bổ sung đến 20/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/paysheet.py`, `paycalc.py`, `accpayroll.py`, `app/modules/payroll.py`; `Timori-ke-toan-app/payroll.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Mỗi tháng, HCNS lập bảng lương cho từng công ty trên TIMORI ONE: chấm công, lấy ngày nghỉ đã duyệt và tạm ứng lương đã chi; phần mềm tự tính bảo hiểm, thuế TNCN và thực lĩnh từng người. Kế toán viên công ty kiểm tra xong thì bảng lương thành một chứng từ Thanh toán lương đi duyệt chi theo tuyến. Duyệt xong, phần mềm tự gửi bảng lương sang phần mềm kế toán để ghi sổ chi phí lương; Ngân quỹ chi lương cho từng người. Thông tin lương của từng nhân viên (lương, phụ cấp, người phụ thuộc, tài khoản nhận lương…) cũng khai và duyệt ở đây.

**Yêu cầu kỹ thuật:** Mỗi công ty mỗi tháng chỉ có một bảng lương. Bản scan cam kết 08/CK-TNCN mỗi tệp tối đa 10 MB. Tham số tính lương (lương tối thiểu vùng, mức giảm trừ, biểu thuế…) có ngày hiệu lực và được chốt vào bảng lương lúc lập. Chưa có số liệu về khối lượng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["HCNS lập bảng lương, chấm công"] --> B{"Kế toán viên kiểm tra"}
    B -- "Trả lại" --> A
    B -- "Kiểm tra xong" --> C
    subgraph CT["Chứng từ thu chi – Thanh toán lương"]
        C{"Duyệt chi theo tuyến"} -- "Đồng ý" --> D["Ngân quỹ chi lương"]
    end
    C -- "Từ chối" --> A
    D --> E(["Kết thúc"])
```

HCNS lập bảng lương của một công ty cho một tháng. Phần mềm tự đưa vào mọi người đang làm việc tại công ty trong tháng và chấm sẵn công các ngày làm việc. HCNS sửa chấm công, bấm lấy ngày nghỉ đã duyệt và tạm ứng lương đã chi, nhập thưởng, khấu trừ, rồi chọn tài khoản và ngày chi trả để gửi kế toán viên kiểm tra. Kế toán viên trả lại kèm lý do, hoặc bấm kiểm tra xong; khi đó phần mềm lập một chứng từ Thanh toán lương cho cả bảng và đưa vào tuyến duyệt chi. Khi chứng từ được duyệt tới bước Ngân quỹ, phần mềm gửi bảng lương sang phần mềm kế toán ghi sổ chi phí lương. Ngân quỹ chi xong thì bảng lương chuyển sang Đã chi lương. Bị từ chối ở bất kỳ bước nào của tuyến duyệt chi, bảng lương trở về HCNS sửa và gửi lại.

**Tuyến duyệt**

Bảng lương qua kế toán viên kiểm tra, sau đó tuyến duyệt chi phụ thuộc vào tổng thực lĩnh của bảng lương (chi tiết từng bước ở tài liệu CHUNGTU):

| Tổng thực lĩnh | Các bước duyệt | Mã |
|---|---|---|
| Đến 200 triệu đồng | Kế toán viên kiểm tra → KTTH → Kế toán trưởng nhóm → CFO → Giám đốc khối → Ngân quỹ chi | `check → chk → ktt → ctl → dir → pay` |
| Trên 200 triệu đồng | Kế toán viên kiểm tra → KTTH → Kế toán trưởng nhóm → CFO → KSNB → Giám đốc khối → Chủ tịch → Ngân quỹ chi | `check → chk → ktt → ctl → pre → dir → chair → pay` |

- Ngưỡng 200 triệu là ngưỡng riêng cho lương, đặt trong cấu hình phần mềm.
- Công ty chưa có Kế toán trưởng nhóm thì bỏ bước Kế toán trưởng nhóm; chưa có Giám đốc khối thì Chủ tịch duyệt thay.

Thông tin lương của từng nhân viên đi theo tuyến riêng:

| Người khai | Các bước duyệt | Mã |
|---|---|---|
| Nhân viên HCNS | Trưởng phòng HCNS → KTTH → Giám đốc khối | `hrh → ktth → dir` |
| Trưởng phòng HCNS | KTTH → Giám đốc khối | `ktth → dir` |
| Chủ tịch | Không cần duyệt; có hiệu lực ngay | – |
| Thông tin lương của Chủ tịch | Trưởng phòng HCNS khai, có hiệu lực ngay | – |

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "HCNS đang lập" as draft
    state "Chờ kế toán viên kiểm tra" as check
    state "Đang duyệt chi" as approving
    state "Đã duyệt – chờ chi" as approved
    state "Đã chi lương" as paid
    state "Bị trả lại – HCNS sửa" as rejected
    [*] --> draft: Lập
    draft --> check: Gửi kiểm tra
    check --> rejected: Kế toán viên trả lại
    check --> approving: Kiểm tra xong
    approving --> approved: Duyệt tới bước Ngân quỹ
    approving --> rejected: Bị từ chối
    approved --> paid: Ngân quỹ chi
    approved --> rejected: Bị từ chối ở bước chi
    rejected --> check: Gửi lại
    draft --> [*]: Xoá
    paid --> [*]
```

Chỉ bảng lương nháp chưa gửi lần nào mới xoá được. Bảng lương bị trả lại được sửa rồi gửi lại; mỗi lần kế toán viên kiểm tra xong là một chứng từ Thanh toán lương mới.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| HCNS đang lập | HCNS đang chấm công, nhập số liệu | `draft` |
| Chờ kế toán viên kiểm tra | HCNS đã gửi, chờ kế toán viên của công ty kiểm tra | `check` |
| Đang duyệt chi | Chứng từ Thanh toán lương đang đi tuyến duyệt chi | `approving` |
| Đã duyệt – chờ chi | Đã duyệt xong, chờ Ngân quỹ chi; bảng lương được gửi sang phần mềm kế toán ghi sổ | `approved` |
| Đã chi lương | Ngân quỹ đã chi và ghi sổ chứng từ | `paid` |
| Bị trả lại – HCNS sửa | Kế toán viên trả lại hoặc người duyệt chi từ chối; HCNS sửa và gửi lại | `rejected` |

## 3. Input & Output

**Input** – thông tin HCNS nhập cho bảng lương:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty HCNS được giao; Trưởng phòng HCNS chọn được mọi công ty | `company_id` |
| Kỳ lương | Có | Tháng, dạng năm-tháng; mỗi công ty mỗi tháng một bảng | `period` |
| Công chuẩn | Không | 1 đến 31; mặc định là số ngày thứ Hai đến thứ Sáu trong tháng | `std_days` |
| Tỷ lệ bảo hiểm tai nạn lao động – bệnh nghề nghiệp | Không | 0 đến 1%; mặc định 0,5% | `tnld_rate` |
| Trích kinh phí công đoàn 2% | Không | HCNS tick thì doanh nghiệp trích; không tự trích | `kpcd` |
| Lý do lập thay | Khi Trưởng phòng HCNS lập hoặc gửi thay | Ít nhất 10 ký tự; chỉ bắt buộc khi công ty có nhân viên HCNS khác | `behalf_reason` |
| Chấm công theo ngày | Không | Đủ số ngày của tháng; chỉ nhận ký hiệu trong bảng ký hiệu chấm công | `marks` |
| Ngày công | Không | Tự tính từ chấm công; nhập tay khi không chấm theo ngày | `work_days` |
| Lương cơ bản, thu nhập năng suất, các phụ cấp, lương đóng BH, số người phụ thuộc | Không | Lấy sẵn từ thông tin lương, sửa được trên dòng | `base_salary` · `perf_salary` · `allow_*` · `ins_salary` · `dependents` |
| % KPI | Không | 0 đến 200%; mặc định 100% | `kpi_pct` |
| Thưởng | Không | Số tiền không âm | `bonus` |
| % hưởng lương | Không | Chỉ cho người thử việc, 85% đến 100% (Bộ luật Lao động Điều 26) | `pay_pct` |
| Trừ tạm ứng công tác | Không | Không vượt dư tạm ứng còn trừ được | `advance_deduct` |
| Khấu trừ khác | Không | Lớn hơn 0 thì phải ghi lý do (Bộ luật Lao động Điều 127) | `other_deduct` · `note` |
| Không tính lương kỳ này | Không | Ghi lý do ít nhất 5 ký tự (ví dụ lương tính ở công ty khác) | `excluded` |
| Tài khoản chi trả | Khi gửi | Tài khoản tiền của chính công ty | `pay_account_id` |
| Ngày chi trả | Khi gửi | Ngày hợp lệ | `pay_date` |

Thông tin lương của từng nhân viên (HCNS khai, qua duyệt):

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Loại hợp đồng | Có | Xem bảng Theo loại; phải khớp khai báo thử việc đã duyệt ở hồ sơ nhân sự | `contract` |
| Đóng bảo hiểm bắt buộc, cư trú, đoàn viên công đoàn | Không | Có / Không; cư trú mặc định Có | `insured` · `resident` · `union_member` |
| Vùng lương tối thiểu | Không | Vùng 1 đến 4 | `region` |
| Lương cơ bản, thu nhập năng suất, phụ cấp ăn trưa, điện thoại, phụ cấp chịu thuế, phụ cấp khác không chịu thuế | Không | Số tiền không âm | `base_salary` · `perf_salary` · `allow_meal` · `allow_phone` · `allow_tax` · `allow_nontax` |
| Lương đóng BH | Không | Phải khớp mức đóng đã duyệt (xem BHXH) | `ins_salary` |
| Người phụ thuộc | Không | 0 đến 30 | `dependents` |
| Chấm công | Không | Có chấm công, hoặc không chấm công (tính đủ công cả tháng) | `attendance` |
| MST / CCCD | Không | Không trùng với người khác | `tax_code` |
| Số tài khoản nhận lương, ngân hàng | Không | Chỉ gồm 6 đến 20 chữ số; có số tài khoản thì phải chọn ngân hàng; không trùng tài khoản của nhân viên khác hay của đối tác | `bank_account` · `bank_name` |
| Mã số BHXH | Không | 12 chữ số (số định danh) hoặc 10 chữ số (mã cũ) | `si_no` |
| Cam kết 08/CK-TNCN | Không | Bật thì phải có bản scan đã ký (PDF hoặc ảnh, tối đa 10 MB) và năm cam kết (năm trước, năm nay hoặc năm sau). Đổi năm phải có bản scan mới | `commitment` · `commit_file_id` · `commit_year` |

**Theo loại** – điểm khác nhau giữa các loại hợp đồng khi tính lương:

| | HĐLĐ từ 3 tháng hoặc không thời hạn | Thử việc | HĐLĐ từ 1 đến dưới 3 tháng | Dưới 1 tháng, khoán việc, cộng tác viên |
|---|---|---|---|---|
| Mã loại | `HDLD` | `THU_VIEC` | `NGAN_HAN` | `KHONG` |
| Đóng bảo hiểm bắt buộc | Có | Không | Có | Không |
| Thuế TNCN (người cư trú) | Biểu luỹ tiến sau giảm trừ | Khấu trừ 10% | Khấu trừ 10% | Khấu trừ 10% |
| % hưởng lương | 100% | 85% đến 100%; tháng hết thử việc tính bình quân theo ngày | 100% | 100% |
| Khi hết thử việc | – | Từ tháng hết thử việc tự tính là HĐLĐ, đóng bảo hiểm theo mức đã duyệt | – | – |

**Cách tính** – phần mềm tính cho từng dòng như sau:

| Khoản | Cách tính | Mã |
|---|---|---|
| Tỷ lệ công | Ngày công chia công chuẩn, tối đa 3 lần. Ngày công gồm ngày làm, nghỉ có lương, lễ tết; đi làm ngày lễ được cộng thêm 300% | `ratio` · `tally()` |
| Lương | Lương cơ bản × tỷ lệ công × % hưởng lương | `salary` |
| Năng suất, ăn trưa, điện thoại | Mức tháng × tỷ lệ công × % hưởng lương (năng suất nhân thêm % KPI) | `perf` · `meal` · `phone` |
| Phụ cấp cố định | Mức tháng × tỷ lệ công, tối đa bằng mức tháng (làm thêm không cộng) | `atax` · `antax` |
| Tổng thu nhập | Các khoản trên cộng thưởng | `gross` |
| Bảo hiểm người lao động trừ | BHXH 8%, BHYT 1,5% trên lương đóng BH (tối đa 20 lần mức tham chiếu); BHTN 1% (tối đa 20 lần lương tối thiểu vùng). Không đóng tháng nghỉ không lương hoặc hưởng BHXH từ 14 ngày | `e_bhxh` · `e_bhyt` · `e_bhtn` |
| Bảo hiểm doanh nghiệp đóng | BHXH 17%, tai nạn lao động theo tỷ lệ trên bảng, BHYT 3%, BHTN 1%; kinh phí công đoàn 2% khi được tick | `c_bhxh` · `c_tnld` · `c_bhyt` · `c_bhtn` · `c_kpcd` |
| Đoàn phí | Đoàn viên: 0,5% lương đóng BH, tối đa 10% mức tham chiếu | `union_fee` |
| Thu nhập chịu thuế | Tổng thu nhập trừ phần không chịu thuế (ăn trưa trong mức miễn, điện thoại, phụ cấp không chịu thuế) | `tnct` |
| Thuế TNCN | Người không cư trú: 20%. HĐLĐ: luỹ tiến 5 bậc trên thu nhập chịu thuế trừ giảm trừ bản thân 15,5 triệu, mỗi người phụ thuộc 6,2 triệu và bảo hiểm người lao động. Loại khác: 10% khi thu nhập chịu thuế từ 2 triệu (từ 01/7/2026 là 5 triệu), trừ người có cam kết 08 | `pit` |
| Thực lĩnh | Tổng thu nhập trừ bảo hiểm người lao động, đoàn phí, thuế, trừ tạm ứng công tác, khấu trừ khác, tạm ứng lương đã chi | `net` |

Mức miễn thuế tiền ăn trưa là 730.000 đồng, từ 01/7/2026 là 1.200.000 đồng; mức tham chiếu từ 01/7/2026 là 2.530.000 đồng; lương tối thiểu vùng 2026 là 5.310.000 / 4.730.000 / 4.140.000 / 3.700.000 đồng. Biểu luỹ tiến: đến 10 triệu 5%, đến 30 triệu 10%, đến 60 triệu 20%, đến 100 triệu 30%, trên 100 triệu 35%.

**Hạch toán ở phần mềm kế toán** – khi nhận bảng lương đã duyệt, phần mềm kế toán ghi một chứng từ hạch toán tiền lương, bảo hiểm vào ngày cuối kỳ lương:

| Nội dung | Nợ | Có |
|---|---|---|
| Tổng thu nhập từng người | Tài khoản chi phí lương của nhân viên (mặc định 6421) | 334 |
| Bảo hiểm người lao động trừ | 334 | 3383, 3384, 3386 |
| Thuế TNCN khấu trừ | 334 | 3335 |
| Đoàn phí | 334 | 3388 |
| Trừ tạm ứng công tác | 334 | 141 |
| Khấu trừ khác | 334 | 1388 |
| Bảo hiểm doanh nghiệp đóng, kinh phí công đoàn | Tài khoản chi phí lương | 3383, 3384, 3386, 3382 |

Khi Ngân quỹ chi, chứng từ chi ghi trả lương từng người (Nợ 334, Có 111 hoặc 112) theo luồng của tài liệu CHUNGTU.

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Danh sách kiểm tra | Mỗi khi mở bảng lương đang lập hoặc chờ kiểm tra | Mức Lỗi chặn gửi; mức Cảnh báo và Thông tin để HCNS, kế toán viên xem (R10) | `checks()` |
| Cờ cho người duyệt | Mỗi khi mở bảng lương | Người mới, vừa đổi tài khoản nhận lương, lương lệch hơn 10% so với tháng trước, đã nghỉ trước tháng lương, chưa có hoặc trùng tài khoản nhận lương | `_flags()` |
| Thông báo chờ kiểm tra | Khi HCNS gửi | Kế toán viên của công ty | `_notify()` |
| Chứng từ Thanh toán lương | Khi kế toán viên kiểm tra xong | Một chứng từ cho cả bảng, kèm danh sách từng người và ghi chú cho người duyệt (người cần kiểm tra, người không tính lương kỳ này, thưởng, tạm ứng) | `doc_payroll` |
| Bảng lương gửi phần mềm kế toán | Khi chứng từ duyệt tới bước Ngân quỹ; gửi lại nếu lần trước lỗi | Phần mềm kế toán ghi sổ chi phí lương và báo lại số chứng từ | `_export_one()` · `acc_status` |
| Ước tính lương một tháng đủ công | Khi xem thông tin lương | HCNS xem đủ; nhân viên chỉ xem tổng thu nhập, bảo hiểm trừ, thuế và thực lĩnh của mình | `_profile_extra()` · `my_profile()` |
| Ghi nhận tăng lương | Khi thông tin lương được duyệt với lương cơ bản cộng năng suất cao hơn trước | Dashboard HCNS, mục khen thưởng – tăng lương | `auto_raise()` |
| Nhắc cam kết 08 | 7 ngày trước 31/12, hoặc khi HCNS bấm nhắc | HCNS và từng người có cam kết | `commit_remind()` · `commit_notify()` |
| Lịch sử | Mỗi thao tác | Ai làm, lúc nào, ghi chú | `pay_events` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Mỗi công ty mỗi tháng chỉ có một bảng lương.
- **R2** Bảng lương gồm mọi người có hồ sơ nhân sự thuộc công ty đang làm việc trong tháng. Người không tính lương tại công ty kỳ này phải được đánh dấu kèm lý do.
- **R3** Chỉ sửa bảng lương khi đang ở HCNS đang lập hoặc Bị trả lại. Hai người cùng sửa thì người lưu sau bị chặn và phải tải lại.
- **R4** Trưởng phòng HCNS lập hoặc gửi thay khi công ty có nhân viên HCNS phải ghi lý do.
- **R5** Tham số tính lương được chốt theo ngày cuối kỳ lương vào lúc lập bảng.
- **R6** Ngày nghỉ lấy theo đơn nghỉ đã duyệt. Ngày chấm nghỉ có lương mà không có đơn đã duyệt bị tính nghỉ không lương; đơn đang chờ duyệt thì giữ nguyên chờ kết quả; đơn bị từ chối mà vẫn nghỉ thì tính không lương và ghi "Nghỉ không được đồng ý".
- **R7** Tạm ứng lương đã chi trong tháng (từ Đề nghị tạm ứng lương) được trừ vào thực lĩnh; lấy lại nhiều lần vẫn đúng.
- **R8** Trừ tạm ứng công tác không được vượt dư tạm ứng đã ghi sổ của người đó tại công ty, trừ đi phần đang nằm trên bảng lương khác chưa chi xong.
- **R9** Lương đóng BH trên bảng phải khớp mức đóng đã duyệt ở hồ sơ nhân sự theo đúng tháng; người đang thử việc phải để hợp đồng thử việc (xem BHXH).
- **R10** Bảng lương còn Lỗi thì không gửi được. Lỗi gồm: người đang làm việc chưa có trong bảng; người nghỉ việc còn giữ thiết bị chưa bàn giao; lệch khai báo bảo hiểm đã duyệt; chưa có thông tin lương; lương đóng BH thấp hơn lương tối thiểu vùng; lương thử việc dưới 85%; khấu trừ khác chưa ghi lý do; trừ tạm ứng vượt dư; thực lĩnh âm.
- **R11** Người gửi không tự kiểm tra bảng lương của mình. Kế toán viên trả lại phải ghi lý do.
- **R12** Tài khoản chi trả phải là tài khoản tiền của chính công ty.
- **R13** Thông tin lương HCNS khai chỉ có hiệu lực khi duyệt xong; bảng lương đang lập vẫn dùng số cũ.
- **R14** Mỗi tài khoản nhận lương và mỗi MST / CCCD chỉ thuộc một nhân viên. Tài khoản nhận lương không được trùng tài khoản của đối tác, trừ khi đối tác đó chính là nhân viên này.
- **R15** Cam kết 08/CK-TNCN chỉ có giá trị trong năm cam kết; sang năm mới phải có bản cam kết mới hoặc bỏ chọn.
- **R16** Phần mềm kế toán chỉ nhận bảng lương đã duyệt ở TIMORI ONE; từ khi chuyển sang lập ở TIMORI ONE, phần mềm kế toán không cho lập bảng lương và không cho sửa thông tin lương nữa.
- **R17** Chủ tịch luôn tính đủ công, không chấm công.
- **R18** Mọi thao tác trên bảng lương đều được ghi vào lịch sử.

**Edge case**

*Khi lập và gửi*

- **E1** Người được điều chuyển công ty trong tháng → mỗi công ty tính theo khoảng ngày làm ở công ty đó, với mã nhân viên của công ty đó. Đi rồi về lại cùng công ty trong một tháng vẫn chỉ một dòng.
- **E2** Người làm việc ở công ty nhưng lương tính ở nơi khác → HCNS bấm "Không tính lương kỳ này" và ghi lý do; không còn bị chặn, kế toán viên và người duyệt vẫn thấy cảnh báo (R2).
- **E3** Nhân viên chưa có thông tin lương ở TIMORI ONE → khi lập bảng, phần mềm thử lấy thông tin lương đang có ở phần mềm kế toán cho những người chưa có; vẫn chưa có thì báo Lỗi (R10).
- **E4** Thông tin lương được duyệt sau khi đã lập bảng → dòng trên bảng giữ số cũ; HCNS sửa tay trên dòng, hoặc xoá dòng rồi bấm "Thêm nhân viên còn thiếu" để lấy số mới (R13).
- **E5** Kho thiết bị bị lỗi khi kiểm tra thiết bị chưa bàn giao → phần mềm báo Lỗi để chặn chốt lương cho an toàn.
- **E6** Bảng lương không trích kinh phí công đoàn mà có người đóng bảo hiểm → cảnh báo để hỏi kế toán trưởng trước khi gửi.
- **E7** Trừ tạm ứng công tác quá 30% thực lĩnh → cảnh báo cần thoả thuận của người lao động (Bộ luật Lao động Điều 102).

*Khi kiểm tra, duyệt chi và ghi sổ*

- **E8** Công ty chỉ có KTTH, không có kế toán viên → KTTH vẫn kiểm tra được. ⚠ Hiện thông báo "Bảng lương chờ kiểm tra" chỉ gửi kế toán viên, KTTH không được báo.
- **E9** Hai kế toán viên cùng bấm "Kiểm tra xong" một lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện phần mềm chưa chặn trường hợp này nên có thể lập ra hai chứng từ Thanh toán lương cho cùng một bảng lương.
- **E10** Phần mềm kế toán chưa kết nối hoặc lỗi khi gửi bảng lương → bảng lương ghi "chưa ghi sổ được"; phần mềm gửi lại ở lần đồng bộ sau.
- **E11** Phần mềm kế toán chưa có nhân viên trên bảng lương → bên đó đồng bộ hồ sơ nhân sự rồi thử lại; vẫn thiếu thì từ chối nhận và báo tên người thiếu.
- **E12** Tháng đó phần mềm kế toán đã có bảng lương lập riêng đang duyệt hoặc đã ghi sổ, hoặc kỳ đã khoá sổ → phần mềm kế toán từ chối nhận.
- **E13** Bị từ chối sau khi phần mềm kế toán đã ghi sổ (ví dụ Ngân quỹ trả lại ở bước chi) → phần mềm kế toán huỷ chứng từ lương để chờ bản duyệt lại; nếu kỳ đã khoá sổ thì giữ nguyên chứng từ, ghi nhật ký để Kế toán trưởng xử lý.
- **E14** HCNS sửa và gửi lại sau khi bị từ chối → phần mềm kế toán thay bảng cũ bằng bản mới.

*Thông tin lương*

- **E15** Người đang có thay đổi thông tin lương chờ duyệt → bảng lương cảnh báo "đang dùng số cũ".
- **E16** Số tài khoản có ghi kèm tên ngân hàng hoặc chữ → phần mềm chặn, chỉ nhận chữ số (R14).
- **E17** Người đã có cam kết 08 từ trước nhưng chưa có bản scan → không bị chặn khi sửa mục khác; danh sách ghi "Cam kết 08 chưa có bản scan".

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Nhân viên HCNS | Lập, sửa, gửi, xoá bảng lương nháp của công ty mình được giao; khai thông tin lương (chờ duyệt); đính kèm bản cam kết 08 | `hr` |
| Trưởng phòng HCNS | Như nhân viên HCNS, cho mọi công ty (lập thay phải ghi lý do); duyệt bước Trưởng phòng HCNS của thông tin lương; khai thông tin lương của Chủ tịch; lấy thông tin lương từ phần mềm kế toán | `hr_head` |
| Kế toán viên, KTTH | Kiểm tra bảng lương của công ty mình: trả lại hoặc kiểm tra xong. KTTH còn duyệt bước KTTH của thông tin lương | `staff` · `chief_accountant` |
| Giám đốc khối | Xem bảng lương công ty mình; duyệt bước cuối của thông tin lương | `director` |
| Kế toán trưởng nhóm | Xem bảng lương công ty mình | `group_chief` |
| Chủ tịch | Xem mọi bảng lương; sửa thẳng thông tin lương; chọn công ty nhận lương của mình; lấy thông tin lương từ phần mềm kế toán | `chairman` |
| CFO, Kiểm soát nội bộ | Xem mọi bảng lương | `cfo` · `auditor` |
| Người duyệt chi, Ngân quỹ | Duyệt, từ chối, chi theo tuyến của chứng từ Thanh toán lương (xem CHUNGTU) | – |
| Nhân viên | Xem ước tính tổng thu nhập, bảo hiểm trừ, thuế và thực lĩnh của chính mình; không xem lương cơ bản, phụ cấp | – |
| Quản trị hệ thống | Không xem bảng lương và số liệu lương | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| HCNS | Hành chính nhân sự | `hr` · `hr_head` |
| Công chuẩn | Số ngày công đủ của tháng dùng để tính tỷ lệ công | `std_days` |
| Thông tin lương | Lương, phụ cấp, người phụ thuộc, tài khoản nhận lương… của từng nhân viên | `pay_profiles` |
| Thực lĩnh | Số tiền nhân viên được nhận sau mọi khoản trừ | `net` |
| Mức tham chiếu | Mức Nhà nước công bố, dùng làm trần lương đóng BHXH, BHYT (thay lương cơ sở) | `ref` |
| Cam kết 08 | Mẫu 08/CK-TNCN: người chỉ có thu nhập ở một nơi, dưới mức chịu thuế, cam kết để không bị khấu trừ 10% | `commitment` |
| KPCĐ | Kinh phí công đoàn 2% doanh nghiệp đóng | `c_kpcd` |
| TNCN | Thu nhập cá nhân | `pit` |
| Dư tạm ứng | Số tạm ứng công tác người đó còn nợ công ty | `outstanding_advance()` |
| Chứng từ Thanh toán lương | Chứng từ chi lập từ bảng lương để duyệt chi và chi tiền | `doc_payroll` |
| Ghi sổ | Kế toán đã ghi chứng từ vào sổ sách | `posted` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Hồ sơ nhân sự | Cung cấp danh sách nhân viên theo công ty trả lương, ngày vào làm, thử việc, ngày nghỉ việc |
| Thang lương & mức đóng BHXH | Cung cấp mức đóng bảo hiểm đã duyệt theo tháng; bảng lương phải khớp mức này |
| Nghỉ phép | Cung cấp đơn nghỉ đã duyệt, chờ duyệt, bị từ chối trong tháng để điền chấm công |
| Đề nghị tạm ứng / thanh toán | Cung cấp tạm ứng lương đã chi trong tháng và dư tạm ứng công tác để trừ vào lương |
| Chứng từ thu chi | Nhận chứng từ Thanh toán lương, đưa qua tuyến duyệt chi và Ngân quỹ chi; báo lại cho bảng lương khi duyệt, từ chối, đã chi. Nộp bảo hiểm, thuế TNCN cho Nhà nước lập ở Thanh toán đối tác |
| Phần mềm kế toán | Nhận bảng lương đã duyệt để ghi sổ chi phí lương, bảo hiểm, thuế; cung cấp thông tin lương cũ một lần khi chuyển sang |
| Kho thiết bị | Cho biết người nghỉ việc còn giữ thiết bị chưa bàn giao để chặn chốt lương |
| Dashboard Hành chính nhân sự | Hiện tổng hợp trả lương, bảo hiểm và các lần tăng lương |
