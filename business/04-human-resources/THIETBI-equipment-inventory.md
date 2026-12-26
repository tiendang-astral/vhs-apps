# Kho thiết bị `THIETBI`

> **Căn cứ:** Quy định Chủ tịch ngày 14/12/2026; ghi chú họp chuẩn hoá nghiệp vụ tháng 12/2026 (cơ cấu Tập đoàn → Công ty → Phòng ban → Nhân sự); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/equipment.py`, phần kế toán phân loại `Timori-ke-toan-app/equipclass.mjs` · **Cập nhật:** 25/12/2026

**Mô tả:** Phòng HCNS quản lý hiện vật thiết bị, công cụ dụng cụ của các công ty: có những gì, số serial, đang ở kho hay ai giữ, tình trạng và lịch sử. Nhân viên lập phiếu đề xuất cấp phát, mượn hoặc thuê. Phiếu được duyệt theo tuyến, HCNS cấp, người nhận xác nhận đã nhận. Khi nhân viên nghỉ việc hoặc hết hạn mượn, HCNS thu hồi. Phiếu thuê đồng thời là đề nghị thanh toán tiền thuê. Giá trị sổ sách (nguyên giá, phân bổ, khấu hao) do kế toán quản lý: ở phần mềm Kế toán, kế toán quyết định ghi nhận từng thiết bị là tài sản cố định, công cụ dụng cụ hay chi phí một lần, rồi báo mã thẻ về Kho thiết bị.

---

## 1. Luồng hoạt động

```plantuml
@startuml THIETBI
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 300
skinparam swimlaneTitleFontSize 14

|Nhân viên|
start
:Lập phiếu cấp phát,\nmượn hoặc thuê;
if (Loại phiếu?) then (Thuê)
  :Chờ đề nghị thanh toán\nduyệt xong (xem PAYREQ);
  :Nhận thiết bị thuê;
  :Trả bên cho thuê\nkhi hết hạn;
  stop
else (Cấp phát, mượn)
endif
|Trưởng bộ phận|
:Xem xét;
if (Quyết định) then (Không duyệt)
  :Phiếu không được duyệt;
  stop
else (Duyệt)
endif
|Giám đốc|
:Xem xét;
if (Quyết định) then (Không duyệt)
  :Phiếu không được duyệt;
  stop
else (Duyệt)
endif
|Trưởng phòng HCNS|
:Xem xét;
if (Quyết định) then (Không duyệt)
  :Phiếu không được duyệt;
  stop
else (Duyệt)
endif
|Nhân viên HCNS|
:Cấp thiết bị trong kho;
|Nhân viên|
:Xác nhận đã nhận;
|Nhân viên HCNS|
:Thu hồi khi nghỉ việc\nhoặc hết hạn mượn;
if (Tình trạng?) then (Dùng tốt)
  :Thiết bị về kho;
  stop
else (Hỏng hoặc mất)
  :Đề xuất thanh lý\nhoặc báo mất;
endif
|Giám đốc|
:Duyệt thanh lý;
|Phần mềm Kế toán|
:Ghi giảm thẻ tài sản\nhoặc công cụ dụng cụ;
stop
@enduml
```

- Sơ đồ vẽ tuyến dài nhất của phiếu cấp phát, mượn. Tuyến theo từng trường hợp ở R2.
- Song song với cấp phát: HCNS nhập kho thiết bị mới, phần mềm Kế toán phân loại cách ghi nhận (R10, R11).

## 2. Sơ đồ trạng thái

### 2.1. Phiếu đề xuất

```mermaid
stateDiagram-v2
    state "Chờ Trưởng bộ phận (head)" as head
    state "Chờ Giám đốc (dir)" as dir
    state "Chờ HCNS duyệt và cấp (hrh)" as hrh
    state "Theo đề nghị thanh toán (pay)" as pay
    state "Đã duyệt – chờ cấp (approved)" as approved
    state "Đã cấp đủ (done)" as done
    state "Không duyệt (rejected)" as rejected
    state "Đã rút lại (cancelled)" as cancelled
    [*] --> head: Lập phiếu
    head --> dir: Duyệt
    dir --> hrh: Duyệt
    hrh --> approved: Duyệt
    approved --> done: Cấp đủ
    [*] --> pay: Lập phiếu thuê
    pay --> approved: Đề nghị thanh toán duyệt xong
    hrh --> rejected: Không duyệt
    head --> cancelled: Rút lại
    done --> [*]
```

- Sơ đồ vẽ tuyến dài nhất. Tuyến khác bắt đầu ở bước đầu của tuyến đó; phiếu không cần duyệt vào thẳng Đã duyệt – chờ cấp.
- Ở mọi bước đang chờ, người duyệt không duyệt được và người lập rút lại được. Sơ đồ chỉ vẽ ở một bước.
- Phiếu thuê thành Đã rút lại khi đề nghị thanh toán bị huỷ, thành Đã cấp đủ khi nhân viên bấm Đã nhận thiết bị thuê.
- Gia hạn ngày trả thiết bị mượn là một phiếu mượn mới, đi lại tuyến; duyệt xong thì thành Đã cấp đủ ngay và hạn trả được đổi.
- HCNS đóng phiếu khi chưa cấp đủ → Đã cấp đủ.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ Trưởng bộ phận | `head` | Đang chờ cấp trên trực tiếp của người lập |
| Chờ Giám đốc | `dir` | Đang chờ Giám đốc của công ty |
| Chờ Chủ tịch | `chair` | Đang chờ Chủ tịch (Giám đốc tự đề xuất, hoặc công ty chưa có Giám đốc) |
| Chờ HCNS duyệt và cấp | `hrh` | Đang chờ Trưởng phòng HCNS duyệt |
| Theo đề nghị thanh toán | `pay` | Phiếu thuê đang đi theo đề nghị thanh toán; trạng thái hiện theo đề nghị đó |
| Đã duyệt – chờ cấp | `approved` | Đã duyệt xong; chờ HCNS cấp, hoặc chờ nhân viên nhận thiết bị thuê |
| Đã cấp đủ | `done` | Đã cấp hết các dòng, hoặc HCNS đã đóng phiếu, hoặc đã gia hạn xong |
| Không duyệt | `rejected` | Người duyệt không đồng ý, có ghi lý do |
| Đã rút lại | `cancelled` | Người lập rút phiếu, hoặc đề nghị thanh toán của phiếu thuê bị huỷ |

### 2.2. Thiết bị

```mermaid
stateDiagram-v2
    state "Trong kho (stock)" as stock
    state "Dùng chung tại phòng (shared)" as shared
    state "Đang cấp phát (assigned)" as assigned
    state "Đang sửa / bảo hành (repair)" as repair
    state "Hỏng chờ thanh lý (broken)" as broken
    state "Chờ duyệt thanh lý (dispose_wait)" as dispose_wait
    state "Chờ kế toán ghi giảm (dispose_acc)" as dispose_acc
    state "Đã thanh lý (disposed)" as disposed
    [*] --> stock: Nhập kho
    stock --> assigned: Cấp
    assigned --> stock: Thu hồi, dùng tốt
    assigned --> broken: Thu hồi, hỏng
    stock --> shared: Gán cho phòng
    stock --> repair: Gửi sửa
    repair --> stock: Sửa xong
    broken --> dispose_wait: Đề xuất thanh lý
    dispose_wait --> dispose_acc: Duyệt, có thẻ kế toán
    dispose_wait --> disposed: Duyệt, chưa có thẻ
    dispose_acc --> disposed: Kế toán ghi giảm
    disposed --> [*]
```

- Sơ đồ vẽ thiết bị theo từng chiếc. Thiết bị theo số lượng (chuột, ghế…) luôn ở Trong kho; cấp, thu hồi chỉ làm giảm, tăng số lượng tồn.
- Thu hồi mà mất → Mất; HCNS báo mất rồi chờ duyệt như thanh lý.
- Gửi sửa được cả khi đang dùng chung, đang cấp hoặc đã hỏng; sửa xong quay về trạng thái trước đó.
- Không duyệt thanh lý → về trạng thái trước khi đề xuất.
- Ngoài trạng thái hiện vật, mỗi thiết bị có một tình trạng ghi sổ: Chờ kế toán phân loại, Đã có thẻ (kèm mã thẻ), Chi phí một lần. Thiết bị thuê không ghi sổ.

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Trong kho | `stock` | Chưa cấp cho ai; với thiết bị theo số lượng là còn tồn trong kho |
| Dùng chung tại phòng | `shared` | Gán cho một phòng ban (máy in, máy chiếu phòng họp), không cấp cho cá nhân |
| Đang cấp phát | `assigned` | Một người đang giữ (cấp phát, mượn hoặc thuê) |
| Đang sửa / bảo hành | `repair` | Đã gửi sửa |
| Hỏng chờ thanh lý | `broken` | Thu hồi về trong tình trạng hỏng |
| Mất | `lost` | Thu hồi ghi nhận mất |
| Chờ duyệt thanh lý | `dispose_wait` | HCNS đã đề xuất thanh lý hoặc báo mất, chờ Giám đốc hoặc Chủ tịch duyệt |
| Chờ kế toán ghi giảm | `dispose_acc` | Đã duyệt thanh lý; thiết bị có thẻ kế toán, chờ kế toán ghi giảm thẻ |
| Đã thanh lý | `disposed` | Xong thanh lý |
| Đã trả bên cho thuê | `returned_vendor` | Thiết bị thuê đã trả |
| Không phải thiết bị | `void` | Dòng đưa vào từ thẻ kế toán nhưng không phải hiện vật (bảo hiểm, tiền thuê trả trước…); chỉ hiện khi lọc riêng |

## 3. Quy tắc nghiệp vụ

*Phiếu và cấp phát*

- **R1** HCNS chỉ cấp thiết bị theo phiếu đã duyệt. Thiết bị nhân viên đã giữ từ trước cũng phải lập phiếu "Bổ sung cho nhân viên". Chỉ Chủ tịch được cấp không qua phiếu.
  - HCNS chọn thiết bị trong kho cho từng dòng của phiếu. Cấp từng phần được; dòng chưa có hàng đánh dấu "chờ mua".
  - HCNS đóng được phiếu khi chưa cấp đủ, lý do ghi vào lịch sử.
- **R2** Tuyến duyệt phiếu cấp phát, mượn:
  - Nhân viên tự đề xuất: Trưởng bộ phận → Giám đốc → Trưởng phòng HCNS.
  - Cấp trên trực tiếp của người lập là Giám đốc hoặc Chủ tịch, hoặc chưa có cấp trên: Giám đốc → Trưởng phòng HCNS.
  - Giám đốc tự đề xuất: Chủ tịch → Trưởng phòng HCNS.
  - Nhân viên HCNS lập phiếu bổ sung cho nhân viên: Trưởng phòng HCNS. Trưởng phòng HCNS lập: Giám đốc của công ty.
  - Phiếu kèm hồ sơ nhân viên mới, phiếu do Chủ tịch lập: không cần duyệt.
  - Trưởng bộ phận là cấp trên trực tiếp của người lập (TOCHUC-R2), xác định lúc lập phiếu.
  - Công ty chưa có Giám đốc thì Chủ tịch duyệt thay ở bước Giám đốc.
  - Bỏ bước Trưởng phòng HCNS khi người lập là HCNS hoặc không có Trưởng phòng HCNS nào khác.
  - Người lập không duyệt phiếu của mình. Chỉ người giữ bước hiện tại hoặc Chủ tịch được duyệt hay không duyệt. Chủ tịch duyệt ở bất kỳ bước nào thì phiếu vẫn đi tiếp các bước còn lại.
  - Không duyệt phải ghi lý do.
- **R3** Khi khai nhân viên mới, HCNS chọn bộ gợi ý theo vị trí (danh sách món mặc định cho Nhân viên văn phòng, Kế toán, Kỹ sư / hiện trường, Quản lý; HCNS sửa được), thêm bớt món được. Hồ sơ nhân viên được duyệt thì phiếu cấp phát sẵn sàng để cấp.
- **R4** Thuê:
  - Phiếu thuê chỉ do chính nhân viên sử dụng lập. HCNS lập cho người khác thì bị chặn.
  - Lập phiếu thuê thì phần mềm lập ngay đề nghị thanh toán và gửi duyệt.
  - Đề nghị thanh toán duyệt xong, thiết bị thuê được ghi vào kho do chính nhân viên giữ tới ngày trả. Nhân viên đó chịu trách nhiệm cho tới khi trả bên cho thuê.
  - Người thuê hoặc HCNS xác nhận đã nhận thiết bị thuê và đã trả bên cho thuê.
- **R5** Với thiết bị HCNS cấp, chỉ người nhận mới bấm được "Đã nhận".
- **R6** Điều kiện cấp:
  - Một chiếc chỉ cấp được khi đang Trong kho; thiết bị dùng chung phải bỏ gán phòng trước.
  - Thiết bị theo số lượng chỉ cấp được khi còn đủ tồn; không đủ thì bị chặn và báo số còn trong kho.
  - Không cấp cho người đã nghỉ việc hoặc bị khoá tài khoản.
  - Thiết bị đang chờ kế toán phân loại vẫn cấp được.

*Kho và thanh lý*

- **R7** Thu hồi trong tình trạng hỏng hoặc mất phải ghi rõ tình trạng. Thiết bị theo số lượng thu hồi hỏng hoặc mất thì số tồn không tăng lại, chỉ ghi vào lịch sử.
- **R8** Thiết bị phải được thu hồi về kho trước khi đề xuất thanh lý hoặc báo mất; đề xuất phải ghi lý do. Giám đốc của công ty sở hữu hoặc Chủ tịch duyệt.
- **R9** Chỉ thiết bị theo từng chiếc mới điều chuyển thẳng sang người khác; thiết bị theo số lượng phải thu hồi rồi cấp lại. Điều chuyển cho người của công ty khác công ty sở hữu vẫn được; phần mềm báo KTTH của công ty sở hữu và Chủ tịch rằng nếu chuyển hẳn tài sản thì cần hoá đơn hoặc biên bản điều chuyển tài sản.

*Ghi sổ kế toán*

- **R10** Kế toán quyết định ghi nhận là tài sản cố định (tài khoản 211), công cụ dụng cụ (tài khoản 242) hay chi phí một lần (ghi thẳng chi phí, không mở thẻ). HCNS chỉ khai hiện vật và giá mua; không chọn loại, không sửa mã thẻ. Thẻ kế toán nối với hiện vật bằng mã thẻ.
- **R11** *Ở phần mềm Kế toán:* thiết bị có giá một chiếc từ 30 triệu đồng trở lên phải được Kế toán trưởng duyệt cách ghi nhận. Lô theo số lượng thì lấy giá mua chia số lượng.
  - Dưới ngưỡng, hoặc Kế toán trưởng tự phân loại: thực hiện ngay.
  - Mỗi thiết bị chỉ có một đề xuất đang chờ duyệt; đề xuất thứ hai bị chặn.
  - Kế toán trưởng không duyệt phải ghi lý do; thiết bị vẫn ở hàng chờ để phân loại lại.
- **R12** *Ở phần mềm Kế toán:* ghi nhận tài sản cố định hoặc công cụ dụng cụ cần thiết bị đã có giá mua; ghi nhận chi phí một lần phải ghi lý do.
- **R13** Thẻ kế toán không tự vào kho; HCNS chọn những thẻ mình quản lý. Đồng bộ tự động chỉ cập nhật giá mua của thiết bị đã gắn thẻ theo nguyên giá bên kế toán, tối đa 10 phút một lần khi mở Tổng quan kho.

*Nghỉ việc*

- **R14** Người đã nghỉ việc hoặc đã được khai ngày nghỉ mà còn giữ thiết bị thì bảng lương có người đó không gửi được, cho tới khi HCNS ghi nhận thu hồi đủ, kể cả hỏng hoặc mất (xem BANGLUONG-R8). Người đang làm thủ tục nghỉ việc theo đơn chỉ hiện ở danh sách chưa thu hồi, không chặn bảng lương; HCNS chỉ xác nhận hồ sơ nghỉ việc khi đã thu hồi hết (xem NGHIVIEC).

*Quyền*

- **R15** Quyền theo vai trò:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Mọi nhân viên | Lập phiếu cấp phát, mượn, thuê cho mình; rút phiếu đang chờ; bấm "Đã nhận"; đề xuất gia hạn thiết bị mượn; xác nhận đã nhận và đã trả thiết bị thuê | Thiết bị mình đang giữ, phiếu của mình |
  | Trưởng bộ phận | Duyệt hoặc không duyệt ở bước Trưởng bộ phận | Thiết bị cấp dưới đang giữ, phiếu của cấp dưới |
  | Giám đốc | Duyệt phiếu ở bước Giám đốc; duyệt thanh lý, báo mất của công ty mình | Kho các công ty mình phụ trách, có giá mua |
  | Nhân viên HCNS | Nhập, sửa, nạp Excel thiết bị; cấp theo phiếu đã duyệt; thu hồi; điều chuyển; gửi sửa; đề xuất thanh lý, báo mất; kiểm kê; sửa bộ gợi ý theo vị trí; lập phiếu bổ sung cho nhân viên; chọn thẻ kế toán đưa vào kho, gộp dòng trùng, đánh dấu không phải thiết bị, chạy đồng bộ | Tất cả, có giá mua |
  | Trưởng phòng HCNS | Như Nhân viên HCNS; duyệt ở bước HCNS | Tất cả, có giá mua |
  | Chủ tịch | Mọi quyền của HCNS; cấp không qua phiếu; duyệt ở bất kỳ bước nào; duyệt thanh lý, báo mất | Tất cả |
  | KTTH, Kế toán trưởng, Kế toán viên | Chạy đồng bộ | Kho có giá mua, đối chiếu kế toán |
  | CFO, KSNB | – | Kho có giá mua, đối chiếu kế toán |
  | Quản trị hệ thống | – | Kho, không thấy giá mua, không xem đối chiếu kế toán |
  | Kế toán viên *(phần mềm Kế toán)* | Chọn cách ghi nhận cho thiết bị chờ phân loại của công ty mình; dưới ngưỡng thực hiện ngay, từ ngưỡng lưu thành đề xuất | Hàng chờ phân loại |
  | Kế toán trưởng *(phần mềm Kế toán)* | Duyệt hoặc không duyệt đề xuất phân loại từ ngưỡng; tự phân loại thì thực hiện ngay | Hàng chờ phân loại |

**Đề xuất**

- **D1** *Chưa đúng* — R2, R8, R15: hiện bước Giám đốc lấy theo vai trò "Giám đốc khối" gắn với một nhóm công ty, và "Kế toán trưởng nhóm" xem kho theo nhóm. Cơ cấu mới không còn cấp nhóm, nên cần lấy Giám đốc và Kế toán trưởng được giao cho chính công ty sở hữu thiết bị.
- **D2** *Bổ sung* — Ngưỡng 30 triệu đồng (R11), số ngày nhắc hạn trả (3 ngày, 7 ngày) và hết bảo hành (30 ngày, 60 ngày) là tham số cấu hình theo công ty, chỉ Kế toán trưởng hoặc Chủ tịch sửa, có lịch sử (giống Odoo Assets: Asset Model, MISA AMIS: thiết lập CCDC). Cần kiểm tra lại ngưỡng ghi nhận tài sản cố định với quy định hiện hành.
- **D3** *Bổ sung* — Kiểm kê định kỳ theo lịch cấu hình (ví dụ 6 tháng một lần): đến hạn thì nhắc HCNS, chênh lệch "không thấy" sau kiểm kê tự thành danh sách chờ xử lý báo mất. Lý do: hiện kiểm kê làm tay khi nhớ, thiết bị không thấy không có bước xử lý tiếp.
- **D4** *Bổ sung* — Khi được điều chuyển công ty hoặc phòng ban (xem DIEUCHUYEN), phần mềm liệt kê thiết bị người đó đang giữ để HCNS chọn thu hồi hay điều chuyển theo. Lý do: thiết bị của công ty cũ ở lại với người đã sang công ty mới mà không ai rà.

## 4. Edge case

*Khi lập và duyệt phiếu*

- **E1** Lập phiếu thuê mà bên cho thuê chưa có trong danh mục phần mềm Kế toán, hoặc đang có hợp đồng mua còn hiệu lực → đề nghị thanh toán không gửi được; phần mềm báo ngay và không lưu phiếu dở dang (xem PAYREQ).
- **E2** Đề nghị thanh toán của phiếu thuê bị trả lại → phiếu thuê vẫn ở Theo đề nghị thanh toán; nhân viên sửa đề nghị thanh toán rồi gửi lại.
- **E3** Trưởng bộ phận ghi trên phiếu nghỉ việc hoặc bị khoá sau khi phiếu được lập → phiếu chuyển sang cấp trên của người đó theo cơ cấu tổ chức; không có thì Chủ tịch duyệt.
- **E4** Công ty ghi trên phiếu cấp phát, mượn → phải là công ty của người nhận và đang hoạt động.
- **E5** Hai phiếu cùng loại lập cùng lúc trong một tháng → phải có số khác nhau.
- **E6** Có hơn 500 phiếu → mục "Chờ tôi duyệt" và danh sách phiếu vẫn phải hiện đủ, khớp số đếm trên menu.

*Khi cấp, thu hồi*

- **E7** Hai nhân viên HCNS cùng cấp một chiếc thiết bị một lúc cho hai phiếu → chỉ một lần cấp có hiệu lực.
- **E8** Thu hồi hỏng hoặc mất của người đang nghỉ việc → thông báo ghi rõ còn bao nhiêu món chưa thu hồi.

*Nối với phần mềm Kế toán*

- **E9** HCNS tự nhập một thiết bị, kế toán cũng đã có thẻ và HCNS đưa thẻ đó vào kho → có hai dòng cho một hiện vật. HCNS gộp: thiết bị HCNS nhập nhận mã thẻ, dòng đưa từ thẻ (chưa cấp cho ai) bị xoá.
- **E10** Thẻ kế toán không phải hiện vật (bảo hiểm, tiền thuê trả trước) đã vào kho → HCNS đánh dấu Không phải thiết bị. Chỉ đánh dấu được dòng đưa từ thẻ, đang trong kho và chưa cấp cho ai.
- **E11** *Ở phần mềm Kế toán:* đã mở thẻ nhưng không báo được mã thẻ về Kho thiết bị (lỗi mạng) → lần mở hàng chờ sau gửi lại; không được mở thẻ thứ hai cho cùng một hiện vật.
- **E12** Kế toán ghi giảm một thẻ mà hiện vật vẫn đang được quản lý (chưa duyệt thanh lý) → phần mềm báo HCNS kiểm tra hiện vật; đã thanh lý thật thì HCNS đề xuất thanh lý ở Kho thiết bị.
- **E13** Phần mềm Kế toán chưa kết nối hoặc đang lỗi → tab Đối chiếu kế toán báo chưa lấy được danh sách thẻ; kho vẫn dùng bình thường, thiết bị mới vẫn ở Chờ kế toán phân loại.
- **E14** Tệp Excel nạp thiết bị (theo mẫu) có dòng lỗi (thiếu tên, sai mã công ty, trùng serial…) → các dòng đúng vẫn được nạp; phần mềm liệt kê các dòng lỗi, tối đa 50 dòng.

**Đề xuất**

- **D5** *Chưa đúng* — E3: hiện chỉ Chủ tịch duyệt thay được và không ai được báo phiếu đang kẹt. Cần chuyển phiếu cho cấp trên của Trưởng bộ phận (theo quyết định họp với việc của người nghỉ), báo người lập.
- **D6** *Chưa đúng* — E4: hiện chưa kiểm tra công ty ghi trên phiếu, nên tuyến bước Giám đốc có thể đi theo công ty khác. Cần chặn công ty không phải của người nhận hoặc đã ngừng hoạt động.
- **D7** *Chưa đúng* — E5: hiện số phiếu đếm theo số phiếu đã có trong tháng, hai phiếu lập cùng lúc có thể trùng số. Cần cấp số không trùng.
- **D8** *Chưa đúng* — E6: hiện chỉ lấy 500 phiếu mới nhất rồi mới lọc, trong khi số đếm trên menu đếm đủ, nên số đếm và danh sách có thể lệch. Cần lọc trước rồi mới giới hạn, hoặc phân trang.
- **D9** *Chưa đúng* — E7: hiện một chiếc có thể có hai lượt cấp đang mở. Cần chặn lần cấp thứ hai, báo thiết bị vừa được cấp.
- **D10** *Chưa đúng* — E11: hiện nếu gửi lại vẫn lỗi, kế toán có thể phân loại lần nữa và mở thẻ thứ hai cho cùng một hiện vật. Cần giữ thiết bị ở trạng thái "đang chờ báo mã thẻ" và chặn phân loại lại.
- **D11** *Bổ sung* — Thiết bị mượn quá hạn trả quá số ngày cấu hình → báo cấp trên trực tiếp của người giữ, không chỉ người giữ và HCNS. Lý do: hiện nhắc hằng ngày nhưng không có bước leo thang.

## 5. Input & Output

### 5.1. Phiếu đề xuất

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Loại phiếu | Cấp phát, Mượn hoặc Thuê | Bắt buộc; điểm khác nhau ở bảng Theo loại | Cấp phát |
| Người nhận | Người dùng thiết bị | Bắt buộc khi HCNS lập cho người khác; người đang làm việc; phiếu tự đề xuất thì là chính người lập | Nguyễn Văn A |
| Các món | Danh sách cần cấp | Bắt buộc, ít nhất 1 dòng; mỗi dòng gồm tên, loại, số lượng (tối thiểu 1) | Máy tính xách tay × 1 |
| Lý do / mục đích | Vì sao cần | Bắt buộc; tối đa 1.000 ký tự; phiếu kèm hồ sơ nhân viên mới tự ghi "Trang bị cho nhân viên mới" | Thay máy cũ hỏng |
| Công ty | Công ty cấp thiết bị | Không bắt buộc; mặc định là công ty ký hợp đồng lao động của người nhận | VHS |
| Ngày cần | Ngày muốn nhận | Không bắt buộc; ngày hợp lệ | 05/01/2027 |
| Ngày trả | Hạn trả | Bắt buộc với Mượn và Thuê; không ở quá khứ | 31/03/2027 |

**Theo loại**

| | Cấp phát | Mượn | Thuê |
|---|---|---|---|
| Số phiếu bắt đầu bằng | CP | MU | TH |
| Thông tin bắt buộc thêm | – | Ngày trả | Ngày trả, đơn vị cho thuê, số tiền thuê, báo giá đính kèm. Tài khoản nhận tiền và hình thức chi không bắt buộc |
| Ai lập được | Nhân viên cho mình; HCNS cho người khác | Nhân viên cho mình; HCNS cho người khác | Chỉ chính nhân viên sử dụng |
| Tuyến duyệt | R2 | R2 | Tuyến của đề nghị thanh toán |
| Kết quả | HCNS cấp thiết bị trong kho | HCNS cấp thiết bị trong kho, kèm ngày trả | Đề nghị thanh toán trả bên cho thuê; thiết bị thuê ghi vào kho khi nhân viên nhận |
| Gia hạn | Không cần | Phiếu gia hạn đi lại tuyến duyệt | Lập phiếu thuê mới kèm báo giá |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Số phiếu | Khi lập | Dạng [CP / MU / TH]-[năm tháng]-[số thứ tự 4 chữ số] |
| Đề nghị thanh toán tiền thuê | Khi lập phiếu thuê | Đề nghị Thanh toán đứng tên nhân viên, người nhận tiền là bên cho thuê, kèm báo giá; gửi duyệt ngay |
| Lượt cấp phát | Khi HCNS cấp, khi nhân viên nhận thiết bị thuê | Ghi người giữ, số lượng, hình thức, ngày trả; chờ người nhận bấm "Đã nhận" (thiết bị thuê tự ghi đã nhận) |
| Thông báo | Khi phiếu chờ duyệt, duyệt xong, không duyệt; khi được cấp | Người duyệt bước tiếp theo; người lập và người nhận; HCNS |
| Nhắc trong bản tin | Hằng ngày | Người giữ: thiết bị chưa bấm đã nhận, sắp đến hạn trả (3 ngày) hoặc quá hạn. HCNS: phiếu chờ cấp, thiết bị quá hạn trả, thiết bị hết bảo hành trong 30 ngày |
| Lịch sử phiếu | Mỗi thao tác | Ai làm, lúc nào, ghi chú |

### 5.2. Thiết bị

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Tên thiết bị | Tên gọi | Bắt buộc; tối đa 200 ký tự | Laptop Dell Latitude 5440 |
| Công ty sở hữu | Công ty có tài sản | Bắt buộc; công ty có trong danh mục | VHS |
| Loại | Nhóm thiết bị | Không bắt buộc; một trong: Máy tính, Màn hình, Máy in / scan, Điện thoại / máy tính bảng, Thiết bị mạng, Thiết bị phòng họp, Bàn ghế tủ, Phụ kiện, Công cụ dụng cụ, Bảo hộ lao động, Khác (mặc định) | Máy tính |
| Cách theo dõi | Từng chiếc hay theo số lượng | Mặc định theo từng chiếc. Không đổi được sau khi nhập, trừ dòng đưa từ kế toán chưa rà và chưa cấp cho ai | Theo từng chiếc |
| Số lượng | Số tồn | Bắt buộc khi theo số lượng; lớn hơn 0 khi nhập kho; sửa số tồn được ghi vào lịch sử kèm lý do | 20 |
| Số serial | Số máy của nhà sản xuất | Không bắt buộc; không trùng với thiết bị khác (không phân biệt hoa thường) | 5CG1234XYZ |
| Mã thiết bị | Mã nội bộ | Không bắt buộc; bỏ trống thì phần mềm cấp theo dạng TB-[mã công ty]-[số thứ tự 4 chữ số]; không trùng | TB-VHS-0012 |
| Cấu hình, vị trí, ghi chú | Mô tả thêm | Không bắt buộc; tối đa 500 / 200 / 500 ký tự | i7, 16GB; Tầng 3 |
| Ngày mua, ngày hết bảo hành | Mốc thời gian | Không bắt buộc; ngày hợp lệ | 01/12/2026; 01/12/2029 |
| Giá mua | Giá trị mua | Không bắt buộc; chỉ người được xem giá mới thấy (R15); kế toán cần giá mua để mở thẻ | 35.000.000 đ |
| Phòng dùng chung | Phòng ban được gán | Không bắt buộc; chỉ thiết bị theo từng chiếc; đổi phòng phải thu hồi về kho trước | Phòng họp tầng 3 |
| Mã thẻ kế toán | Thẻ tài sản bên kế toán | Không bắt buộc, thông thường để trống; chỉ nhận thẻ đang dùng bên phần mềm Kế toán của đúng công ty | TS-0045 |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Thông báo kho | Khi thu hồi hỏng hoặc mất; khi chờ duyệt thanh lý | HCNS; Trưởng phòng HCNS, Chủ tịch, Giám đốc, Kế toán trưởng |
| Tổng quan kho | Khi mở | Số thiết bị theo trạng thái và loại; sắp hết bảo hành (60 ngày); chưa bấm đã nhận; quá hạn, sắp đến hạn trả (7 ngày); người nghỉ việc chưa thu hồi đủ; phiếu chờ cấp; chờ duyệt thanh lý; chờ kế toán phân loại, chờ ghi giảm |
| Danh sách nghỉ việc chưa thu hồi đủ | Liên tục | Người đã nghỉ, đã được khai ngày nghỉ, hoặc đang làm thủ tục nghỉ việc theo đơn mà còn giữ thiết bị |
| Chặn gửi bảng lương | Khi gửi bảng lương | Bảng lương có người đã nghỉ (hoặc đã được khai ngày nghỉ) còn giữ thiết bị thì báo Lỗi (R14) |
| Đối chiếu với kế toán | Khi mở tab Đối chiếu kế toán | Thẻ bên kế toán chưa có hiện vật trong kho (gợi ý thẻ thuộc nhóm dụng cụ quản lý hoặc có tên giống thiết bị văn phòng); hiện vật gắn mã thẻ không còn hoặc đã ghi giảm bên kế toán |
| Hàng chờ cho phần mềm Kế toán | Khi phần mềm Kế toán hỏi | Thiết bị chờ phân loại (kèm giá mua, ngày mua, số lượng, người giữ) và thiết bị chờ ghi giảm thẻ |
| Thẻ tài sản, công cụ dụng cụ | Khi phân loại xong, *ở phần mềm Kế toán* | Thẻ mới bên phần mềm Kế toán, ghi chú mã thiết bị; mã thẻ báo về Kho thiết bị. Phân loại không sinh bút toán: nguyên giá hạch toán bằng chứng từ mua |
| Vị trí thẻ cho kế toán | Khi phần mềm Kế toán hỏi | Mỗi thẻ đang ở đâu, trạng thái, ai giữ (không gửi giá trị) |
| Biên bản kiểm kê | Khi HCNS lưu kiểm kê | Danh sách thiết bị có hoặc không thấy theo công ty; ghi vào lịch sử từng thiết bị |
| Lịch sử thiết bị | Mỗi thao tác | Ai làm, lúc nào, ghi chú |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| └ Công cụ dụng cụ › tab Của tôi, Chờ tôi duyệt | Lập phiếu cấp phát, mượn, thuê; rút phiếu; Đã nhận; gia hạn; duyệt, không duyệt phiếu của cấp dưới |
| **Nhân sự** | |
| ├ Kho thiết bị › tab Tổng quan kho, Thiết bị, Phiếu đề xuất | Nhập kho, nạp Excel, cấp theo phiếu, thu hồi, điều chuyển, gửi sửa, đề xuất thanh lý, báo mất |
| ├ Kho thiết bị › tab Của tôi, Chờ tôi duyệt | Duyệt, không duyệt phiếu; duyệt thanh lý, báo mất |
| └ Kho thiết bị › tab Nghỉ việc chưa thu hồi, Kiểm kê, Đối chiếu kế toán, Bộ gợi ý theo vị trí | Thu hồi của người nghỉ việc, kiểm kê, đối chiếu thẻ kế toán, gộp dòng trùng, sửa bộ gợi ý |
| **TSCĐ & Tiền lương** *(phần mềm Kế toán)* | |
| └ Tài sản cố định, CCDC | Phân loại, duyệt phân loại; ghi giảm thẻ đã duyệt thanh lý |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập phiếu, người nhận thiết bị | Nhân viên | Có cấp trên trực tiếp là trưởng phòng | test.nhanvien |
| Duyệt bước Trưởng bộ phận | Nhân viên (là trưởng phòng) | Cấp trên trực tiếp của người lập | test.truongbp |
| Duyệt bước Giám đốc; duyệt thanh lý, báo mất | Giám đốc | Được giao công ty sở hữu thiết bị (VHS) | test.giamdoc |
| Duyệt bước Trưởng phòng HCNS | Trưởng phòng HCNS | Không phải người lập | test.truonghcns |
| Nhập kho, cấp, thu hồi, đề xuất thanh lý | Nhân viên HCNS | Được giao công ty (VHS) | test.hcns |
| Duyệt phiếu của Giám đốc; duyệt ở mọi bước | Chủ tịch | – | test.chutich |
| Phân loại thiết bị ở phần mềm Kế toán | Kế toán viên | Quyền "Kế toán viên" ở phần mềm Kế toán, công ty VHS | test.ketoan |
| Duyệt phân loại từ 30 triệu ở phần mềm Kế toán | KTTH hoặc Kế toán trưởng | Quyền "Kế toán trưởng" ở phần mềm Kế toán | test.ktth |
| Xem kho không có giá mua | Quản trị hệ thống | – | test.it |

**Kịch bản thử nhanh:**

1. Chuẩn bị: đăng nhập test.hcns → Nhân sự › Kho thiết bị › tab Thiết bị → thêm một máy tính xách tay của VHS, có serial và giá mua 35 triệu đồng (kho local chưa có thiết bị nào).
2. Đăng nhập test.nhanvien → Công việc & Nghỉ phép › Công cụ dụng cụ → Đề xuất cấp phát / mượn / thuê → chọn cấp phát một máy tính xách tay → gửi.
3. Đăng nhập lần lượt test.truongbp (Công cụ dụng cụ › tab Chờ tôi duyệt), test.giamdoc rồi test.truonghcns (Kho thiết bị › tab Chờ tôi duyệt) → Duyệt.
4. Đăng nhập test.hcns → Kho thiết bị › tab Phiếu đề xuất → cấp máy vừa nhập cho phiếu. Đăng nhập test.nhanvien → Công cụ dụng cụ › tab Của tôi → Đã nhận.
5. Đăng nhập phần mềm Kế toán bằng test.ketoan → TSCĐ & Tiền lương › Tài sản cố định, CCDC → chọn ghi nhận máy là tài sản cố định → lưu thành đề xuất (vì từ 30 triệu). Đăng nhập test.ktth ở phần mềm Kế toán → duyệt. Kết quả: thiết bị bên Kho thiết bị có mã thẻ kế toán.
6. Đăng nhập test.hcns → thu hồi máy về kho, ghi tình trạng "Dùng tốt". Kết quả: thiết bị trở về "Trong kho", test.nhanvien không còn giữ thiết bị.
