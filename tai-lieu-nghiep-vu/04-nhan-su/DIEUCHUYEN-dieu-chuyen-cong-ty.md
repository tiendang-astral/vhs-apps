# Điều chuyển công ty `DIEUCHUYEN`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 02/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/transfer.py` (phần phần mềm kế toán nhận điều chuyển: `Timori-ke-toan-app/payroll.mjs`) · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Hành chính nhân sự lập đề nghị chuyển một nhân viên sang công ty khác trong Group, kèm số quyết định và ngày hiệu lực. Đề nghị đi qua Trưởng phòng HCNS, Giám đốc khối của công ty cũ, Giám đốc khối của công ty mới và Chủ tịch. Đến ngày hiệu lực, phần mềm tự đổi mã nhân viên, phòng ban, chức danh theo công ty mới, báo phần mềm kế toán và giao các việc còn lại (bảo hiểm xã hội, quyết toán công nợ, quyền đăng nhập) cho người phụ trách.

**Yêu cầu kỹ thuật:** Ngày hiệu lực được lùi tối đa 2 tháng so với hôm nay. Kiểm tra công nợ ở phần mềm kế toán chờ tối đa 6 giây. Chưa có số liệu về khối lượng đề nghị.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["HCNS lập đề nghị, gửi"] --> B{"Duyệt theo tuyến"}
    B -- "Trả lại" --> A
    B -- "Duyệt xong, đến ngày hiệu lực" --> D
    B -- "Duyệt xong, đến ngày hiệu lực" --> E
    B -- "Duyệt xong, đến ngày hiệu lực" --> F
    subgraph V["Việc phát sinh sau điều chuyển"]
        D["HCNS báo giảm / tăng BHXH"]
        E["KTTH công ty cũ quyết toán công nợ"]
        F["Chủ tịch chỉnh công ty phụ trách trên tài khoản"]
    end
    D --> G(["Kết thúc"])
    E --> G
    F --> G
```

HCNS chọn nhân viên, công ty mới, ngày hiệu lực và số quyết định rồi gửi duyệt. Đề nghị lần lượt qua các bước trong tuyến duyệt (bảng dưới). Trên màn hình duyệt, phần mềm liệt kê những việc người này còn dở ở công ty cũ để người duyệt cân nhắc. Ở bất kỳ bước nào, người duyệt đều có thể trả lại để HCNS sửa và gửi lại. Khi duyệt xong, nếu ngày hiệu lực đã đến thì phần mềm điều chuyển ngay; nếu chưa thì chờ đến ngày đó. Sau khi điều chuyển, phần mềm giao ba việc cho HCNS, KTTH công ty cũ và Chủ tịch; mỗi người đánh dấu xong việc của mình trên đề nghị.

**Tuyến duyệt**

Tuyến duyệt gồm tối đa bốn bước theo thứ tự cố định; bước nào không có người giữ thì bỏ qua:

| Bước | Người duyệt | Khi nào bỏ qua | Mã |
|---|---|---|---|
| 1 | Trưởng phòng HCNS | Không có Trưởng phòng HCNS nào khác ngoài người lập | `hrh` |
| 2 | Giám đốc khối của công ty cũ | Công ty cũ chưa có Giám đốc khối | `dir_from` |
| 3 | Giám đốc khối của công ty mới | Công ty mới chưa có Giám đốc khối, hoặc Giám đốc khối của công ty mới cũng chính là người đã duyệt ở bước 2 | `dir_to` |
| 4 | Chủ tịch | Không bao giờ bỏ qua | `chair` |

- Chủ tịch được duyệt ở bất kỳ bước nào, và lần duyệt của Chủ tịch luôn là lần duyệt cuối.
- Đề nghị do Chủ tịch lập không cần duyệt: gửi là đã duyệt.
- Người lập và chính người được điều chuyển không bao giờ là người duyệt.

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ Trưởng phòng HCNS" as hrh
    state "Chờ Giám đốc khối công ty cũ" as dir_from
    state "Chờ Giám đốc khối công ty mới" as dir_to
    state "Chờ Chủ tịch" as chair
    state "Đã duyệt – chờ ngày hiệu lực" as approved
    state "Đã điều chuyển" as done
    state "Bị trả lại" as returned
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> hrh: Gửi
    hrh --> dir_from: Duyệt
    dir_from --> dir_to: Duyệt
    dir_to --> chair: Duyệt
    chair --> approved: Duyệt
    approved --> done: Đến ngày hiệu lực
    chair --> returned: Trả lại
    returned --> hrh: Gửi lại
    draft --> cancelled: Hủy
    done --> [*]
    cancelled --> [*]
```

Sơ đồ thể hiện tuyến đủ bốn bước. Khi một bước bị bỏ qua, đề nghị chuyển thẳng tới bước kế tiếp; khi Chủ tịch duyệt ở bước bất kỳ, đề nghị chuyển thẳng sang Đã duyệt. Ở mọi bước đang chờ duyệt, người duyệt có thể trả lại. Người lập hủy được khi đề nghị ở Nháp hoặc Bị trả lại; Chủ tịch hủy được ở mọi trạng thái trừ Đã điều chuyển.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | HCNS đang soạn, chưa gửi | `draft` |
| Chờ Trưởng phòng HCNS | Đang chờ Trưởng phòng HCNS duyệt | `hrh` |
| Chờ Giám đốc khối công ty cũ | Đang chờ Giám đốc khối của công ty nhân viên đang làm | `dir_from` |
| Chờ Giám đốc khối công ty mới | Đang chờ Giám đốc khối của công ty nhận nhân viên | `dir_to` |
| Chờ Chủ tịch | Đang chờ Chủ tịch duyệt cuối | `chair` |
| Đã duyệt – chờ ngày hiệu lực | Đã duyệt xong, ngày hiệu lực chưa đến | `approved` |
| Đã điều chuyển | Phần mềm đã chuyển nhân viên sang công ty mới; còn theo dõi ba việc phát sinh | `done` |
| Bị trả lại | Người duyệt đã trả lại; HCNS sửa rồi gửi lại | `returned` |
| Đã hủy | Đề nghị bị hủy, không mở lại được | `cancelled` |

## 3. Input & Output

**Input** – thông tin HCNS nhập vào đề nghị:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Nhân viên | Có | Người đang làm việc và đã có mã nhân viên; hoặc người đã khai nghỉ việc trong vòng 400 ngày, hoặc đã bị khóa tài khoản (xem E1). Không chọn được Chủ tịch, Quản trị hệ thống, hồ sơ đã gộp | `user_id` |
| Công ty mới | Có | Khác công ty hiện tại của nhân viên | `to_company_id` |
| Phòng ban mới | Không | Phải thuộc công ty mới hoặc là phòng ban dùng chung | `to_dept_id` |
| Chức danh mới | Không | Tối đa 120 ký tự; bỏ trống thì giữ chức danh cũ | `title` |
| Ngày hiệu lực | Có | Sau ngày vào làm; không sớm hơn 2 tháng trước hôm nay; không sau ngày nghỉ việc đã khai (xem E1) | `eff_date` |
| Số quyết định | Có | Tối đa 120 ký tự | `decision_no` |
| Chuyển phép năm | Không | Mặc định có. Nếu không chuyển, phép được tính lại từ ngày hiệu lực | `carry_leave` |
| Ghi chú | Không | Tối đa 1.000 ký tự | `note` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Cảnh báo việc còn tồn ở công ty cũ | Khi xem đề nghị chưa xong | Hiện trên màn hình duyệt: chứng từ và đề nghị tạm ứng / thanh toán do người này lập chưa xong, bảng lương tháng hiệu lực của công ty cũ đã gửi duyệt, số dư tạm ứng, lương, phải thu / phải trả khác trên sổ kế toán, chứng từ nháp ở phần mềm kế toán | `checks()` |
| Mã nhân viên mới | Ngày hiệu lực | Cấp theo công ty mới, ghi vào hồ sơ; mã cũ lưu lại trên đề nghị | `to_emp_code` |
| Hồ sơ nhân sự cập nhật | Ngày hiệu lực | Phòng ban mới (nếu chọn), chức danh mới (nếu có). Cấp trên chỉ định riêng bị bỏ để cấp trên là trưởng phòng mới. Nếu phòng cũ thuộc công ty cũ mà không chọn phòng mới thì nhân viên thành "chưa xếp phòng" | `_set_profile()` |
| Lịch sử hồ sơ | Ngày hiệu lực | Ghi "Điều chuyển công ty" kèm mã cũ, mã mới, ngày hiệu lực, số quyết định | `log()` |
| Ba việc phát sinh | Ngày hiệu lực | Báo giảm / tăng BHXH (HCNS), quyết toán công nợ ở công ty cũ (KTTH công ty cũ), chỉnh công ty phụ trách trên tài khoản (Chủ tịch – chỉ khi người này có đăng nhập) | `tasks` |
| Thông báo chờ duyệt / kết quả | Khi gửi, mỗi khi sang bước mới; khi trả lại, duyệt xong, hủy | Người duyệt của bước tiếp theo; người lập | `_notify_step()` |
| Thông báo việc phát sinh | Ngày hiệu lực | HCNS hai công ty và Trưởng phòng HCNS; KTTH, Kế toán trưởng nhóm công ty cũ; Chủ tịch và người lập | `_notify()` |
| Danh sách nhân sự gửi phần mềm kế toán | Sau khi điều chuyển | *Ở phần mềm kế toán:* nhân viên ở công ty cũ được ghi ngày nghỉ việc là ngày trước ngày hiệu lực; ở công ty mới được tạo hồ sơ bắt đầu từ ngày hiệu lực, mang theo thông tin lương, người phụ thuộc, tài khoản nhận lương… từ hồ sơ cũ | `last_transfer()` |
| Bảng lương tháng điều chuyển | Khi lập bảng lương | Mỗi công ty chỉ tính số ngày nhân viên làm ở công ty đó, theo mã nhân viên của công ty đó | `tenures()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Mỗi nhân viên chỉ có một đề nghị điều chuyển chưa xong tại một thời điểm.
- **R2** Người lập và người được điều chuyển không được duyệt đề nghị.
- **R3** Chỉ người lập được sửa và gửi đề nghị, và chỉ khi đề nghị ở Nháp hoặc Bị trả lại.
- **R4** Tuyến duyệt được xác định lại mỗi lần gửi.
- **R5** Lần duyệt của Chủ tịch ở bất kỳ bước nào là lần duyệt cuối.
- **R6** Nhân viên HCNS chỉ lập được đề nghị cho người thuộc công ty mình được phân quyền, và chỉ chuyển sang công ty mình được phân quyền. Trưởng phòng HCNS và Chủ tịch không bị giới hạn.
- **R7** Danh sách việc còn tồn ở công ty cũ chỉ để cảnh báo, không chặn việc duyệt.
- **R8** Phần mềm chỉ điều chuyển khi đề nghị đã duyệt xong và đã đến ngày hiệu lực.
- **R9** Hồ sơ, phép, lịch sử công việc của nhân viên được giữ nguyên khi điều chuyển; chỉ mã nhân viên, phòng ban, chức danh và cấp trên thay đổi.
- **R10** Khi không chuyển phép, phép năm được tính lại từ ngày hiệu lực với số phép đầu kỳ bằng 0; công ty cũ quyết toán phần phép còn lại.
- **R11** Mỗi việc phát sinh chỉ do vai trò phụ trách việc đó đánh dấu xong: HCNS (báo BHXH), KTTH hoặc Kế toán trưởng nhóm (quyết toán công nợ), Chủ tịch (quyền đăng nhập). Chủ tịch đánh dấu được cả ba việc.
- **R12** Mọi thao tác trên đề nghị đều được ghi vào lịch sử.

**Edge case**

*Khi lập và gửi*

- **E1** Nhân viên đã được khai nghỉ việc (trong vòng 400 ngày) hoặc đã bị khóa tài khoản, nhưng thực tế là điều chuyển → vẫn lập được. Với người đã khai nghỉ việc, ngày hiệu lực chậm nhất là ngày liền sau ngày làm việc cuối (không để gián đoạn); với người chỉ bị khóa tài khoản, ngày hiệu lực được lùi tối đa 400 ngày. Đến ngày hiệu lực, phần mềm hủy ngày nghỉ việc, mở lại tài khoản rồi mới điều chuyển.
- **E2** HCNS không tìm thấy nhân viên trong ô chọn → nút "Vì sao không thấy" giải thích lý do: hồ sơ đã gộp vào tài khoản khác, là Chủ tịch / Quản trị hệ thống, đã tắt phân hệ Công việc, nghỉ việc quá 400 ngày, chưa được phân về công ty nào, hoặc thuộc công ty HCNS không được phân quyền.
- **E3** Nhân viên đang có đề nghị điều chuyển khác chưa xong → phần mềm chặn và cho biết số đề nghị đó (R1).
- **E4** Nhân viên chưa được phân về công ty nào (chưa có mã nhân viên) → phần mềm chặn, yêu cầu xếp phòng ban trước.
- **E5** Ngày hiệu lực sớm hơn 2 tháng trước hôm nay, hoặc trước ngày vào làm, hoặc sau ngày nghỉ việc đã khai → phần mềm chặn ở ô Ngày hiệu lực.
- **E6** Phòng ban mới không thuộc công ty mới → phần mềm chặn.

*Khi duyệt*

- **E7** Giám đốc khối phụ trách cả công ty cũ lẫn công ty mới → chỉ duyệt một lần; bước Giám đốc khối công ty mới được bỏ qua.
- **E8** Trả lại mà không ghi lý do → phần mềm chặn.
- **E9** Người giữ bước hiện tại nghỉ việc hoặc bị khóa sau khi đề nghị đã gửi → không còn ai duyệt bước đó, chỉ Chủ tịch duyệt thay được. ⚠ Hiện phần mềm không báo cho ai biết đề nghị đang bị kẹt.
- **E10** Hai người cùng bấm duyệt một lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện phần mềm chưa chặn trường hợp này, nên đề nghị có thể nhảy bước hoặc ghi hai lần duyệt.

*Khi điều chuyển và sau đó*

- **E11** Duyệt xong khi ngày hiệu lực đã qua (lập lùi ngày) → phần mềm điều chuyển ngay lúc duyệt.
- **E12** Ngày hiệu lực đến → phần mềm điều chuyển khi có người mở danh sách điều chuyển, có người đăng nhập, mở danh mục phòng ban, hoặc phần mềm kế toán lấy danh sách nhân sự. ⚠ Hiện phần mềm không có lịch chạy riêng; nếu không có thao tác nào ở trên, việc điều chuyển chậm lại. Hai lần chạy trùng lúc có thể cấp hai mã nhân viên mới.
- **E13** Bảng lương tháng hiệu lực của công ty cũ đã gửi duyệt → phần mềm cảnh báo để HCNS điều chỉnh bảng lương theo số ngày làm ở mỗi công ty (R7).
- **E14** Không kết nối được phần mềm kế toán khi kiểm tra công nợ → hiện dòng "Chưa lấy được công nợ nhân viên từ phần mềm kế toán" kèm lỗi; vẫn duyệt được (R7).
- **E15** Nhân viên đi rồi quay lại cùng công ty trong một kỳ lương → bảng lương vẫn có một dòng cho người đó, chỉ chấm công các ngày làm ở công ty này.
- **E16** Một nhân viên HCNS hoặc KTTH không phụ trách hai công ty liên quan đánh dấu xong việc phát sinh → phải bị chặn. ⚠ Hiện phần mềm chỉ kiểm tra vai trò, không kiểm tra công ty, nên người ở công ty khác vẫn đánh dấu được khi gọi thẳng vào phần mềm (R11).
- **E17** Có hơn 500 đề nghị → danh sách vẫn phải hiện đủ. ⚠ Hiện phần mềm chỉ lấy 500 đề nghị mới nhất rồi mới lọc theo quyền.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Nhân viên HCNS | Lập, sửa, gửi, hủy đề nghị do mình lập (Nháp, Bị trả lại) trong phạm vi công ty được phân quyền (R6); xem đề nghị có công ty cũ hoặc mới thuộc phạm vi mình; đánh dấu xong việc báo BHXH | `hr` |
| Trưởng phòng HCNS | Như nhân viên HCNS, không giới hạn công ty; duyệt bước Trưởng phòng HCNS; xem tất cả | `hr_head` |
| Giám đốc khối | Duyệt hoặc trả lại ở bước Giám đốc khối của công ty mình phụ trách; xem đề nghị có công ty cũ hoặc mới thuộc phạm vi mình | `director` |
| Chủ tịch | Lập đề nghị không cần duyệt; duyệt cuối ở bất kỳ bước nào; hủy ở mọi trạng thái trừ Đã điều chuyển; đánh dấu xong mọi việc phát sinh; xem tất cả | `chairman` |
| KTTH, Kế toán trưởng nhóm | Xem đề nghị của công ty cũ thuộc phạm vi mình; đánh dấu xong việc quyết toán công nợ | `chief_accountant` · `group_chief` |
| CFO, Kiểm soát nội bộ | Xem tất cả | `cfo` · `auditor` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Ngày hiệu lực | Ngày đầu tiên nhân viên làm ở công ty mới | `eff_date` |
| Công ty cũ | Công ty nhân viên được phân về (ký hợp đồng lao động) trước khi điều chuyển | `from_company_id` · `home_company()` |
| Việc phát sinh | Ba việc phải làm sau khi điều chuyển, theo dõi ngay trên đề nghị | `tasks` |
| Chuyển phép | Giữ nguyên số phép năm còn lại khi sang công ty mới | `carry_leave` |
| BHXH | Bảo hiểm xã hội | – |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| Giám đốc khối | Giám đốc phụ trách công ty; trên màn hình phân quyền hiện là "Giám đốc nhóm" | `director` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Hồ sơ nhân sự | Cung cấp công ty, mã nhân viên, phòng ban, ngày vào làm, ngày nghỉ việc; nhận mã nhân viên, phòng ban, chức danh mới khi điều chuyển |
| Nghỉ việc & bàn giao | Người đã khai nghỉ việc nhầm (thực tế là điều chuyển) được chuyển thành điều chuyển; đến ngày hiệu lực ngày nghỉ việc bị hủy |
| Bảng lương | Chia bảng lương tháng điều chuyển theo số ngày làm ở mỗi công ty; bảng lương đã gửi duyệt được cảnh báo trên đề nghị |
| Nghỉ phép | Tính lại quỹ phép từ ngày hiệu lực khi không chuyển phép |
| Đề nghị tạm ứng / thanh toán, Chứng từ thu chi | Cho biết chứng từ, đề nghị do nhân viên lập ở công ty cũ chưa xong để cảnh báo |
| Thang lương & mức đóng BHXH | HCNS báo giảm ở công ty cũ, báo tăng ở công ty mới sau khi điều chuyển |
| Tài khoản & phân quyền | Chủ tịch điều chỉnh công ty phụ trách trên tài khoản đăng nhập của nhân viên |
| Phần mềm kế toán | Cung cấp số dư tạm ứng, lương, phải thu / phải trả khác của nhân viên ở công ty cũ; nhận thông tin điều chuyển để ghi ngày nghỉ ở công ty cũ và mở hồ sơ ở công ty mới |
