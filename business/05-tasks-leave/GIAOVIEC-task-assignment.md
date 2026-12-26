# Giao việc `GIAOVIEC`

> **Căn cứ:** Quy định Chủ tịch ngày 08/12/2026, 11/12/2026, 14/12/2026, 19/12/2026, 20/12/2026 và 23/12/2026; kết luận họp rà soát nghiệp vụ tháng 12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần giao việc), `app/services/offboard.py` (bàn giao khi nghỉ việc) · **Cập nhật:** 25/12/2026

**Mô tả:** Cấp trên giao cho cấp dưới những việc phát sinh có hạn hoàn thành, ngoài kế hoạch đã đăng ký đầu tháng. Người nhận nhận việc (không bấm thì phần mềm tự tính đã nhận sau 24 giờ), cập nhật tiến độ, trao đổi và gửi tệp ngay trong việc, rồi báo xong; người giao xác nhận hoàn thành hoặc trả lại. Việc có thể có người phối hợp, được giao lại cho cấp dưới, xin gia hạn, dừng khi không còn cần, hoặc chuyển cho người khác khi người nhận không làm. Mọi việc giao cho người khác tự vào nhóm C (phát sinh) trong nhiệm vụ tháng của người làm để cấp trên chấm điểm cuối tháng.

---

## 1. Luồng hoạt động

```plantuml
@startuml GIAOVIEC
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 320

|Người giao|
start
:Giao việc: tên việc, người nhận,\nngười phối hợp, hạn hoàn thành;
|TIMORI ONE|
:Thêm việc vào nhóm C nhiệm vụ tháng\ncủa người nhận và người phối hợp;
|Người nhận|
if (Quá 24 giờ chưa bấm Nhận việc?) then (Có)
  |TIMORI ONE|
  :Tự động nhận việc, báo người nhận;
else (Không)
  |Người nhận|
  :Nhận việc;
endif
|Người nhận|
repeat
  :Thực hiện, cập nhật tiến độ,\ntrao đổi, đính kèm tệp;
  if (Kịp hạn?) then (Không)
    :Xin gia hạn;
    |Người giao|
    if (Trả lời đề nghị gia hạn) then (Đồng ý)
      :Đổi sang hạn mới;
    else (Từ chối)
      :Giữ hạn cũ;
    endif
  else (Có)
  endif
  |Người nhận|
  if (Việc còn cần?) then (Không)
    :Đề nghị dừng;
    |Người giao|
    if (Trả lời đề nghị dừng) then (Đồng ý)
      :Việc đã dừng,\nphần đã làm vẫn được chấm;
      stop
    else (Không đồng ý)
    endif
  else (Có)
  endif
  |Người nhận|
  :Báo xong;
  |Người giao|
  :Kiểm tra kết quả;
backward :Việc bị trả lại,\ntiến độ tối đa 90%;
repeat while (Quyết định) is (Trả lại) not (Xác nhận hoàn thành)
:Xác nhận hoàn thành,\nchọn mức đánh giá gợi ý;
|Cấp trên trực tiếp|
:Chấm việc trong nhiệm vụ tháng;
stop
@enduml
```

Ngoài luồng chính, trước khi việc kết thúc người giao còn có thể: đổi người nhận (E3), dừng hoặc hủy việc (R11), xác nhận thẳng khi người nhận chưa báo xong (E9). Người nhận có cấp dưới thì giao lại một phần cho cấp dưới (R8).

## 2. Sơ đồ trạng thái

### 2.1. Việc

```mermaid
stateDiagram-v2
    state "Mới giao (open)" as open
    state "Đang làm (doing)" as doing
    state "Báo xong – chờ xác nhận (reported)" as reported
    state "Bị trả lại (returned)" as returned
    state "Hoàn thành (done)" as done
    state "Đã dừng – không cần nữa (stopped)" as stopped
    state "Đã hủy (cancelled)" as cancelled
    [*] --> open: Giao việc
    [*] --> doing: Tự tạo việc cho mình
    open --> doing: Nhận việc hoặc tự động nhận
    doing --> open: Đổi người nhận
    doing --> reported: Báo xong
    reported --> done: Xác nhận
    reported --> returned: Trả lại
    returned --> reported: Báo xong lại
    doing --> done: Người giao xác nhận thẳng
    doing --> stopped: Dừng
    doing --> cancelled: Hủy
    done --> [*]
    stopped --> [*]
    cancelled --> [*]
```

Xác nhận thẳng, dừng, hủy, đổi người nhận làm được cả ở Mới giao và Bị trả lại; dừng, hủy làm được cả ở Báo xong. Bị trả lại về Đang làm khi người nhận nhận lại hoặc cập nhật tiến độ. Việc giao nhầm có thể xóa hẳn (R12). Đề nghị gia hạn, đề nghị dừng là đơn gắn vào việc, không đổi trạng thái việc.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Mới giao | `open` | Đã giao, người nhận chưa nhận. Vào lại trạng thái này khi đổi người nhận |
| Đang làm | `doing` | Người nhận đã nhận (tự bấm hoặc phần mềm tự tính sau thời hạn ở R2) và đang thực hiện. Tự nhận thì đánh dấu `auto_accepted` |
| Báo xong – chờ xác nhận | `reported` | Người nhận đã báo xong, chờ người giao xác nhận |
| Bị trả lại | `returned` | Người giao trả lại, người nhận làm tiếp |
| Hoàn thành | `done` | Người giao đã xác nhận; việc tự tạo thì người làm báo xong là hoàn thành |
| Đã dừng – không cần nữa | `stopped` | Việc không còn cần; phần đã làm vẫn được chấm trong nhiệm vụ tháng |
| Đã hủy | `cancelled` | Việc bị hủy; không chấm trong nhiệm vụ tháng |

### 2.2. Đề nghị gia hạn

```mermaid
stateDiagram-v2
    state "Chờ trả lời (ext_due)" as wait
    state "Đồng ý (ext_ok)" as ok
    state "Từ chối (ext_no)" as no
    state "Bị bỏ (ext_due trống)" as drop
    [*] --> wait: Người nhận xin gia hạn
    wait --> ok: Người giao đồng ý
    wait --> no: Người giao từ chối
    wait --> drop: Việc thay đổi trước khi trả lời
    ok --> [*]
    no --> [*]
    drop --> [*]
```

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ trả lời | `ext_due` có giá trị | Đã gửi hạn mới, chờ người giao |
| Đồng ý | `ext_ok` | Hạn mới thay hạn cũ, cộng một lần gia hạn |
| Từ chối | `ext_no` | Giữ hạn cũ |
| Bị bỏ | `ext_due` trống | Đơn hết hiệu lực, không cần trả lời (R7) |

### 2.3. Đề nghị dừng

```mermaid
stateDiagram-v2
    state "Chờ trả lời (stop_req)" as wait
    state "Đồng ý (stop_ok)" as ok
    state "Không đồng ý (stop_no)" as no
    state "Bị bỏ (stop_req trống)" as drop
    [*] --> wait: Người nhận đề nghị dừng
    wait --> ok: Người giao đồng ý
    wait --> no: Người giao không đồng ý
    wait --> drop: Việc thay đổi trước khi trả lời
    ok --> [*]
    no --> [*]
    drop --> [*]
```

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ trả lời | `stop_req` có giá trị | Đã gửi đề nghị, chờ người giao |
| Đồng ý | `stop_ok` | Việc chuyển Đã dừng |
| Không đồng ý | `stop_no` | Người nhận làm tiếp |
| Bị bỏ | `stop_req` trống | Đơn hết hiệu lực, không cần trả lời (R7) |

## 3. Quy tắc nghiệp vụ

- **R1** Chỉ giao việc và chọn người phối hợp trong phạm vi sau. Ai cũng tự tạo được việc cho mình. Cấp dưới các cấp, phòng ban dùng chung: xem TOCHUC.

  | Người giao | Giao việc cho | Chọn phối hợp |
  |---|---|---|
  | Chủ tịch | Mọi người | Mọi người |
  | Giám đốc | Nhân viên công ty mình phụ trách; người phòng ban dùng chung được gán công ty đó | Nhân viên công ty mình phụ trách; người phòng ban dùng chung |
  | Người khác | Cấp dưới các cấp | Cấp dưới các cấp |

- **R2** Quá thời hạn nhận việc kể từ lúc giao mà người nhận chưa bấm Nhận việc thì phần mềm tự tính là đã nhận và báo người nhận. Thời hạn là tham số cấu hình, mặc định 24 giờ. Không tính ngày nghỉ hằng tuần (mặc định Thứ Bảy, Chủ nhật): giao 10 giờ thứ Sáu thì 10 giờ thứ Hai mới tự nhận. Không áp dụng cho việc tự tạo.
- **R3** Người giao chỉ nhắc nhận việc khi việc còn Mới giao. Hai lần nhắc cách nhau ít nhất một khoảng tối thiểu; khoảng này là tham số cấu hình, mặc định 4 giờ.
- **R5** Tiến độ:
  - Người nhận ghi tiến độ từ 0 đến 99%; báo xong thì thành 100%.
  - Bị trả lại thì tiến độ còn tối đa 90%.
  - Việc cha (việc mà người chính đã giao lại cho cấp dưới) có tiến độ bằng trung bình cộng tiến độ các việc con do người chính giao, không tính việc con đã dừng hoặc hủy; việc con hoàn thành tính 100%. Việc cha tối đa 95% cho tới khi người chính tự báo xong. Việc con người phối hợp tự giao không tính vào.
  - Hai ý trên gặp nhau: việc cha bị trả lại thì về tối đa 90%; lần cập nhật việc con kế tiếp tính lại theo trung bình cộng.
- **R6** Mỗi việc chỉ một đề nghị gia hạn đang chờ. Hạn mới phải sau hạn hiện tại và sau hôm nay. Việc con không gia hạn quá hạn việc gốc; muốn vậy người giao lại phải xin gia hạn việc gốc trước. Việc tự tạo không xin gia hạn.
- **R7** Đề nghị đang chờ bị bỏ khi:
  - Người giao tự đổi hạn, hoặc người nhận báo xong: bỏ đề nghị gia hạn.
  - Đổi người nhận, người giao xác nhận hoàn thành, dừng hoặc hủy việc, bàn giao do nghỉ việc: bỏ cả đề nghị gia hạn và đề nghị dừng.
- **R8** Giao lại tối đa 2 lần (việc gốc → con → cháu). Người chính và người phối hợp chỉ giao lại cho cấp dưới của mình, cùng công ty với việc gốc, hạn không quá hạn việc gốc. Người giao lại vẫn chịu trách nhiệm và được chấm việc gốc.
- **R9** Còn việc con do người chính giao lại chưa kết thúc thì:
  - Người chính không được báo xong.
  - Không được đổi người chính.
  - Không được bỏ người phối hợp đang có việc con chưa xong.
- **R10** Việc giao cho người khác tự vào nhóm C (phát sinh) trong nhiệm vụ tháng của người chính và từng người phối hợp, chấm như nhau. Nhóm A (nhân viên tự khai báo), B (cấp trên bổ sung) và cách chấm: xem NVTHANG. Việc kéo dài nhiều tháng thì mỗi tháng có một dòng, chấm phần làm được trong tháng theo mốc từng tháng. Việc tự tạo không vào nhiệm vụ tháng.
- **R11** Dừng: phần đã làm vẫn được chấm trong nhiệm vụ tháng theo tiến độ lúc dừng. Hủy: không chấm. Cả hai áp dụng luôn cho việc con, việc cháu đang mở.
- **R12** Chỉ xóa hẳn việc chưa có tiến độ, chưa từng báo xong, không có việc con. Còn lại phải hủy để giữ lịch sử.
- **R13** Quyền theo vai trò:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Người giao | Khi việc chưa kết thúc: sửa, đổi hạn, đổi người nhận, chọn người phối hợp, nhắc nhận việc, trả lời đề nghị gia hạn và đề nghị dừng, xác nhận, trả lại, dừng, hủy, xóa (R12); trao đổi, đính kèm và xóa mọi tệp | Việc mình giao và việc con của nó |
  | Người chịu trách nhiệm chính | Khi việc chưa kết thúc: nhận việc, cập nhật tiến độ, báo xong, xin gia hạn, đề nghị dừng, giao lại (R8); trao đổi, đính kèm, xóa tệp mình tải lên | Việc của mình và việc con của nó |
  | Người phối hợp | Trao đổi, đính kèm tệp, giao lại (R8). Không báo xong | Việc mình phối hợp |
  | Cấp trên các cấp của người nhận | – | Việc và bảng tổng hợp của người thuộc quyền |
  | Giám đốc | Giao việc theo R1 | Việc của nhân viên các công ty mình phụ trách |
  | Chủ tịch | Mọi thao tác của người giao trên mọi việc | Mọi việc |
  | Quản trị hệ thống, tài khoản đã tắt chức năng Công việc | Không dùng chức năng này | – |

- **R14** Mọi việc phải có hạn hoàn thành, không trước hôm nay. Khi sửa không được bỏ hạn; việc cũ chưa có hạn thì phải bổ sung.

*R4 (bắt buộc ghi kết quả, lý do) đã bỏ theo kết luận họp; số R4 không dùng lại. Ghi kết quả khi báo xong và lý do khi trả lại, từ chối, dừng, hủy là không bắt buộc.*

**Đề xuất**

- **D1** *Chưa đúng* — R2: hiện tự nhận sau 8 giờ, cố định trong phần mềm; cần mặc định 24 giờ và cấu hình được theo D2.
- **D2** *Bổ sung* — Chuẩn hoá tham số Giao việc theo cách ERP làm (Odoo Project, Jira SLA): một bảng tham số gồm thời hạn tự nhận (R2, mặc định 24 giờ), khoảng cách nhắc nhận (R3, 4 giờ), số ngày đứng yên (E5, 2 ngày làm việc), ngưỡng nguy cơ trễ (E6, 2 ngày, 50%). Chủ tịch (hoặc người được Chủ tịch uỷ quyền) cấu hình; giá trị tập đoàn là mặc định, từng công ty được ghi đè; giá trị mới áp dụng cho việc giao sau thời điểm lưu, việc đang chờ giữ mốc cũ; thời hạn tính theo lịch làm việc của công ty (ngày nghỉ hằng tuần và ngày lễ, E7); mỗi lần đổi ghi lịch sử ai đổi, lúc nào. Lý do: tham số cố định trong phần mềm thì đổi chính sách phải sửa code, và đổi giữa chừng làm việc đang chờ bị tính sai mốc.
- **D3** *Chưa đúng* — R4 đã bỏ: hiện phần mềm vẫn bắt buộc ghi kết quả khi báo xong, ghi lý do khi xin gia hạn, trả lại, đề nghị dừng, không đồng ý dừng, dừng; cần cho để trống.
- **D4** *Bổ sung* — Khi hủy, trả lại, từ chối gia hạn, không đồng ý dừng: cho chọn nhanh lý do từ danh mục có sẵn (như "lý do thất bại" của Odoo), vẫn không bắt buộc. Lý do: bỏ hẳn lý do thì về sau không ai biết vì sao việc bị hủy hay bị trả lại, khó đối chiếu khi chấm nhiệm vụ tháng.
- **D5** *Chưa đúng* — R5: hiện tiến độ việc cha chỉ tăng, không giảm (lấy mức cao hơn giữa tiến độ đang có và trung bình các việc con), người chính vẫn ghi tay được; cần đúng bằng trung bình cộng, tự giảm khi việc con giảm, và không cho ghi tay khi việc cha đang có việc con.
- **D6** *Bổ sung* — R10: làm rõ việc được giao khi nhiệm vụ tháng chưa được duyệt thì vào nhóm nào (họp định nghĩa nhóm C là việc giao sau khi đã duyệt nhiệm vụ tháng; hiện phần mềm luôn đưa vào nhóm C). Quyết định ghi ở NVTHANG. Lý do: tránh một việc bị đếm vào nhóm sai, ảnh hưởng cách chấm A/B.

## 4. Edge case

*Khi giao và đổi người*

- **E1** Giao một việc cho nhiều công ty → mỗi công ty một việc riêng, theo dõi và chấm riêng. Tối đa 30 công ty.
- **E2** Nhiệm vụ tháng này đã chốt → việc vào nhiệm vụ tháng sau.
- **E3** Người nhận không làm, người giao đổi người nhận → việc về Mới giao, tiến độ của người mới tính từ 0, thời hạn tự nhận (R2) tính lại từ lúc đổi. Đề nghị gia hạn và đề nghị dừng đang chờ bị bỏ. Người nhận cũ được báo, và vẫn được chấm phần việc đó trong nhiệm vụ tháng như một việc bị dừng: theo tiến độ lúc đổi.
- **E4** Người nhận nghỉ việc → mọi việc đang làm của họ chuyển cho cấp trên trực tiếp của người đó; giữ tiến độ, người nhận mới phải nhận lại. Đề nghị đang chờ bị bỏ. Dòng nhiệm vụ tháng của người nghỉ giữ nguyên để cấp trên chấm tháng cuối. Nếu cấp trên chính là người giao thì việc thành việc tự theo dõi của cấp trên.
- **E12** Người giao nghỉ việc → việc họ đã giao chuyển cho cấp trên trực tiếp của họ theo dõi tiếp (xem NGHIVIEC).

*Trong quá trình làm*

- **E5** Quá 2 ngày làm việc người nhận không cập nhật (tiến độ, trao đổi, tệp) → việc đứng yên, nhắc người nhận và báo người giao. Cập nhật ở việc con cũng tính.
- **E6** Việc ưu tiên Cao còn từ 0 đến 2 ngày tới hạn mà tiến độ dưới 50% → báo người giao có nguy cơ trễ.
- **E7** Ngày lễ → tính là ngày nghỉ khi tính thời hạn tự nhận, ngày đứng yên, ngày trễ.
- **E8** Tệp giả dạng (đổi đuôi) → bị từ chối.

*Khi kết thúc việc*

- **E9** Người giao xác nhận khi người nhận chưa báo xong → được. Ngày hoàn thành là ngày xác nhận.
- **E10** Người giao chọn mức đánh giá khi xác nhận → là gợi ý cho cấp trên chấm nhiệm vụ tháng. Nếu người giao chính là cấp trên đó thì thành luôn kết quả chấm.
- **E11** Người giao xác nhận đúng lúc người nhận báo xong lại → chỉ tính một thao tác; việc đã Hoàn thành không bị đưa về Báo xong.

**Đề xuất**

- **D7** *Chưa đúng* — E3: hiện đổi người nhận chỉ bỏ đề nghị gia hạn, đề nghị dừng đang chờ vẫn còn (người mới "thừa hưởng" đề nghị của người cũ); và dòng nhiệm vụ tháng chưa chấm của người cũ bị gỡ nên người cũ không được chấm. Cần bỏ cả đề nghị dừng, giữ dòng của người cũ ghi tiến độ lúc đổi và ghi chú "đổi người nhận", chấm như việc bị dừng (R11).
- **D8** *Bổ sung* — E4, E12: thống nhất với NGHIVIEC. Hiện khi lập kế hoạch bàn giao, trưởng bộ phận chọn được người nhận bất kỳ, cấp trên trực tiếp chỉ là mặc định khi bỏ trống. Đề nghị: cấp trên trực tiếp là người nhận mặc định, trưởng bộ phận đổi được sang người khác khi lập kế hoạch bàn giao; không có cấp trên thì chuyển Chủ tịch. Ghi chung một quy tắc ở NGHIVIEC, ở đây chỉ trỏ tới. Lý do: hai tài liệu nói khác nhau thì việc của người nghỉ có thể rơi vào người không quản lý họ.
- **D9** *Chưa đúng* — E7: hiện chỉ bỏ ngày nghỉ hằng tuần, ngày lễ vẫn tính là ngày làm việc; cần dùng lịch ngày lễ của công ty (D2).
- **D10** *Chưa đúng* — E8: hiện chỉ xét đuôi tệp; cần kiểm tra nội dung thật của tệp.
- **D11** *Chưa đúng* — E11: hiện hai thao tác gần nhau có thể đưa việc đã Hoàn thành về Báo xong; cần thao tác sau bị từ chối và báo việc đã được xử lý.

## 5. Input & Output

### 5.1. Việc

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Tên việc | Việc cần làm | Bắt buộc; tối đa 300 ký tự | Rà soát hợp đồng thuê kho Q4 |
| Nội dung | Yêu cầu chi tiết | Không bắt buộc; tối đa 4.000 ký tự | Đối chiếu đơn giá, thời hạn thuê |
| Người chịu trách nhiệm chính | Người làm và báo xong | Không bắt buộc; bỏ trống là tự tạo việc cho mình; chỉ chọn người trong phạm vi R1 | Nguyễn Văn A |
| Người phối hợp | Người cùng làm, cùng được chấm | Không bắt buộc; một hay nhiều người trong phạm vi R1 | Trần Thị B |
| Công ty của việc | Công ty tính việc | Không bắt buộc; trong phạm vi người giao phụ trách; bỏ trống thì lấy công ty của người nhận nếu họ chỉ thuộc một công ty; chọn nhiều công ty (tối đa 30) thì mỗi công ty một việc (E1) | VHS |
| Hạn hoàn thành | Ngày phải xong | Bắt buộc; không trước hôm nay (R14) | 31/12/2026 |
| Mức ưu tiên | Độ gấp | Cao, Trung bình (mặc định) hoặc Thấp | Cao |
| Mốc từng tháng | Tiến độ lũy kế cần đạt cuối mỗi tháng | Chỉ với việc kéo dài nhiều tháng; bỏ trống thì chia đều; mốc sau không thấp hơn mốc trước; tháng cuối luôn 100% | T1 40%, T2 100% |
| Tiến độ | Phần đã làm | Người nhận ghi 0–99%; báo xong thành 100% (R5) | 50% |
| Kết quả thực hiện | Người nhận mô tả kết quả khi báo xong | Không bắt buộc | Đã gửi bản rà soát |
| Mức đánh giá | Người giao gợi ý khi xác nhận | Không bắt buộc; một trong 5 mức (xem NVTHANG) | Tốt |
| Trao đổi | Tin nhắn trong việc | Tối đa 2.000 ký tự | Anh xem lại điều 5 |
| Tệp đính kèm | Tài liệu kèm việc | PDF, ảnh, Word, Excel, PowerPoint, CSV, TXT, ZIP, RAR; mỗi tệp tối đa 10 MB; mỗi việc tối đa 20 tệp | hop-dong.pdf |

Khác nhau theo loại việc:

| | Giao cho người khác | Tự tạo cho mình | Giao lại (việc con) |
|---|---|---|---|
| Trạng thái khi tạo | Mới giao | Đang làm | Mới giao |
| Báo xong | Chờ người giao xác nhận | Hoàn thành ngay | Chờ người giao lại xác nhận |
| Xin gia hạn | Được | Không | Được, không sau hạn việc gốc |
| Vào nhiệm vụ tháng | Nhóm C của người chính và người phối hợp | Không | Nhóm C của người nhận việc con |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Việc | Khi giao, giao lại | Việc của tôi, Việc tôi giao, Việc của nhóm |
| Dòng nhiệm vụ tháng | Khi giao, thêm người phối hợp, đổi người nhận, và đầu mỗi tháng với việc còn dở | Nhóm C nhiệm vụ tháng của người chính và từng người phối hợp; dòng tháng cũ ghi tiến độ lúc hết tháng và gợi ý mức tự đánh giá |
| Thông báo giao việc | Khi giao, đổi người nhận, thêm hoặc bỏ người phối hợp | Người nhận, người phối hợp, người nhận cũ; cấp trên trực tiếp của họ nếu khác người giao |
| Thông báo trong quá trình làm | Tự động nhận, nhắc nhận việc, đổi hạn, trao đổi, thêm tệp, báo xong, xin gia hạn, đề nghị dừng | Bên còn lại (người giao hoặc người nhận); người phối hợp khi có trao đổi |
| Thông báo kết thúc | Xác nhận, trả lại, dừng, hủy, xóa | Người nhận; người phối hợp khi dừng, hủy hoặc xác nhận thẳng; người nhận việc con khi việc gốc bị dừng hoặc hủy |
| Bản tin nhắc việc hằng ngày | Mỗi ngày | Người nhận: việc chưa nhận, đứng yên, quá hạn, đến hạn hôm nay hoặc ngày mai. Người giao: việc chờ xác nhận, xin gia hạn, đề nghị dừng, đứng yên, có nguy cơ trễ |
| Bảng tổng hợp theo người nhận | Mỗi khi xem | Người giao và cấp trên: số việc đang giữ, quá hạn, đứng yên, tự động nhận, xin gia hạn, tỷ lệ xong đúng hạn 90 ngày gần nhất |
| Lịch sử | Mỗi thao tác, kể cả thao tác phần mềm tự làm | Trong việc: ai làm, lúc nào, ghi chú |

### 5.2. Đề nghị gia hạn

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Hạn mới | Ngày xin lùi tới | Bắt buộc; sau hạn hiện tại và sau hôm nay; việc con không sau hạn việc gốc (R6) | 05/01/2027 |
| Lý do | Vì sao cần thêm thời gian | Không bắt buộc | Chờ đối tác gửi số liệu |
| Ý kiến người giao | Khi đồng ý hoặc từ chối | Không bắt buộc | Đồng ý, không lùi thêm |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Đề nghị chờ trả lời | Khi gửi | Người giao; bản tin hằng ngày của người giao |
| Hạn mới, số lần gia hạn tăng 1 | Khi đồng ý | Việc và dòng nhiệm vụ tháng chưa chấm; báo người nhận |
| Giữ hạn cũ | Khi từ chối | Báo người nhận |

### 5.3. Đề nghị dừng

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Lý do | Vì sao việc không còn cần | Không bắt buộc; chỉ người chính gửi, khi việc chưa kết thúc và chưa có đề nghị dừng khác đang chờ | Khách hàng đã hủy yêu cầu |
| Ý kiến người giao | Khi đồng ý hoặc không đồng ý | Không bắt buộc; đồng ý mà bỏ trống thì lấy lý do của người nhận | Đồng ý dừng |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Đề nghị chờ trả lời | Khi gửi | Người giao; bản tin hằng ngày của người giao |
| Việc Đã dừng, việc con đang mở cũng dừng | Khi đồng ý | Dòng nhiệm vụ tháng ghi tiến độ lúc dừng (R11); báo người nhận, người phối hợp, người nhận việc con |
| Người nhận làm tiếp | Khi không đồng ý | Báo người nhận |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| ├ Giao việc | Giao, nhận, cập nhật tiến độ, báo xong, xác nhận, trả lại, đổi người nhận, dừng, hủy. Tab Việc của tôi, Việc tôi giao, Việc của nhóm, Tổng hợp |
| └ Việc của tôi | Tạo việc, giao việc; xem việc đang làm, việc phối hợp, việc chờ xác nhận, xin gia hạn, đề nghị dừng |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người giao | Bất kỳ vai trò nào trừ Quản trị hệ thống | Là cấp trên (trực tiếp hoặc các cấp) của người nhận | test.truongbp |
| Người chịu trách nhiệm chính | Bất kỳ vai trò nào trừ Quản trị hệ thống | Thuộc quyền người giao | test.nhanvien |
| Người phối hợp, người nhận thay | Bất kỳ vai trò nào trừ Quản trị hệ thống | Thuộc quyền người giao | test.nhanvien2 |
| Người giao lại cho cấp dưới | Bất kỳ vai trò nào | Nhận việc từ cấp trên và có cấp dưới của mình | test.truongbp (nhận việc từ test.giamdoc) |
| Giám đốc | Giám đốc khối (màn hình phân quyền ghi "Giám đốc nhóm") | Được giao công ty VHS; giao được cho mọi nhân viên VHS | test.giamdoc |
| Chủ tịch | Chủ tịch | Làm được mọi thao tác của người giao trên mọi việc | test.chutich |
| Người ngoài phạm vi (thử chặn R1) | Bất kỳ | Không thuộc quyền người giao | test.ketoan (khác phòng với test.truongbp) |

**Kịch bản thử nhanh:**

1. Đăng nhập test.truongbp → Công việc & Nghỉ phép › Giao việc → giao một việc cho test.nhanvien, người phối hợp test.nhanvien2, hạn 3 ngày tới, ưu tiên Cao. Thử giao thêm một việc không có hạn, và một việc cho test.ketoan. Mong đợi: việc đầu ở Mới giao; việc không hạn bị chặn (R14); việc cho test.ketoan bị chặn (R1).
2. Đăng nhập test.nhanvien → Công việc & Nghỉ phép › Việc của tôi → mở việc → Nhận việc, ghi tiến độ 50%, xin gia hạn không ghi lý do. Mong đợi: gửi được (R4 đã bỏ). test.truongbp mở việc → đồng ý gia hạn.
3. test.nhanvien báo xong, không ghi kết quả. test.truongbp trả lại. Mong đợi: Bị trả lại, tiến độ còn tối đa 90% (R5). test.nhanvien báo xong lại → test.truongbp Xác nhận, chọn mức đánh giá. Mong đợi: Hoàn thành.
4. test.nhanvien và test.nhanvien2 mở Công việc & Nghỉ phép › Nhiệm vụ tháng. Mong đợi: việc hiện ở nhóm C của cả hai (R10).
5. test.truongbp giao việc mới cho test.nhanvien; test.nhanvien nhận, ghi tiến độ 30%, gửi đề nghị dừng. test.truongbp đổi người nhận sang test.nhanvien2. Mong đợi: việc về Mới giao, đề nghị dừng bị bỏ, test.nhanvien vẫn có dòng việc này trong nhiệm vụ tháng với tiến độ 30% (E3).
6. Giao một việc cho test.nhanvien2 và không bấm Nhận việc. Mong đợi: sau 24 giờ (không tính Thứ Bảy, Chủ nhật) việc tự sang Đang làm, có ghi tự động nhận (R2).
7. Đăng nhập test.giamdoc → giao một việc cho test.truongbp. test.truongbp giao lại cho test.nhanvien và test.nhanvien2; test.nhanvien ghi 40%, test.nhanvien2 ghi 80%. Mong đợi: việc gốc 60% (R5). test.truongbp thử báo xong việc gốc khi việc con chưa xong. Mong đợi: bị chặn (R9).
