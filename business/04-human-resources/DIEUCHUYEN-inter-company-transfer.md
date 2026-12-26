# Điều chuyển công ty `DIEUCHUYEN`

> **Căn cứ:** Quy định Chủ tịch ngày 02/12/2026; biên bản họp (cơ cấu Tập đoàn → Công ty → Phòng ban → Nhân sự); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/transfer.py`; `Timori-ke-toan-app/payroll.mjs` (phần Kế toán nhận điều chuyển) · **Cập nhật:** 25/12/2026

**Mô tả:** HCNS lập đề nghị chuyển một nhân viên sang công ty khác trong Tập đoàn, kèm số quyết định và ngày hiệu lực. Đề nghị qua Trưởng phòng HCNS, Giám đốc công ty cũ, Giám đốc công ty mới và Chủ tịch. Đến ngày hiệu lực, phần mềm tự đổi mã nhân viên, phòng ban, chức danh theo công ty mới, báo phần mềm Kế toán và giao ba việc còn lại (báo BHXH, quyết toán công nợ, quyền đăng nhập) cho người phụ trách. Hồ sơ, phép, lịch sử công việc của nhân viên giữ nguyên.

---

## 1. Luồng hoạt động

```plantuml
@startuml DIEUCHUYEN
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
<style>
swimlane {
  width 260
}
</style>

|HCNS|
start
repeat
  :Lập hoặc sửa đề nghị,\ngửi duyệt;
  |Trưởng phòng HCNS|
  :Xem xét;
  if (Quyết định) then (Trả lại)
  else (Duyệt)
    |Giám đốc công ty cũ|
    :Xem xét;
    if (Quyết định) then (Trả lại)
    else (Duyệt)
      |Giám đốc công ty mới|
      :Xem xét;
      if (Quyết định) then (Trả lại)
      else (Duyệt)
        |Chủ tịch|
        :Duyệt cuối;
        if (Quyết định) then (Huỷ)
          :Đề nghị bị huỷ;
          stop
        else (Duyệt, Trả lại)
        endif
      endif
    endif
  endif
  |HCNS|
repeat while (Kết quả) is (Trả lại) not (Đã duyệt)
|TIMORI ONE|
:Đến ngày hiệu lực: cấp mã nhân viên mới,\nđổi phòng ban, chức danh;
|Phần mềm Kế toán|
:Ghi nghỉ ở công ty cũ,\ntạo hồ sơ ở công ty mới;
|HCNS|
:Báo giảm, báo tăng BHXH;
|KTTH công ty cũ|
:Quyết toán công nợ;
|Chủ tịch|
:Chỉnh công ty phụ trách\ntrên tài khoản;
stop
@enduml
```

## 2. Sơ đồ trạng thái

Biểu mẫu là đề nghị điều chuyển.

```mermaid
stateDiagram-v2
    state "Nháp (draft)" as draft
    state "Chờ Trưởng phòng HCNS (hrh)" as hrh
    state "Chờ Giám đốc công ty cũ (dir_from)" as dir_from
    state "Chờ Giám đốc công ty mới (dir_to)" as dir_to
    state "Chờ Chủ tịch (chair)" as chair
    state "Đã duyệt, chờ ngày hiệu lực (approved)" as approved
    state "Đã điều chuyển (done)" as done
    state "Bị trả lại (returned)" as returned
    state "Đã huỷ (cancelled)" as cancelled
    [*] --> draft: Lập
    draft --> hrh: Gửi
    hrh --> dir_from: Duyệt
    dir_from --> dir_to: Duyệt
    dir_to --> chair: Duyệt
    chair --> approved: Duyệt
    approved --> done: Đến ngày hiệu lực
    chair --> returned: Trả lại
    returned --> hrh: Gửi lại
    draft --> cancelled: Huỷ
    done --> [*]
    cancelled --> [*]
```

- Sơ đồ vẽ tuyến đủ bốn bước. Bước bị bỏ qua (R4) thì đề nghị chuyển thẳng tới bước kế tiếp.
- Ở mọi bước đang chờ đều trả lại được; Chủ tịch duyệt ở bước bất kỳ → Đã duyệt.
- Người lập huỷ ở Nháp, Bị trả lại. Chủ tịch huỷ ở mọi trạng thái trừ Đã điều chuyển.
- Duyệt xong khi ngày hiệu lực đã đến (kể cả lập lùi ngày) → Đã điều chuyển ngay lúc duyệt.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Nháp | `draft` | HCNS đang soạn, chưa gửi |
| Chờ Trưởng phòng HCNS | `hrh` | Chờ Trưởng phòng HCNS duyệt |
| Chờ Giám đốc công ty cũ | `dir_from` | Chờ Giám đốc của công ty nhân viên đang làm |
| Chờ Giám đốc công ty mới | `dir_to` | Chờ Giám đốc của công ty nhận nhân viên |
| Chờ Chủ tịch | `chair` | Chờ Chủ tịch duyệt cuối |
| Đã duyệt, chờ ngày hiệu lực | `approved` | Đã duyệt xong, ngày hiệu lực chưa đến |
| Đã điều chuyển | `done` | Nhân viên đã sang công ty mới; còn theo dõi ba việc phát sinh |
| Bị trả lại | `returned` | Người duyệt trả lại; HCNS sửa rồi gửi lại |
| Đã huỷ | `cancelled` | Đề nghị bị huỷ, không mở lại được |

## 3. Quy tắc nghiệp vụ

- **R1** Mỗi nhân viên chỉ có một đề nghị điều chuyển chưa xong. Lập đề nghị thứ hai thì bị chặn, phần mềm cho biết số đề nghị đang mở.
- **R2** Người lập và người được điều chuyển không được duyệt đề nghị.
- **R3** Phạm vi người lập:

  | Người lập | Nhân viên được chọn | Công ty mới |
  |---|---|---|
  | Nhân viên HCNS | Người thuộc công ty mình được giao | Công ty mình được giao |
  | Trưởng phòng HCNS | Mọi người | Mọi công ty |
  | Chủ tịch | Mọi người; gửi là đã duyệt | Mọi công ty |

- **R4** Tuyến duyệt xác định lại mỗi lần gửi:

  | Trường hợp | Các bước duyệt |
  |---|---|
  | Đủ người giữ các bước | Trưởng phòng HCNS → Giám đốc công ty cũ → Giám đốc công ty mới → Chủ tịch |
  | Không có Trưởng phòng HCNS nào khác ngoài người lập | Giám đốc công ty cũ → Giám đốc công ty mới → Chủ tịch |
  | Một Giám đốc phụ trách cả công ty cũ và công ty mới | Trưởng phòng HCNS → Giám đốc → Chủ tịch |
  | Công ty cũ hoặc công ty mới chưa có Giám đốc | Bỏ bước Giám đốc của công ty đó |

  - Chủ tịch duyệt ở bất kỳ bước nào là lần duyệt cuối.
- **R5** Trả lại phải ghi lý do.
- **R6** Việc còn tồn ở công ty cũ chỉ để cảnh báo, không chặn duyệt. Công ty cũ là công ty nhân viên ký hợp đồng lao động trước khi điều chuyển. Việc còn tồn gồm: chứng từ, đề nghị tạm ứng, thanh toán do người này lập chưa xong; bảng lương tháng hiệu lực của công ty cũ đã gửi duyệt; số dư tạm ứng, lương, phải thu, phải trả khác trên sổ kế toán; chứng từ nháp ở phần mềm Kế toán.
- **R7** Đến ngày hiệu lực (ngày đầu tiên làm ở công ty mới), phần mềm tự điều chuyển đề nghị đã duyệt xong:
  - Cấp mã nhân viên mới theo công ty mới (HOSONS-R10); mã cũ lưu trên đề nghị và lịch sử hồ sơ.
  - Có chọn phòng ban mới thì xếp vào phòng đó, cấp trên là trưởng phòng mới. Không chọn mà phòng cũ thuộc công ty cũ thì nhân viên thành "chưa xếp phòng", Chủ tịch xếp sau.
  - Có chức danh mới thì đổi; trống thì giữ.
  - Hồ sơ, phép, lịch sử công việc giữ nguyên.
  - Không chuyển phép: phép năm tính lại từ ngày hiệu lực, số phép đầu kỳ bằng 0; công ty cũ quyết toán phần phép còn lại.
- **R8** Ba việc phát sinh từ ngày hiệu lực, mỗi việc chỉ do người phụ trách ở công ty liên quan đánh dấu xong; Chủ tịch đánh dấu được cả ba:

  | Việc | Người phụ trách |
  |---|---|
  | Báo giảm BHXH ở công ty cũ, báo tăng ở công ty mới | HCNS của công ty cũ hoặc mới, Trưởng phòng HCNS |
  | Quyết toán công nợ ở công ty cũ | KTTH hoặc Kế toán trưởng của công ty cũ |
  | Chỉnh công ty phụ trách trên tài khoản (chỉ khi người này có đăng nhập) | Chủ tịch |

- **R9** Ở phần mềm Kế toán, nhân viên ở công ty cũ được ghi ngày nghỉ việc là ngày trước ngày hiệu lực; ở công ty mới được tạo hồ sơ bắt đầu từ ngày hiệu lực, mang theo thông tin lương, người phụ thuộc, tài khoản nhận lương từ hồ sơ cũ. Bảng lương tháng điều chuyển: mỗi công ty chỉ tính số ngày làm ở công ty đó, theo mã nhân viên của công ty đó.
- **R10** Quyền theo vai trò:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Nhân viên HCNS | Lập, sửa, gửi, huỷ đề nghị do mình lập (Nháp, Bị trả lại) trong phạm vi R3; đánh dấu xong việc báo BHXH | Đề nghị có công ty cũ hoặc mới thuộc phạm vi mình |
  | Trưởng phòng HCNS | Như nhân viên HCNS cho mọi công ty; duyệt bước Trưởng phòng HCNS | Tất cả |
  | Giám đốc công ty | Duyệt, trả lại ở bước Giám đốc của công ty mình | Đề nghị có công ty cũ hoặc mới là công ty mình |
  | Chủ tịch | Lập đề nghị không cần duyệt; duyệt cuối ở bất kỳ bước nào; huỷ trừ khi Đã điều chuyển; đánh dấu xong mọi việc phát sinh | Tất cả |
  | KTTH, Kế toán trưởng | Đánh dấu xong việc quyết toán công nợ | Đề nghị có công ty cũ thuộc phạm vi mình |
  | CFO, Kiểm soát nội bộ | – | Tất cả |

**Đề xuất**

- **D1** *Chưa đúng* — R4, R10: hiện bước duyệt gọi "Giám đốc khối", màn hình phân quyền ghi "Giám đốc nhóm", và Kế toán trưởng nhóm được đánh dấu quyết toán; cơ cấu mới bỏ cấp Nhóm (TOCHUC) nên cần đổi thành Giám đốc công ty, Kế toán trưởng công ty, xác định theo từng công ty.
- **D2** *Chưa đúng* — R8: hiện chỉ kiểm tra vai trò, không kiểm tra công ty: HCNS, KTTH của công ty khác vẫn đánh dấu xong được; cần giới hạn theo công ty như bảng R8.
- **D3** *Chưa đúng* — R3: theo quyết định họp, Chủ tịch không tự khai nhân sự (HOSONS-R14); hiện Chủ tịch vẫn lập được đề nghị và gửi là đã duyệt. BA chốt: bỏ quyền lập của Chủ tịch, hoặc giữ như ngoại lệ có ghi lý do.
- **D4** *Bổ sung* — Không cho duyệt bước Chủ tịch khi chưa chọn phòng ban mới, trừ khi Chủ tịch ghi rõ sẽ xếp sau. Lý do: nhân viên sang công ty mới ở trạng thái "chưa xếp phòng", không có cấp trên duyệt nghỉ phép, nhiệm vụ tháng (HOSONS-D4).
- **D5** *Bổ sung* — Việc phát sinh có hạn: báo giảm, báo tăng BHXH chậm nhất ngày cuối tháng hiệu lực; quyết toán công nợ trước kỳ lương đầu tiên ở công ty mới; quá hạn thì nhắc người phụ trách và Trưởng phòng HCNS. Lý do: hiện ba việc không có hạn, chậm báo BHXH có rủi ro bị phạt và thiếu quyền lợi cho người lao động.
- **D6** *Bổ sung* — Người được điều chuyển là trưởng phòng hoặc cấp trên trực tiếp của người khác → bắt chọn người thay quản lý như NGHIVIEC-R4. Lý do: cấp dưới ở công ty cũ mất cấp trên, luồng duyệt treo.
- **D7** *Bổ sung* — Việc đang giữ và nhiệm vụ tháng khi điều chuyển: việc giao từ công ty cũ vẫn theo người nhận; nhiệm vụ tháng hiệu lực chia theo ngày làm ở mỗi công ty như bảng lương (R9), cấp trên cũ chấm phần trước ngày hiệu lực. Lý do: hiện không quy định, cấp trên mới chấm cả phần làm ở công ty cũ.

## 4. Edge case

*Khi lập và duyệt*

- **E1** Nhân viên đã khai nghỉ việc (trong vòng 400 ngày) hoặc đã bị khoá tài khoản, nhưng thực tế là điều chuyển → vẫn lập được.
  - Người đã khai nghỉ việc: ngày hiệu lực chậm nhất là ngày liền sau ngày làm việc cuối, không để gián đoạn.
  - Người chỉ bị khoá tài khoản: ngày hiệu lực lùi được tối đa 400 ngày.
  - Đến ngày hiệu lực, phần mềm huỷ ngày nghỉ việc, mở lại tài khoản rồi mới điều chuyển.
- **E2** HCNS không tìm thấy nhân viên trong ô chọn → nút "Vì sao không thấy" giải thích: hồ sơ đã gộp, là Chủ tịch hoặc Quản trị hệ thống, đã tắt Công việc, nghỉ việc quá 400 ngày, chưa được phân về công ty nào, hoặc thuộc công ty HCNS không được giao.
- **E3** Người giữ bước hiện tại nghỉ việc hoặc bị khoá sau khi đề nghị đã gửi → chỉ Chủ tịch duyệt thay được; người lập và Chủ tịch được báo đề nghị đang bị kẹt.
- **E4** Hai người cùng bấm duyệt một lúc → chỉ lần đầu có hiệu lực.
- **E5** Có hơn 500 đề nghị → danh sách vẫn hiện đủ.

*Khi điều chuyển và sau đó*

- **E6** Đến ngày hiệu lực → điều chuyển đúng ngày kể cả khi không ai thao tác; chạy trùng hai lần vẫn chỉ cấp một mã nhân viên mới.
- **E7** Bảng lương tháng hiệu lực của công ty cũ đã gửi duyệt → cảnh báo để HCNS điều chỉnh bảng lương theo số ngày làm ở mỗi công ty.
- **E8** Không kết nối được phần mềm Kế toán khi kiểm tra công nợ (chờ tối đa 6 giây) → hiện "Chưa lấy được công nợ nhân viên từ phần mềm Kế toán" kèm lỗi; vẫn duyệt được.
- **E9** Nhân viên đi rồi quay lại cùng công ty trong một kỳ lương → bảng lương vẫn một dòng cho người đó, chỉ chấm công các ngày làm ở công ty này.

**Đề xuất**

- **D8** *Chưa đúng* — E3: hiện không báo cho ai biết đề nghị đang bị kẹt; cần báo người lập và Chủ tịch, hoặc chuyển bước cho cấp trên của người giữ bước.
- **D9** *Chưa đúng* — E4: hiện đề nghị có thể nhảy bước hoặc ghi hai lần duyệt; cần chỉ nhận lần đầu.
- **D10** *Chưa đúng* — E5: hiện chỉ lấy 500 đề nghị mới nhất rồi mới lọc theo quyền; cần lọc theo quyền trước.
- **D11** *Chưa đúng* — E6: hiện chỉ điều chuyển khi có người mở danh sách điều chuyển, đăng nhập, mở danh mục phòng ban hoặc phần mềm Kế toán lấy danh sách; hai lần chạy trùng có thể cấp hai mã. Cần chạy theo lịch hằng ngày và chỉ cấp mã một lần.
- **D12** *Bổ sung* — Đề nghị đã duyệt, chờ ngày hiệu lực, mà nhân viên được ghi nghỉ việc với ngày làm việc cuối trước ngày hiệu lực → không điều chuyển, báo người lập và Chủ tịch huỷ đề nghị. Lý do: tạo hồ sơ ở công ty mới cho người đã nghỉ.

## 5. Input & Output

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Nhân viên | Người được điều chuyển | Bắt buộc; đang làm việc và đã có mã nhân viên, hoặc như E1; chưa có mã thì phải xếp phòng ban trước; không chọn được Chủ tịch, Quản trị hệ thống, hồ sơ đã gộp | test.nhanvien2 |
| Công ty mới | Công ty nhận nhân viên | Bắt buộc; khác công ty hiện tại | DP |
| Phòng ban mới | | Không bắt buộc (xem D4); thuộc công ty mới hoặc là phòng ban dùng chung | Kinh doanh DP |
| Chức danh mới | | Không bắt buộc; tối đa 120 ký tự; trống thì giữ chức danh cũ | Trưởng nhóm kinh doanh |
| Ngày hiệu lực | Ngày đầu làm ở công ty mới | Bắt buộc; sau ngày vào làm; không sớm hơn 2 tháng trước hôm nay; không sau ngày nghỉ việc đã khai (E1) | 01/01/2027 |
| Số quyết định | | Bắt buộc; tối đa 120 ký tự | 15/QĐ-VHS |
| Chuyển phép năm | | Không bắt buộc; mặc định có; không chuyển thì tính lại từ ngày hiệu lực (R7) | Có |
| Ghi chú | | Không bắt buộc; tối đa 1.000 ký tự | |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Cảnh báo việc còn tồn ở công ty cũ | Khi xem đề nghị chưa xong | Màn hình duyệt (R6) |
| Mã nhân viên mới, hồ sơ cập nhật | Ngày hiệu lực | Hồ sơ nhân sự (R7) |
| Lịch sử hồ sơ | Ngày hiệu lực | "Điều chuyển công ty" kèm mã cũ, mã mới, ngày hiệu lực, số quyết định |
| Ba việc phát sinh | Ngày hiệu lực | Người phụ trách theo R8 |
| Thông báo chờ duyệt, kết quả | Khi gửi, sang bước mới, trả lại, duyệt xong, huỷ | Người duyệt bước tiếp theo; người lập |
| Thông báo việc phát sinh | Ngày hiệu lực | HCNS hai công ty, Trưởng phòng HCNS; KTTH, Kế toán trưởng công ty cũ; Chủ tịch và người lập |
| Danh sách nhân sự gửi phần mềm Kế toán | Sau khi điều chuyển | Phần mềm Kế toán (R9) |
| Lịch sử đề nghị | Mỗi thao tác, kể cả phần mềm tự làm | Ai làm, lúc nào, ghi chú |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| └ Điều chuyển công ty | Lập, sửa, gửi, huỷ; duyệt, trả lại; đánh dấu xong việc phát sinh |

## 7. Tài khoản kiểm thử

Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md). Bộ test chỉ có người ở VHS; các công ty khác (DP, MPN, VHS-LS) có sẵn trong dữ liệu nhưng chưa có ai được giao.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập (nhân viên HCNS) | Nhân viên HCNS | Được giao cả công ty cũ và công ty mới (R3) | test.hcns (giao VHS và DP) |
| Người lập (Trưởng phòng HCNS); đánh dấu xong báo BHXH | Trưởng phòng HCNS | Khi tự lập thì bước Trưởng phòng HCNS được bỏ qua | test.truonghcns |
| Duyệt bước Trưởng phòng HCNS | Trưởng phòng HCNS | Không phải người lập | test.truonghcns |
| Duyệt bước Giám đốc công ty cũ | Giám đốc công ty | Được giao công ty cũ (VHS) | test.giamdoc |
| Duyệt bước Giám đốc công ty mới | Giám đốc công ty | Được giao công ty mới, khác người duyệt công ty cũ | test.giamdoc.dp |
| Duyệt cuối | Chủ tịch | – | test.chutich |
| Đánh dấu xong quyết toán công nợ | KTTH hoặc Kế toán trưởng | Được giao công ty cũ | test.ktth |
| Người được điều chuyển | Nhân viên | Đang làm ở công ty cũ, không có đề nghị điều chuyển khác chưa xong | test.nhanvien2 |

**Kịch bản thử nhanh:**

1. test.hcns → Nhân sự › Điều chuyển công ty → lập đề nghị: test.nhanvien2 từ VHS sang DP, ngày hiệu lực hôm nay, ghi số quyết định → Gửi. Kết quả: chờ Trưởng phòng HCNS.
2. test.truonghcns → Việc chờ tôi duyệt → Duyệt. Kết quả: chờ Giám đốc công ty cũ.
3. test.giamdoc → Duyệt. Kết quả: chờ Giám đốc công ty mới.
4. test.giamdoc.dp → Duyệt; test.chutich duyệt cuối. Kết quả: ngày hiệu lực là hôm nay nên "Đã điều chuyển" ngay; test.nhanvien2 có mã DP-…, đề nghị hiện ba việc phát sinh.
5. test.truonghcns đánh dấu xong báo BHXH, test.ktth đánh dấu xong quyết toán, test.chutich đánh dấu xong chỉnh công ty phụ trách.
6. Thử trả lại: lập đề nghị khác, test.giamdoc trả lại có lý do → "Bị trả lại" để người lập sửa, gửi lại.

Lưu ý: sau bước 4 test.nhanvien2 thuộc DP; muốn dùng lại cho tài liệu khác thì điều chuyển ngược về VHS.
