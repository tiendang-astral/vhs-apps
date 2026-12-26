# Nghỉ phép `NGHIPHEP`

> **Căn cứ:** Quy định Chủ tịch ngày 19/11/2026, 20/12/2026, 21/12/2026, 25/12/2026; họp rà soát nghiệp vụ tháng 12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần nghỉ phép), `app/services/hrmaster.py` (quỹ phép năm), `app/services/paysheet.py` (lấy ngày nghỉ vào bảng chấm công) · **Cập nhật:** 25/12/2026

**Mô tả:** Nhân viên gửi đơn nghỉ (phép năm, nghỉ bù, nghỉ không lương, nghỉ chế độ) hoặc đơn đi muộn / về sớm trên phần mềm. Trưởng bộ phận duyệt; đợt nghỉ trên 2 ngày thì trưởng bộ phận xác nhận rồi Giám đốc duyệt. Phần mềm tự tính quỹ phép năm của từng người, tự chuyển phần vượt quỹ thành nghỉ không lương, nhận diện chuỗi đơn nối liền thành một đợt nghỉ, và đưa ngày nghỉ đã duyệt vào bảng chấm công để tính lương.

---

## 1. Luồng hoạt động

```plantuml
@startuml NGHIPHEP
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 360

|Người nghỉ|
start
:Lập đơn nghỉ\n(hoặc HCNS, cấp trên xin nghỉ phép hộ);
|TIMORI ONE|
:Kiểm tra ngày nghỉ, đơn trùng;
:Đối chiếu quỹ phép năm,\nphần vượt chuyển thành nghỉ không lương;
:Gộp các đơn nối liền thành đợt nghỉ;
if (Người nghỉ là Chủ tịch,\nhoặc cấp trên xin hộ đơn ngắn?) then (Có)
else (Không)
  if (Đợt nghỉ trên 2 ngày\nmà trưởng bộ phận đã xin hộ?) then (Có)
  else (Không)
    |Trưởng bộ phận|
    :Xem đơn và quỹ phép\ncủa người nghỉ;
    if (Quyết định) then (Từ chối)
      :Đơn bị từ chối;
      stop
    else (Duyệt hoặc Xác nhận)
    endif
  endif
  |TIMORI ONE|
  if (Đợt nghỉ trên 2 ngày?) then (Có)
    |Giám đốc|
    :Xem đơn, đợt nghỉ\nvà quỹ phép;
    if (Quyết định) then (Từ chối)
      :Đơn bị từ chối;
      stop
    else (Duyệt)
    endif
  else (Không)
  endif
endif
|TIMORI ONE|
:Đơn đã duyệt: trừ quỹ phép,\nbáo người cần biết;
|HCNS|
:Lấy ngày nghỉ đã duyệt\nvào bảng chấm công;
stop
@enduml
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ trưởng bộ phận (pending)" as p1
    state "Chờ Giám đốc (pending, bước dir)" as p2
    state "Đã duyệt (approved)" as ok
    state "Từ chối (rejected)" as no
    state "Đã hủy (cancelled)" as x
    [*] --> p1: Gửi đơn
    [*] --> p2: Trưởng bộ phận xin hộ đợt nghỉ trên 2 ngày
    [*] --> ok: Chủ tịch nghỉ / cấp trên xin hộ đơn ngắn
    p1 --> ok: Duyệt
    p1 --> p2: Xác nhận (đợt nghỉ trên 2 ngày)
    p2 --> ok: Duyệt
    p1 --> no: Từ chối
    p2 --> no: Từ chối
    p1 --> x: Hủy
    p2 --> x: Hủy
    ok --> x: Hủy
    no --> [*]
    x --> [*]
```

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ trưởng bộ phận | `pending` | Đơn chờ trưởng bộ phận duyệt (đợt đến 2 ngày) hoặc xác nhận (đợt trên 2 ngày) |
| Chờ Giám đốc | `pending` + `stage = dir` | Trưởng bộ phận đã xác nhận đợt nghỉ trên 2 ngày, chờ Giám đốc duyệt |
| Đã duyệt | `approved` | Đơn có hiệu lực: trừ quỹ phép, đưa vào bảng chấm công |
| Từ chối | `rejected` | Người duyệt không đồng ý, có ghi lý do. Không mở lại; muốn nghỉ thì gửi đơn mới |
| Đã hủy | `cancelled` | Người nghỉ hoặc người có quyền đã hủy đơn (R10). Không mở lại |

Không có Nháp: gửi là vào Chờ trưởng bộ phận, hoặc vào thẳng Chờ Giám đốc / Đã duyệt theo người xin hộ.

## 3. Quy tắc nghiệp vụ

- **R1** Người nghỉ không tự duyệt, tự xác nhận hay tự từ chối đơn của mình.
- **R2** Người duyệt:
  - Trưởng bộ phận là cấp trên trực tiếp của người nghỉ (TOCHUC-R2). Không có cấp trên → Chủ tịch duyệt.
  - Giám đốc ở bước hai là Giám đốc của người nghỉ (TOCHUC-R6). Người nghỉ là Giám đốc, thuộc phòng ban dùng chung, hoặc công ty không có Giám đốc → Chủ tịch.
  - Trưởng bộ phận đồng thời là Giám đốc của bước hai thì duyệt một lần là xong.
  - Chủ tịch duyệt, từ chối được mọi đơn ở mọi bước.
- **R3** Đợt nghỉ trên 2 ngày phải qua trưởng bộ phận xác nhận và Giám đốc duyệt. Phần mềm phải nhận diện đợt nghỉ dù nghỉ trong một đơn hay chia thành nhiều đơn:
  - Đợt nghỉ = đơn đang gửi cộng các đơn chờ duyệt, đã duyệt nằm liền trước, liền sau (chỉ cách nhau ngày nghỉ hằng tuần). Đi muộn / về sớm không tính.
  - Một đơn dài trên 2 ngày → báo ngay khi gửi: người gửi và trưởng bộ phận thấy đơn cần Giám đốc duyệt.
  - Nhiều đơn nối liền (VD 3 đơn 1 ngày liên tiếp) → nhận diện là một đợt; mọi đơn của đợt còn đang chờ đều phải qua Giám đốc.
- **R4** Đơn phải gửi trước hoặc đúng ngày nghỉ. Tự gửi cho ngày đã qua thì bị chặn; nghỉ chế độ thì báo HCNS xin nghỉ phép hộ. Xin hộ cho ngày đã qua chỉ được loại Nghỉ không lương hoặc Nghỉ chế độ, và chỉ trong vòng n ngày sau ngày nghỉ (E10).
- **R5** Xin nghỉ phép hộ: lập đơn đứng tên nhân viên khi nhân viên không có tài khoản hoặc báo nghỉ bằng lời.
  - Cấp trên trực tiếp, Chủ tịch xin hộ thì coi như đã qua bước của mình: đơn ngắn duyệt ngay; đợt trên 2 ngày do trưởng bộ phận xin hộ chuyển thẳng tới Giám đốc.
  - HCNS xin hộ thì đơn đi đủ tuyến như nhân viên tự gửi.
- **R6** Một người không có hai đơn chờ duyệt hoặc đã duyệt trùng ngày, trừ một đơn buổi sáng và một đơn buổi chiều cùng ngày.
- **R7** Phép năm tính theo năm dương lịch: mỗi tháng làm chính thức được 1 ngày, tối đa 12 ngày/năm.
  - Ngày làm chính thức là ngày sau khi hết thử việc; không thử việc thì là ngày vào làm. Tháng được tính khi làm tròn tháng kể từ ngày làm chính thức (hoặc từ 01/01 với người đã làm chính thức từ năm trước).
  - Hết năm, số phép còn lại không chuyển sang năm sau nhưng vẫn lưu ở dữ liệu năm đó: xem lại năm cũ vẫn thấy đã có, đã nghỉ, còn lại.
  - Người làm trước khi dùng phần mềm: HCNS khai số phép còn tại ngày chốt, có hiệu lực trong năm của ngày chốt; từ ngày chốt cộng tiếp 1 ngày mỗi tháng tròn.
  - HCNS chưa khai ngày vào làm, ngày hết thử việc → vẫn ghi phép năm, phần mềm nhắc HCNS bổ sung (HOSONS).
  - Người nghỉ việc: không cộng phép từ sau ngày nghỉ việc.
- **R8** Phép còn dùng được = phép đã có − đã nghỉ − đang chờ duyệt. Phần vượt thành nghỉ không lương và báo cho người gửi:
  - Còn 2,5 ngày xin 4 ngày → 2 ngày đầu phép năm, 2 ngày sau không lương; nửa ngày lẻ không dùng.
  - Còn dưới nửa ngày mà xin nửa ngày, hoặc còn dưới 1 ngày mà xin nhiều ngày → cả đơn không lương.
  - Đang thử việc → cả đơn không lương, báo ngày bắt đầu làm chính thức.
- **R9** Từ chối đơn, hoặc hủy đơn của người khác, phải ghi lý do.
- **R10** Người nghỉ hủy được đơn đang chờ, hoặc đơn đã duyệt chưa tới ngày nghỉ. Đã tới ngày nghỉ thì chỉ cấp trên, Chủ tịch hoặc HCNS phụ trách hủy thay. Người nghỉ hủy đơn đã duyệt → báo cấp trên trực tiếp.
- **R11** Bảng chấm công: HCNS bấm lấy ngày nghỉ ở bảng lương, phần mềm tự điền ký hiệu (BANGLUONG).
  - Chỉ đơn đã duyệt được điền: Phép năm NP, Nghỉ bù NB, Không lương KL, Nghỉ chế độ CĐ; nửa ngày 1/2P hoặc 1/2K.
  - Đơn còn chờ duyệt → để chờ, báo HCNS.
  - Nghỉ không có đơn, hoặc đơn bị từ chối mà vẫn nghỉ → nghỉ không lương, nhãn "Nghỉ không được đồng ý".
- **R12** Quyền hạn:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Người nghỉ | Gửi đơn của mình; hủy theo R10 | Đơn và quỹ phép của mình; đơn đang chờ ai |
  | Trưởng bộ phận (cấp trên trực tiếp) | Duyệt / xác nhận, từ chối đơn chờ mình; xin hộ cho người thuộc quyền; hủy đơn đã duyệt | Đơn và quỹ phép của người thuộc quyền |
  | Giám đốc | Duyệt, từ chối đơn ở bước Giám đốc | Đơn, quỹ phép của nhân viên các công ty mình phụ trách |
  | Chủ tịch | Duyệt, từ chối mọi đơn; xin hộ cho bất kỳ ai; hủy đơn đã duyệt; khai số phép còn | Tất cả |
  | HCNS, Trưởng phòng HCNS | Xin hộ cho người các công ty mình phụ trách (đơn đi đủ tuyến); hủy đơn đã duyệt; khai số phép còn | Đơn, bảng quỹ phép trong phạm vi phụ trách |
  | Quản trị hệ thống | Không dùng chức năng này | – |

- **R13** Đơn nghỉ cho phép đính kèm tệp (giấy khám bệnh, giấy ra viện, giấy tờ chế độ...). Người nghỉ hoặc người xin hộ đính kèm khi gửi; người duyệt và HCNS xem được.

**Đề xuất**

- **D1** *Chưa đúng* — R3: hiện chỉ đơn gửi sau trong đợt mới cần Giám đốc; đơn trước nếu còn đang chờ vẫn chỉ cần trưởng bộ phận duyệt. Cần: khi đợt vượt 2 ngày, mọi đơn đang chờ của đợt chuyển sang cần Giám đốc.
- **D2** *Bổ sung* — R3: trên đơn chờ duyệt hiện cả đợt nghỉ (các đơn nối liền, tổng số ngày) cho trưởng bộ phận và Giám đốc. Lý do: người duyệt chỉ thấy từng đơn lẻ, khó biết người nghỉ đang chia nhỏ đơn.
- **D3** *Bổ sung* — R3: ngưỡng đợt nghỉ cần Giám đốc (hiện 2 ngày) thành tham số cấu hình do Chủ tịch đặt, theo công ty hoặc theo loại nghỉ (như quy tắc duyệt theo số ngày của Odoo Time Off, SAP). Lý do: mỗi công ty, mỗi loại nghỉ có thể cần mức khác nhau; sửa ngưỡng không phải sửa phần mềm.
- **D4** *Bổ sung* — R7: chính sách phép năm cấu hình được, theo cách Odoo (accrual plan) và SAP (leave quota):
  - Ai cấu hình: Trưởng phòng HCNS lập, Chủ tịch duyệt; áp dụng theo công ty hoặc nhóm chức danh.
  - Mặc định: 12 ngày/năm, cộng 1 ngày mỗi tháng làm chính thức, không chuyển sang năm sau.
  - Thâm niên: cộng thêm ngày phép theo số năm làm việc (Bộ luật Lao động 2019 Điều 114: cứ đủ 5 năm thêm 1 ngày); mức tăng do Chủ tịch đặt, không thấp hơn luật.
  - Hiệu lực: có ngày bắt đầu áp dụng; đổi chính sách không tính lại năm đã qua.
  - Lý do: luật bắt buộc cộng phép thâm niên; hiện mức 12 ngày cố định cho mọi người.
- **D5** *Bổ sung* — R7: người nghỉ việc còn ngày phép chưa nghỉ → chuyển số phép còn sang NGHIVIEC, BANGLUONG để thanh toán. Lý do: Bộ luật Lao động 2019 Điều 113 buộc trả tiền ngày phép chưa nghỉ khi thôi việc.
- **D6** *Chưa đúng* — R6: hiện hai đơn trùng ngày gửi cùng lúc (nhân viên tự gửi và HCNS xin hộ) có thể cùng được lưu. Cần: chỉ nhận một đơn, đơn sau báo trùng.
- **D7** *Chưa đúng* — R13: hiện đơn nghỉ chưa đính kèm được tệp. Cần: thêm đính kèm như các đề nghị khác; nghỉ chế độ nên bắt buộc có giấy tờ (cấu hình theo loại nghỉ).

## 4. Edge case

- **E1** Khoảng nghỉ chỉ toàn ngày nghỉ hằng tuần → bị chặn, kể cả đơn nửa ngày.
- **E2** Đơn trùng ngày lễ, Tết → ngày lễ không trừ vào số ngày nghỉ.
- **E3** Đơn kéo qua năm mới (30/12 đến 02/01) → mỗi ngày trừ vào phép của năm chứa ngày đó.
- **E4** Xin nghỉ bù → chưa có quỹ nghỉ bù để đối chiếu, nên tính như nghỉ không lương.
- **E5** Người nghỉ đã nghỉ việc hoặc bị khóa tài khoản → đơn không còn hiện ở mục chờ duyệt, không ai thao tác được.
- **E6** Nghỉ ốm có giấy khám bệnh, nghỉ thai sản, nghỉ có lý do kèm giấy tờ → ghi Nghỉ chế độ, không hưởng lương công ty: bảng lương tính như nghỉ không lương, phần chế độ do BHXH chi trả. HCNS đổi ký hiệu CĐ thành ký hiệu chế độ đúng (ốm, con ốm, thai sản...).
- **E7** Cấp trên không duyệt, đơn chờ lâu hoặc tới ngày nghỉ vẫn chưa duyệt → đơn treo ở Chờ duyệt. Phần mềm không tự duyệt, không tự chuyển người khác; người nghỉ phải liên hệ trực tiếp (gọi điện) cấp trên. Bảng chấm công để chờ (R11).
- **E8** Người duyệt vắng mặt (công tác, nghỉ dài) → người nghỉ liên hệ trực tiếp; cần người duyệt thay thì Chủ tịch duyệt, hoặc tạo tài khoản cùng vai trò, khai làm cấp trên để duyệt (TAIKHOAN). Người duyệt nghỉ việc hoặc bị khóa → đơn tự chuyển sang cấp trên kế tiếp theo cơ cấu (TOCHUC-R2).
- **E9** Giám đốc ở bước hai không duyệt đơn trưởng bộ phận đã xác nhận → đơn treo ở Chờ Giám đốc; người nghỉ (hoặc trưởng bộ phận) phải liên hệ trực tiếp Giám đốc. Trưởng bộ phận không rút lại được bước xác nhận.
- **E10** Nhân viên nghỉ mà quên gửi đơn → phải chịu nghỉ không lương (R11). HCNS, cấp trên chỉ xin hộ bổ sung (nghỉ chế độ, không lương) hoặc hủy thay đơn đã duyệt trong vòng n ngày sau ngày nghỉ; quá n ngày thì bị chặn.

**Đề xuất**

- **D8** *Chưa đúng* — E1: hiện đơn nửa ngày vào Thứ Bảy, Chủ nhật vẫn được nhận, tính 0,5 ngày. Cần chặn như đơn cả ngày.
- **D9** *Chưa đúng* — E2: hiện ngày lễ, Tết vẫn bị tính vào số ngày nghỉ. Cần lịch nghỉ lễ theo năm do HCNS khai, bỏ ngày lễ khi đếm.
- **D10** *Chưa đúng* — E3: hiện cả đơn tính vào năm của ngày bắt đầu. Cần tách số ngày theo từng năm.
- **D11** *Chưa đúng* — E4: hiện nghỉ bù được ghi NB, tính là nghỉ có lương. Cần ghi KL như nghỉ không lương cho tới khi có quỹ nghỉ bù.
- **D12** *Bổ sung* — E4: quỹ nghỉ bù (như Odoo, SAP: cấp ngày nghỉ bù khi làm thêm giờ, ngày nghỉ được duyệt), có hạn dùng. Có quỹ thì nghỉ bù trong quỹ được hưởng lương, phần vượt thành không lương như R8. Lý do: E4 hiện buộc nghỉ bù thành không lương, người làm thêm bị thiệt.
- **D13** *Bổ sung* — E7, E9: nhắc tự động người duyệt khi đơn chờ quá X giờ (cấu hình, gợi ý 24 giờ làm việc), nhắc lại mỗi ngày và báo người nghỉ đơn vẫn chờ. Lý do: giảm số lần phải gọi điện; vẫn giữ nguyên tắc không tự duyệt.
- **D14** *Bổ sung* — E8: ủy quyền duyệt khi vắng mặt (như Odoo, SAP): người duyệt khai người duyệt thay và khoảng ngày vắng; trong khoảng đó đơn chuyển cho người được ủy quyền, lịch sử ghi rõ duyệt thay. Lý do: thay cho việc tạo tài khoản cùng vai trò, tránh tài khoản trùng người và sai cơ cấu.
- **D15** *Chưa đúng* — E10: hiện xin hộ cho ngày đã qua và hủy thay đơn đã duyệt không giới hạn số ngày. Cần chặn khi đã qua n ngày.
- **D16** *Bổ sung* — E10: n là tham số cấu hình do Chủ tịch đặt (gợi ý: tới ngày HCNS chốt bảng chấm công của tháng, như khóa kỳ chấm công của ERP). Lý do: sửa ngày nghỉ sau khi đã tính lương làm lệch bảng lương đã duyệt.

## 5. Input & Output

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Người nghỉ | Người đứng tên đơn | Bắt buộc. Mặc định là người lập; chọn người khác khi xin hộ (R5) | Nguyễn Văn A |
| Loại nghỉ | Phép năm, nghỉ bù, không lương, nghỉ chế độ, đi muộn / về sớm | Bắt buộc | Nghỉ phép năm |
| Từ ngày | Ngày bắt đầu nghỉ | Bắt buộc. Không là ngày đã qua nếu tự gửi (R4) | 05/01/2027 |
| Đến ngày | Ngày kết thúc | Không bắt buộc; trống là nghỉ một ngày; không trước Từ ngày | 07/01/2027 |
| Buổi | Cả ngày, buổi sáng hoặc buổi chiều | Nghỉ nửa ngày chỉ cho đơn một ngày | Buổi chiều |
| Từ giờ – Đến giờ | Khoảng giờ đi muộn / về sớm | Bắt buộc với đi muộn / về sớm; giờ:phút, giờ kết thúc sau giờ bắt đầu; chỉ một ngày | 08:00 – 10:00 |
| Lý do | Lý do nghỉ | Bắt buộc, tối đa 1.000 ký tự | Việc gia đình |
| Số ngày | Phần mềm tự đếm ngày làm việc trong khoảng, bỏ ngày nghỉ hằng tuần (mặc định Thứ Bảy, Chủ nhật) | Không nhập; nửa ngày tính 0,5 | 3 |

**Theo loại nghỉ**

| | Nghỉ phép năm | Nghỉ bù | Nghỉ không lương | Nghỉ chế độ | Đi muộn / Về sớm |
|---|---|---|---|---|---|
| Trừ quỹ phép năm | Có; phần thiếu thành không lương (R8) | Không | Không | Không | Không |
| Xin hộ cho ngày đã qua | Không | Không | Được (R4) | Được (R4) | Không |
| Tính vào đợt nghỉ (R3) | Có | Có | Có | Có | Không |
| Báo người cần biết khi duyệt | Có | Có | Có | Có | Không |
| Ký hiệu chấm công | NP (1/2P) | NB (1/2P) | KL (1/2K) | CĐ | Chỉ đếm số lần |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Đơn nghỉ; đơn phép năm vượt quỹ tách thành hai đơn phép năm và không lương | Khi gửi | Danh sách đơn của người nghỉ; mục Chờ tôi duyệt của người duyệt |
| Thông báo chờ duyệt (kèm số ngày của đợt nếu trên 2 ngày) | Khi gửi; khi trưởng bộ phận xác nhận | Trưởng bộ phận; Giám đốc ở bước hai |
| Quỹ phép của người xin trên đơn chờ duyệt | Khi người duyệt mở đơn | Người duyệt: phép đã có, đã nghỉ, đang chờ, còn lại sau đơn này, các loại nghỉ khác |
| Thông báo kết quả | Khi duyệt, từ chối, xác nhận, hoặc người khác hủy đơn | Người nghỉ; trưởng bộ phận đã xác nhận cũng được báo khi Giám đốc từ chối |
| Thông báo cho người cần biết | Khi đơn nghỉ được duyệt (trừ đi muộn / về sớm) | Giám đốc của người nghỉ, Trưởng phòng HCNS phụ trách, Chủ tịch, cấp trên trực tiếp |
| Thông báo hủy đơn đã duyệt | Khi người nghỉ tự hủy đơn đã duyệt | Cấp trên trực tiếp (hoặc Chủ tịch) |
| Quỹ phép năm theo từng năm | Mỗi khi xem | Ô phép năm của nhân viên; bảng Thống kê phép năm cho HCNS, cấp trên |
| Ngày nghỉ đã duyệt theo tháng | Khi HCNS lấy ngày nghỉ ở bảng lương | Bảng chấm công ở Bảng lương (TIMORI ONE) và Lương (TIMORI ONE · Kế toán) |
| Số đơn chờ duyệt | Mỗi khi xem; bản tin nhắc việc hằng ngày | Người duyệt |
| Số liệu đánh giá | Khi đánh giá hiệu quả | Thời gian xử lý đơn của người duyệt, số lần đi muộn / về sớm (HIEUQUA) |
| Lịch sử | Mỗi thao tác | Ai làm, lúc nào, ghi chú |

**Đề xuất**

- **D17** *Bổ sung* — Output: báo Giám đốc ngay khi có đơn đợt trên 2 ngày (để biết trước), không chờ trưởng bộ phận xác nhận. Lý do: R3 yêu cầu báo ngay đơn dài; hiện Giám đốc chỉ biết sau bước xác nhận.

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| ├ Nghỉ phép › tab Đơn của tôi | Xin nghỉ, xin nghỉ phép hộ, xem, hủy |
| ├ Nghỉ phép › tab Chờ tôi duyệt | Duyệt, xác nhận, từ chối |
| ├ Nghỉ phép › tab Đơn của nhân viên | Xem, hủy |
| └ Nghỉ phép › tab Thống kê phép năm (người thường thấy "Phép năm của tôi") | Xem quỹ phép theo năm, khai số phép còn |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người nghỉ | Bất kỳ vai trò nào trừ Quản trị hệ thống | Có cấp trên trực tiếp; đã có ngày vào làm và hết thử việc | test.nhanvien |
| Trưởng bộ phận | Bất kỳ vai trò nào | Là cấp trên trực tiếp của người nghỉ | test.truongbp |
| Giám đốc (bước hai) | Giám đốc khối (màn hình phân quyền ghi "Giám đốc nhóm") | Được giao công ty của người nghỉ (VHS) | test.giamdoc |
| Chủ tịch | Chủ tịch | Duyệt đơn của người chưa khai cấp trên; xin hộ cho bất kỳ ai | test.chutich |
| HCNS | Nhân viên HCNS | Phụ trách công ty của người nghỉ | test.hcns |
| Trưởng phòng HCNS | Trưởng phòng HCNS | Duyệt số phép còn do HCNS khai; nhận thông báo khi đơn được duyệt | test.truonghcns |
| Người đang thử việc (R8) | Bất kỳ | Ngày hết thử việc sau hôm nay | test.thuviec |
| Người chưa khai cấp trên (R2) | Bất kỳ | Không có cấp trên, không thuộc phòng ban nào | test.khongcaptren |

**Kịch bản thử nhanh:**

1. test.nhanvien → Công việc & Nghỉ phép › Nghỉ phép → Xin nghỉ: phép năm 1 ngày làm việc sắp tới → Gửi. Mong đợi: Chờ duyệt, người duyệt là test.truongbp.
2. test.truongbp → Nghỉ phép › Chờ tôi duyệt: thấy quỹ phép của test.nhanvien trên đơn → Duyệt. Mong đợi: Đã duyệt, phép còn lại giảm 1 ngày; test.giamdoc, test.truonghcns, test.chutich nhận thông báo.
3. test.nhanvien xin phép năm 3 ngày liền nhau. Mong đợi: báo ngay đơn cần Giám đốc; test.truongbp bấm Xác nhận → test.giamdoc Duyệt → Đã duyệt (R3).
4. test.nhanvien gửi 3 đơn 1 ngày nối liền, chưa ai duyệt. Mong đợi: cả 3 đơn cần Giám đốc (R3; hiện chỉ đơn thứ 3, xem D1).
5. test.nhanvien thử xin nghỉ cho ngày hôm qua. Mong đợi: bị chặn (R4).
6. test.hcns → Xin nghỉ cho test.nhanvien2, Nghỉ không lương, ngày hôm qua → Gửi. Mong đợi: vẫn chờ test.truongbp duyệt (R5).
7. Đơn của bước 1 để nguyên không duyệt qua ngày nghỉ. Mong đợi: đơn vẫn Chờ duyệt, không tự duyệt, không tự chuyển (E7).
8. test.hcns → Thống kê phép năm, chọn năm trước. Mong đợi: vẫn thấy phép đã có, đã nghỉ, còn lại của năm đó; năm nay không cộng số dư năm trước (R7).
