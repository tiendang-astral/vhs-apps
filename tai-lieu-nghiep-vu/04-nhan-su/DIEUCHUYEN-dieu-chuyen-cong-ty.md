# Điều chuyển công ty `DIEUCHUYEN`

> **Căn cứ:** Quy định Chủ tịch ngày 02/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/transfer.py` (phần phần mềm kế toán nhận điều chuyển: `Timori-ke-toan-app/payroll.mjs`) · **Cập nhật:** 22/12/2026

**Mô tả:** Hành chính nhân sự (HCNS) lập đề nghị chuyển một nhân viên sang công ty khác trong Group, kèm số quyết định và ngày hiệu lực. Đề nghị đi qua Trưởng phòng HCNS, Giám đốc khối của công ty cũ, Giám đốc khối của công ty mới và Chủ tịch. Đến ngày hiệu lực, phần mềm tự đổi mã nhân viên, phòng ban, chức danh theo công ty mới, báo phần mềm kế toán và giao các việc còn lại (bảo hiểm xã hội, quyết toán công nợ, quyền đăng nhập) cho người phụ trách.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["HCNS lập đề nghị, gửi"] --> B{"Duyệt theo tuyến"}
    B -- "Trả lại" --> A
    B -- "Hủy (Chủ tịch)" --> X(["Đã hủy"])
    B -- "Duyệt" --> V
    subgraph V["Việc phát sinh từ ngày hiệu lực"]
        D["HCNS báo giảm / tăng BHXH"]
        E["KTTH công ty cũ quyết toán công nợ"]
        F["Chủ tịch chỉnh công ty phụ trách trên tài khoản"]
    end
    V --> G(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Đủ người giữ các bước | Trưởng phòng HCNS → Giám đốc khối công ty cũ → Giám đốc khối công ty mới → Chủ tịch | `hrh → dir_from → dir_to → chair` |
| Không có Trưởng phòng HCNS nào khác ngoài người lập | Giám đốc khối công ty cũ → Giám đốc khối công ty mới → Chủ tịch | `dir_from → dir_to → chair` |
| Một Giám đốc khối phụ trách cả công ty cũ và công ty mới | Trưởng phòng HCNS → Giám đốc khối → Chủ tịch | `hrh → dir_from → chair` |
| Công ty cũ hoặc công ty mới chưa có Giám đốc khối | Bỏ bước Giám đốc khối của công ty đó | – |
| Chủ tịch lập | Không cần duyệt: gửi là đã duyệt | – |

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

**Ghi chú**

- Sơ đồ vẽ tuyến đủ bốn bước. Bước bị bỏ qua thì đề nghị chuyển thẳng tới bước kế tiếp.
- Chủ tịch duyệt ở bước bất kỳ → Đã duyệt.
- Ở mọi bước đang chờ duyệt đều trả lại được.
- Người lập hủy ở Nháp, Bị trả lại. Chủ tịch hủy ở mọi trạng thái trừ Đã điều chuyển.
- Duyệt xong khi ngày hiệu lực đã đến (kể cả lập lùi ngày) → Đã điều chuyển ngay lúc duyệt.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | HCNS đang soạn, chưa gửi | `draft` | `save` |
| Chờ Trưởng phòng HCNS | Đang chờ Trưởng phòng HCNS duyệt | `hrh` | `submit` |
| Chờ Giám đốc khối công ty cũ | Đang chờ Giám đốc khối của công ty nhân viên đang làm | `dir_from` | `submit` · `approve` |
| Chờ Giám đốc khối công ty mới | Đang chờ Giám đốc khối của công ty nhận nhân viên | `dir_to` | `submit` · `approve` |
| Chờ Chủ tịch | Đang chờ Chủ tịch duyệt cuối | `chair` | `submit` · `approve` |
| Đã duyệt – chờ ngày hiệu lực | Đã duyệt xong, ngày hiệu lực chưa đến | `approved` | `approve` · `submit` (Chủ tịch lập) |
| Đã điều chuyển | Phần mềm đã chuyển nhân viên sang công ty mới; còn theo dõi ba việc phát sinh | `done` | `apply()` (tự chạy khi đến ngày hiệu lực, hoặc ngay lúc duyệt) |
| Bị trả lại | Người duyệt đã trả lại; HCNS sửa rồi gửi lại | `returned` | `reject` |
| Đã hủy | Đề nghị bị hủy, không mở lại được | `cancelled` | `cancel` |

## 3. Input & Output

**Input** – thông tin HCNS nhập vào đề nghị:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Nhân viên | Có | Người đang làm việc và đã có mã nhân viên; hoặc người đã khai nghỉ việc trong vòng 400 ngày, hoặc đã bị khóa tài khoản (xem E1). Chưa có mã nhân viên thì phải xếp phòng ban trước. Không chọn được Chủ tịch, Quản trị hệ thống, hồ sơ đã gộp | `user_id` |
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
| Lịch sử đề nghị | Mỗi thao tác, kể cả thao tác phần mềm tự làm | Ai làm, lúc nào, ghi chú | `_ev()` |
| Bảng lương tháng điều chuyển | Khi lập bảng lương | Mỗi công ty chỉ tính số ngày nhân viên làm ở công ty đó, theo mã nhân viên của công ty đó | `tenures()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Mỗi nhân viên chỉ có một đề nghị điều chuyển chưa xong. Lập đề nghị thứ hai thì bị chặn, phần mềm cho biết số đề nghị đang mở.
- **R2** Người lập và người được điều chuyển không được duyệt đề nghị.
- **R3** Phạm vi người lập:

  | Người lập | Nhân viên được chọn | Công ty mới |
  |---|---|---|
  | Nhân viên HCNS | Người thuộc công ty mình được phân quyền | Công ty mình được phân quyền |
  | Trưởng phòng HCNS, Chủ tịch | Mọi người | Mọi công ty |

- **R4** Tuyến duyệt được xác định lại mỗi lần gửi. Chủ tịch duyệt ở bất kỳ bước nào là lần duyệt cuối. Giám đốc khối là giám đốc phụ trách công ty; màn hình phân quyền ghi "Giám đốc nhóm".
- **R5** Trả lại phải ghi lý do.
- **R6** Việc còn tồn ở công ty cũ chỉ để cảnh báo, không chặn duyệt. Công ty cũ là công ty nhân viên ký hợp đồng lao động trước khi điều chuyển.
- **R7** Đến ngày hiệu lực (ngày đầu tiên làm ở công ty mới), phần mềm tự điều chuyển nếu đề nghị đã duyệt xong:
  - Chỉ đổi mã nhân viên, phòng ban, chức danh và cấp trên. Hồ sơ, phép, lịch sử công việc giữ nguyên.
  - Không chuyển phép: phép năm tính lại từ ngày hiệu lực, số phép đầu kỳ bằng 0; công ty cũ quyết toán phần phép còn lại.
- **R8** Mỗi việc phát sinh chỉ do người phụ trách việc đó ở công ty liên quan đánh dấu xong: HCNS (báo BHXH), KTTH hoặc Kế toán trưởng nhóm (quyết toán công nợ), Chủ tịch (quyền đăng nhập). Chủ tịch đánh dấu được cả ba việc. ⚠ Hiện chỉ kiểm tra vai trò, không kiểm tra công ty: HCNS, KTTH công ty khác vẫn đánh dấu được.

**Edge case**

*Khi lập và duyệt*

- **E1** Nhân viên đã khai nghỉ việc (trong vòng 400 ngày) hoặc đã bị khóa tài khoản, nhưng thực tế là điều chuyển → vẫn lập được.
  - Người đã khai nghỉ việc: ngày hiệu lực chậm nhất là ngày liền sau ngày làm việc cuối, không để gián đoạn.
  - Người chỉ bị khóa tài khoản: ngày hiệu lực lùi được tối đa 400 ngày.
  - Đến ngày hiệu lực, phần mềm hủy ngày nghỉ việc, mở lại tài khoản rồi mới điều chuyển.
- **E2** HCNS không tìm thấy nhân viên trong ô chọn → nút "Vì sao không thấy" giải thích: hồ sơ đã gộp, là Chủ tịch / Quản trị hệ thống, đã tắt Công việc, nghỉ việc quá 400 ngày, chưa được phân về công ty nào, hoặc thuộc công ty HCNS không được phân quyền.
- **E3** Người giữ bước hiện tại nghỉ việc hoặc bị khóa sau khi đề nghị đã gửi → chỉ Chủ tịch duyệt thay được. ⚠ Hiện không báo cho ai biết đề nghị đang bị kẹt.
- **E4** Hai người cùng bấm duyệt một lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện đề nghị có thể nhảy bước hoặc ghi hai lần duyệt.
- **E5** Có hơn 500 đề nghị → danh sách vẫn phải hiện đủ. ⚠ Hiện chỉ lấy 500 đề nghị mới nhất rồi mới lọc theo quyền.

*Khi điều chuyển và sau đó*

- **E6** Đến ngày hiệu lực → phần mềm điều chuyển khi có người mở danh sách điều chuyển, đăng nhập, mở danh mục phòng ban, hoặc phần mềm kế toán lấy danh sách nhân sự. ⚠ Hiện không có lịch chạy riêng: không có thao tác nào thì điều chuyển chậm lại; hai lần chạy trùng lúc có thể cấp hai mã nhân viên mới.
- **E7** Bảng lương tháng hiệu lực của công ty cũ đã gửi duyệt → cảnh báo để HCNS điều chỉnh bảng lương theo số ngày làm ở mỗi công ty.
- **E8** Không kết nối được phần mềm kế toán khi kiểm tra công nợ (chờ tối đa 6 giây) → hiện dòng "Chưa lấy được công nợ nhân viên từ phần mềm kế toán" kèm lỗi; vẫn duyệt được.
- **E9** Nhân viên đi rồi quay lại cùng công ty trong một kỳ lương → bảng lương vẫn một dòng cho người đó, chỉ chấm công các ngày làm ở công ty này.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Nhân viên HCNS | Lập, sửa, gửi, hủy đề nghị do mình lập (Nháp, Bị trả lại) trong phạm vi công ty được phân quyền (R3); xem đề nghị có công ty cũ hoặc mới thuộc phạm vi mình; đánh dấu xong việc báo BHXH | `hr` |
| Trưởng phòng HCNS | Như nhân viên HCNS, không giới hạn công ty; duyệt bước Trưởng phòng HCNS; xem tất cả | `hr_head` |
| Giám đốc khối | Duyệt hoặc trả lại ở bước Giám đốc khối của công ty mình phụ trách; xem đề nghị có công ty cũ hoặc mới thuộc phạm vi mình | `director` |
| Chủ tịch | Lập đề nghị không cần duyệt; duyệt cuối ở bất kỳ bước nào; hủy ở mọi trạng thái trừ Đã điều chuyển; đánh dấu xong mọi việc phát sinh; xem tất cả | `chairman` |
| KTTH, Kế toán trưởng nhóm | Xem đề nghị của công ty cũ thuộc phạm vi mình; đánh dấu xong việc quyết toán công nợ | `chief_accountant` · `group_chief` |
| CFO, Kiểm soát nội bộ | Xem tất cả | `cfo` · `auditor` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| └ Điều chuyển công ty | Lập, sửa, gửi, hủy; duyệt, trả lại; đánh dấu xong việc phát sinh. Tab Chờ tôi duyệt, Đang xử lý, Trong tháng, Tất cả |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Bộ test chỉ có người ở VHS; các công ty khác cùng nhóm (DP, MPN, VHS-LS) có sẵn trong dữ liệu nhưng chưa có ai được giao.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập (nhân viên HCNS) | Nhân viên HCNS | Được giao cả công ty cũ và công ty mới (R3) | test.hcns (đã được giao VHS và DP), điều chuyển sang DP |
| Người lập (Trưởng phòng HCNS); đánh dấu xong việc báo BHXH | Trưởng phòng HCNS | Không giới hạn công ty. Khi Trưởng phòng HCNS lập thì bước Trưởng phòng HCNS được bỏ qua (không có Trưởng phòng HCNS khác) | test.truonghcns |
| Duyệt bước Trưởng phòng HCNS | Trưởng phòng HCNS | Không phải người lập | test.truonghcns |
| Duyệt bước Giám đốc khối công ty cũ | Giám đốc khối | Được giao công ty cũ (VHS) | test.giamdoc |
| Duyệt bước Giám đốc khối công ty mới | Giám đốc khối | Được giao công ty mới, khác người duyệt công ty cũ | test.giamdoc.dp (Giám đốc công ty DP) |
| Duyệt cuối | Chủ tịch | – | test.chutich |
| Đánh dấu xong việc quyết toán công nợ | KTTH hoặc Kế toán trưởng nhóm | Được giao công ty cũ | test.ktth |
| Người được điều chuyển | Nhân viên | Đang làm việc ở công ty cũ, không có đề nghị điều chuyển khác chưa xong | test.nhanvien2 |

**Kịch bản thử nhanh:**

1. Đăng nhập test.hcns → Nhân sự › Điều chuyển công ty → Lập đề nghị điều chuyển: test.nhanvien2 từ VHS sang DP, ngày hiệu lực hôm nay, ghi số quyết định → Gửi. Kết quả: đề nghị chờ Trưởng phòng HCNS.
2. Đăng nhập test.truonghcns → Đề nghị › Việc chờ tôi duyệt → mở đề nghị → Duyệt. Kết quả: đề nghị chờ Giám đốc khối công ty cũ.
3. Đăng nhập test.giamdoc → Việc chờ tôi duyệt → Duyệt. Kết quả: đề nghị chờ Giám đốc công ty mới.
4. Đăng nhập test.giamdoc.dp → Việc chờ tôi duyệt → Duyệt; rồi test.chutich duyệt bước cuối. Kết quả: ngày hiệu lực là hôm nay nên phần mềm điều chuyển ngay, trạng thái "Đã điều chuyển"; test.nhanvien2 có mã nhân viên DP-…, đề nghị hiện ba việc phát sinh.
5. test.truonghcns đánh dấu xong việc báo BHXH, test.ktth đánh dấu xong quyết toán công nợ, test.chutich đánh dấu xong chỉnh công ty phụ trách (Hệ thống › Tài khoản người dùng). Kết quả: cả ba việc phát sinh đều đánh dấu xong.
6. Thử trả lại: lập đề nghị khác, test.giamdoc trả lại có ghi lý do → đề nghị về "Bị trả lại – HCNS sửa" để người lập sửa và gửi lại.

Lưu ý: sau bước 4, test.nhanvien2 thuộc DP; muốn dùng lại cho các tài liệu khác thì lập đề nghị điều chuyển ngược về VHS.
