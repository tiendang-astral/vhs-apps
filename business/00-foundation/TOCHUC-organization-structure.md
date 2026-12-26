# Cơ cấu tổ chức `TOCHUC`

> **Căn cứ:** Quy định Chủ tịch ngày 15/11/2026, 16/11/2026, 19/11/2026, 20/11/2026, 11/12/2026 và 18/12/2026; kết luận họp rà soát nghiệp vụ tháng 12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần tổ chức), `hrmaster.py`, `hrreq.py`, `users.py` · **Cập nhật:** 25/12/2026

**Mô tả:** Khai báo tập đoàn gồm những công ty nào; mỗi công ty có phòng ban nào, ai làm trưởng phòng; mỗi người thuộc công ty, phòng ban nào và báo cáo cho ai. Quản trị hệ thống tạo tài khoản Chủ tịch; Chủ tịch dựng cơ cấu và tạo tài khoản HCNS; HCNS khai nhân sự và đề xuất xếp người vào công ty, phòng ban; Chủ tịch duyệt. Từ cơ cấu đã duyệt, phần mềm xác định cấp trên trực tiếp, cấp trên các cấp và Giám đốc của từng người. Mọi nghiệp vụ có bước duyệt (nghỉ phép, nhiệm vụ tháng, giao việc, đề nghị, thiết bị, nghỉ việc…) dùng chung các định nghĩa ở tài liệu này.

---

## 1. Luồng hoạt động

```plantuml
@startuml TOCHUC
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 360

|Quản trị hệ thống|
start
:Tạo tài khoản Chủ tịch\n(lần cài đặt đầu);
|Chủ tịch|
:Khai công ty, phòng ban,\nphòng trực thuộc, trưởng phòng;
:Tạo tài khoản HCNS;
|HCNS|
repeat
  :Khai nhân sự: Giám đốc,\nPhó giám đốc,\ntrưởng phòng, nhân viên;
  :Đề xuất công ty, phòng ban,\nchức danh, cấp trên;
  |Người duyệt hồ sơ|
  :Duyệt hồ sơ nhân viên mới\ntheo tuyến (xem HOSONS);
  |Chủ tịch|
  :Xem đề xuất xếp người\nvào cơ cấu;
  if (Quyết định) then (Từ chối)
    :Đề xuất bị từ chối;
    stop
  endif
  |HCNS|
  backward :Sửa đề xuất theo ý kiến\nChủ tịch;
|Chủ tịch|
repeat while (Quyết định) is (Trả lại) not (Đồng ý)
|TIMORI ONE|
:Áp dụng công ty, phòng ban,\ncấp trên;
:Xác định cấp trên, Giám đốc\ncho mọi nghiệp vụ có duyệt;
stop
@enduml
```

## 2. Sơ đồ trạng thái

Phòng ban, trưởng phòng do Chủ tịch, Giám đốc lưu là có hiệu lực ngay, không qua trạng thái. Chỉ đề xuất xếp người của HCNS đi qua nhiều trạng thái (dùng chung với khai báo HCNS, xem HOSONS).

```mermaid
stateDiagram-v2
    state "Chờ duyệt (pending)" as pending
    state "Đã duyệt (approved)" as approved
    state "Bị từ chối (rejected)" as rejected
    state "Đã rút lại (cancelled)" as cancelled
    [*] --> pending: HCNS gửi đề xuất
    pending --> approved: Chủ tịch duyệt
    pending --> rejected: Từ chối
    pending --> cancelled: HCNS rút lại
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ duyệt | `pending` | Đề xuất xếp công ty, phòng ban, cấp trên đang chờ; cơ cấu chưa đổi. Bước đang chờ: `hrh` Trưởng phòng HCNS, `ktth` KTTH, `dir` Giám đốc khối, `chair` Chủ tịch |
| Đã duyệt | `approved` | Người được xếp đúng như đề xuất; cấp trên, Giám đốc tính lại ngay |
| Bị từ chối | `rejected` | Có lý do; cơ cấu giữ nguyên |
| Đã rút lại | `cancelled` | HCNS rút trước khi duyệt; cơ cấu giữ nguyên |

## 3. Quy tắc nghiệp vụ

- **R1** Cơ cấu có 4 cấp: Tập đoàn → Công ty → Phòng ban → Nhân sự.
  - Một phòng ban có thể trực thuộc phòng ban khác cùng công ty (phòng con).
- **R2** Cấp trên trực tiếp của một người lấy theo thứ tự sau:
  - Người được Chủ tịch chỉ định riêng.
  - Không có thì là trưởng phòng của phòng mình (trừ khi chính mình là trưởng phòng).
  - Phòng mình chưa có trưởng phòng thì lần lượt lấy trưởng phòng của phòng cấp trên.
  - Không có ai, kể cả người chưa xếp phòng, thì là Chủ tịch. Chủ tịch không có cấp trên.
  - Người đã nghỉ việc, bị khoá hoặc đã tắt Công việc & Nghỉ phép thì bỏ qua, lấy người kế tiếp.
- **R5** Phòng ban dùng chung là phòng cấp tập đoàn (kế toán dùng chung, HCNS, hợp đồng – pháp chế, KSNB…), không thuộc riêng công ty nào.
  - Người trong phòng dùng chung thuộc công ty được giao trên tài khoản và công ty phân về của họ.
- **R7** Mỗi công ty chỉ một KTTH và một Kế toán trưởng đang hoạt động. Vai trò toàn tập đoàn (Chủ tịch, CFO, KSNB, Ngân quỹ, Quản trị hệ thống, Trưởng phòng HCNS, Kế toán ngân sách) không giao công ty. Cách giao vai trò, công ty: xem TAIKHOAN.
- **R8** Xếp người vào phòng ban của công ty khác:
  - Người đó được phân về công ty mới và cấp mã nhân viên mới theo công ty đó (VD VHS-0012); lịch sử ghi mã cũ và mã mới.
  - Công ty cũ bỏ khỏi người đó.
  - Điều chuyển công ty chính thức (hợp đồng, lương, bảo hiểm) đi theo DIEUCHUYEN.
- **R9** Chỉ xoá được phòng ban không còn phòng con và không còn nhân viên. Chuyển hết đi trước rồi mới xoá.
- **R10** Trình tự khởi tạo cơ cấu:
  - Quản trị hệ thống chỉ tạo tài khoản Chủ tịch (có mọi quyền), không khai cơ cấu, không khai nhân sự.
  - Chủ tịch khai công ty, giám đốc công ty (optoinal), phòng ban và tạo một tài khoản HCNS (Trưởng phòng HCNS). Chủ tịch không tự khai hồ sơ nhân sự.
  - HCNS khai mọi nhân sự còn lại, từ Giám đốc, Phó giám đốc tới nhân viên (xem HOSONS).
- **R11** Xếp người vào cơ cấu (công ty phân về, phòng ban, cấp trên chỉ định riêng) do HCNS đề xuất, chỉ có hiệu lực khi Chủ tịch duyệt. Chủ tịch là người quyết định cuối; Chủ tịch tự sửa trực tiếp thì có hiệu lực ngay.
  - Chức danh (Giám đốc, Phó giám đốc, Trưởng phòng…) là thông tin hồ sơ, không tự sinh quyền duyệt. Quyền duyệt đến từ vị trí trên cơ cấu (R2, R6) và vai trò trên tài khoản (TAIKHOAN).
- **R12** Quyền trên cơ cấu:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Chủ tịch | Thêm, sửa, xoá mọi phòng ban, kể cả phòng dùng chung; chỉ định trưởng phòng; xếp người vào phòng ban, chỉ định cấp trên riêng, đổi công ty phân về; duyệt đề xuất xếp người của HCNS | Mọi phòng ban, mọi người; danh sách tài khoản đã tắt Công việc & Nghỉ phép; tải bảng cơ cấu |
  | Giám đốc | Thêm, sửa tên và phòng trực thuộc, xoá phòng ban của công ty mình phụ trách. Không đổi trưởng phòng, không sửa phòng dùng chung | Phòng ban các công ty đó và phòng dùng chung, người phân về các công ty đó; tải bảng cơ cấu |
  | Trưởng phòng HCNS, nhân viên HCNS | Khai nhân viên mới kèm công ty ký HĐLĐ (công ty mình được giao); đề xuất phòng ban, chức danh, cấp trên. Không tự xếp phòng ban, không tự chỉ định cấp trên | Phòng ban và người trong phạm vi HCNS (xem HOSONS-R9); tải bảng cơ cấu |
  | Quản trị hệ thống | Không sửa | Phòng ban, mọi người; tải bảng cơ cấu |
  | Người khác | Không vào trang này | – |

**Đề xuất**

- **D3** *Chưa đúng* — R8: hiện công ty cũ vẫn còn trên tài khoản sau khi xếp sang phòng ban công ty khác; Giám đốc, HCNS công ty cũ vẫn xem được người này tới khi bỏ công ty ở Tài khoản người dùng. Cần tự bỏ công ty cũ (trừ công ty được giao cho vai trò kế toán, hợp đồng).
- **D4** *Chưa đúng* — R10: hiện Chủ tịch tạo trực tiếp được tài khoản cho bất kỳ ai, không qua hồ sơ nhân sự; cần nhắc HCNS bổ sung hồ sơ cho tài khoản Chủ tịch tạo thẳng (trừ tài khoản chức danh tạm, dùng chung), để không có người làm việc mà thiếu hồ sơ.
- **D5** *Chưa đúng* — R11: hiện tuyến duyệt nhân viên mới là Trưởng phòng HCNS → KTTH → Giám đốc khối, không qua Chủ tịch; phòng ban HCNS đề xuất có hiệu lực ngay khi Giám đốc khối duyệt. HCNS cũng không đề xuất được việc xếp lại phòng ban, cấp trên cho người đang làm. Cần thêm bước Chủ tịch duyệt cuối cho phần xếp công ty, phòng ban, cấp trên (các bước trước giữ theo HOSONS), và cho HCNS lập đề xuất xếp lại người đang làm.
- **D6** *Bổ sung* — Kiểm tra chặt cấp trên – cấp dưới mỗi khi lưu phòng ban, xếp người, duyệt đề xuất hoặc áp dụng sơ đồ mới:
  - Không vòng: không ai là cấp trên các cấp của chính mình, kể cả vòng qua trưởng phòng và phòng con (xem E2).
  - Không thiếu cấp trên: mỗi người đang làm (trừ Chủ tịch) có cấp trên đang làm, không rơi về Chủ tịch chỉ vì quên xếp phòng.
  - Không thiếu vai trò: mỗi công ty đang hoạt động có Giám đốc, KTTH; mỗi phòng ban có trưởng phòng hoặc phòng cấp trên có trưởng phòng; người còn Chờ gán vai trò được liệt kê.
  - Lỗi vòng thì chặn lưu; thiếu cấp trên, thiếu vai trò thì cho lưu nhưng hiện danh sách "Lỗ hổng cơ cấu" cho Chủ tịch, HCNS tới khi xử lý xong.
  - Lý do: hiện người thiếu phòng, thiếu cấp trên lặng lẽ rơi về Chủ tịch duyệt; nhiệm vụ tháng, nghỉ phép, đánh giá thiếu người duyệt đúng mà không ai biết (yêu cầu từ họp NVTHANG).
- **D7** *Bổ sung* — Board sơ đồ tổ chức (cách Odoo, SAP SuccessFactors, Oracle HCM làm org chart):
  - Chủ tịch đăng nhập thấy board sơ đồ hiện hành: mỗi ô là một công ty, phòng ban hoặc vị trí (kèm người đang giữ).
  - Chủ tịch vẽ hoặc kéo thả ô, nối đường trực thuộc, đặt trưởng phòng bằng cách thả người vào ô; bấm **Tạo sơ đồ** để phần mềm dựng cây công ty → phòng ban → nhân sự và chạy kiểm tra D6.
  - Mọi thay đổi trên board là bản nháp cơ cấu; chỉ có hiệu lực khi Chủ tịch bấm **Áp dụng**, chọn ngày hiệu lực (mặc định hôm nay). Phần mềm giữ các phiên bản cơ cấu để xem cơ cấu tại một ngày bất kỳ.
  - Trước khi áp dụng, phần mềm liệt kê thay đổi về cấp trên của từng người và các đơn đang chờ bị ảnh hưởng (xem E1).
  - Lý do: hiện cơ cấu chỉ sửa qua từng phòng, từng người; khó nhìn tổng thể, dễ sót trưởng phòng, cấp trên.
- **D8** *Bổ sung* — Dựng sơ đồ từ tệp tải lên:
  - Nhận tệp bảng tính theo mẫu (cột: mã nhân viên, họ tên, chức danh, công ty, phòng ban, phòng trực thuộc, cấp trên trực tiếp), hoặc ảnh, PDF bản vẽ sơ đồ.
  - Phần mềm đọc ra bản nháp trên board; dòng không khớp (trùng tên, phòng không có, cấp trên không tìm thấy) được tô đỏ để sửa tay; không áp dụng khi còn lỗi vòng.
  - Bản nháp từ tệp đi đúng quy trình D7 (Chủ tịch xem, Áp dụng).
  - Lý do: tập đoàn đã có sơ đồ trên giấy, Excel; nhập tay từng người lâu và dễ sai.
- **D9** *Bổ sung* — HCNS làm việc trên board: kéo thẻ nhân sự (mới khai hoặc đang làm) vào ô phòng ban, vị trí → tạo đề xuất xếp người (R11) chờ Chủ tịch duyệt; duyệt xong, cấp trên, Giám đốc và mọi tuyến duyệt của người đó tự xác định theo R2, R6, không khai riêng tuyến duyệt cho từng người. Lý do: luồng duyệt khởi tạo theo cơ cấu, tránh khai lặp và lệch nhau.
- **D10** *Bổ sung* — Tham số cấu hình của cơ cấu, theo cách ERP: mỗi tham số ghi rõ ai cấu hình (Chủ tịch), giá trị mặc định, phạm vi (toàn tập đoàn hoặc từng công ty), có hiệu lực từ ngày nào, và lưu lịch sử thay đổi. Áp cho: cách chọn Giám đốc khi nhiều Giám đốc cùng phụ trách một công ty (mặc định: người phụ trách ít công ty nhất), người nhận thay khi không tìm được cấp trên (mặc định: Chủ tịch). Lý do: các quy tắc chọn người duyệt hiện cố định trong phần mềm, đổi chính sách phải sửa phần mềm.

## 4. Edge case

- **E1** Đổi trưởng phòng hoặc cấp trên trong lúc có đơn đang chờ:
  - Đơn nghỉ phép, bản nhiệm vụ tháng: người duyệt là cấp trên tại lúc bấm duyệt. Đơn chuyển sang cấp trên mới và cấp trên mới được báo; cấp trên cũ không duyệt được nữa.
  - Đề nghị tạm ứng / thanh toán, phiếu thiết bị: giữ trưởng bộ phận đã xác định lúc gửi (xem PAYREQ-R3, THIETBI-R2).
  - Việc đã giao giữ nguyên người giao. Cấp trên mới xem được việc của người thuộc quyền.
- **E2** Trưởng phòng cấp trên được xếp vào phòng con → bị chặn, báo trỏ vòng.

**Đề xuất**

- **D11** *Chưa đúng* — E1: hiện cấp trên mới không được báo; đơn nghỉ phép vẫn ghi chờ cấp trên cũ duyệt. Cần báo cấp trên mới và ghi đúng tên người đang chờ duyệt.
- **D12** *Chưa đúng* — E2: hiện chỉ chặn vòng khi chỉ định cấp trên riêng; xếp trưởng phòng cấp trên vào phòng con không bị chặn, hai trưởng phòng thành cấp trên trực tiếp của nhau và duyệt đơn cho nhau. Cần chặn theo D6.
- **D13** *Bổ sung* — Người duy nhất làm trưởng phòng bị khoá, nghỉ việc → phòng không còn trưởng phòng, cấp trên rơi lên phòng cấp trên hoặc Chủ tịch (R2); cần báo Chủ tịch, HCNS chỉ định trưởng phòng mới. Lý do: đơn dồn về người không quản lý trực tiếp mà không ai hay.
- **D14** *Bổ sung* — Hai đề xuất xếp cùng một người đang chờ cùng lúc → chặn đề xuất thứ hai, báo đang có đề xuất chờ duyệt. Lý do: duyệt sau ghi đè duyệt trước, người bị xếp sai phòng.

## 5. Input & Output

### 5.1. Phòng ban

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Tên phòng ban | Tên hiển thị trên cơ cấu | Bắt buộc; tối đa 120 ký tự; không trùng tên phòng khác cùng công ty (không phân biệt hoa thường) | Phòng Kinh doanh |
| Công ty | Công ty sở hữu phòng | Bắt buộc; một công ty, hoặc "Dùng chung – toàn tập đoàn". Không đổi được sau khi tạo | VHS |
| Trực thuộc phòng / ban | Phòng cấp trên | Không bắt buộc; phòng cùng công ty, hoặc phòng ban dùng chung. Không được là chính phòng này hoặc phòng con của nó | Khối Kinh doanh |
| Trưởng phòng / người phụ trách | Người duyệt mặc định cho cả phòng | Không bắt buộc; người đang làm việc; chỉ Chủ tịch chọn. Người được chọn chưa thuộc phòng nào thì tự được xếp vào phòng này | Nguyễn Văn A |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Cây phòng ban | Lưu phòng ban | Trang Phòng ban & cấp trên: phòng ban, trưởng phòng, số người |
| Cấp trên của người trong phòng tính lại | Đổi trưởng phòng, phòng trực thuộc | Mọi nghiệp vụ có duyệt dùng ngay từ thao tác kế tiếp |
| Lịch sử | Mỗi lần tạo, sửa phòng ban | Ai làm, lúc nào, nội dung |

### 5.2. Xếp người vào cơ cấu

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Phòng ban | Phòng người đó làm việc | Không bắt buộc; bỏ trống là chưa xếp phòng | Phòng Kinh doanh (VHS) |
| Cấp trên trực tiếp (chỉ định riêng) | Người duyệt thay trưởng phòng | Không bắt buộc; bỏ trống là theo trưởng phòng. Không được là chính mình hoặc người đang dưới quyền mình | Trần Thị B |
| Công ty phân về | Công ty ký HĐLĐ, trả lương | Không bắt buộc; một công ty. Mã nhân viên cấp theo công ty này | VHS |
| Chức danh | Ghi trên hồ sơ, bảng cơ cấu | Không bắt buộc; tối đa 120 ký tự | Phó giám đốc |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Đề xuất chờ duyệt | HCNS gửi | Người duyệt theo tuyến, cuối cùng là Chủ tịch (R11) |
| Danh sách người | Đề xuất được duyệt, Chủ tịch sửa trực tiếp | Mỗi người có công ty, phòng ban, chức danh, cấp trên trực tiếp. Người chưa xếp phòng đứng đầu |
| Mã nhân viên mới | Đổi công ty phân về | Hồ sơ nhân sự; lịch sử ghi mã cũ và mã mới |
| Bảng cơ cấu tổ chức và tuyến báo cáo | Khi bấm tải | Tệp Word để ra thông báo toàn thể nhân viên: phòng ban, trưởng phòng, mỗi người một dòng với người báo cáo trực tiếp. Phạm vi như màn hình; không có lương, bảo hiểm |
| Lịch sử | Mỗi lần xếp phòng ban, chỉ định cấp trên | Ai làm, lúc nào, nội dung |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| ├ Phòng ban & cấp trên | Thêm, sửa, xoá phòng ban; xếp phòng ban; chỉ định cấp trên; tải bảng cơ cấu (Word); xem |
| └ Khai báo HCNS chờ duyệt | Duyệt, từ chối, rút lại đề xuất xếp người |

## 7. Tài khoản kiểm thử

Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md). Ba phòng ban test (Kinh doanh, Tài chính – Kế toán, Hành chính nhân sự) đều thuộc VHS; ba trưởng phòng được chỉ định riêng cấp trên là test.giamdoc.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người khai cơ cấu | Chủ tịch | – | test.chutich |
| Giám đốc sửa phòng ban | Giám đốc khối | Được giao công ty VHS | test.giamdoc |
| Trưởng phòng | Bất kỳ | Trưởng Phòng Kinh doanh (TEST) | test.truongbp |
| Nhân viên trong phòng | Nhân viên | Phòng Kinh doanh (TEST), không có cấp trên riêng | test.nhanvien |
| Người thay làm cấp trên | Bất kỳ | Trưởng phòng khác | test.kttruong |
| Người chưa có cấp trên | Nhân viên | VHS, không thuộc phòng ban nào | test.khongcaptren |
| Người ở công ty chưa có Giám đốc | Kế toán viên | MPN, không thuộc phòng ban nào | test.ketoan.mpn |

Chưa có tài khoản thuộc phòng ban dùng chung. Muốn thử R5 thì Chủ tịch tạo một phòng dùng chung và xếp một người vào.

**Kịch bản thử nhanh:**

1. Đăng nhập test.chutich → Nhân sự › Phòng ban & cấp trên. Mong đợi: cấp trên của test.nhanvien là test.truongbp; của test.truongbp là test.giamdoc; của test.khongcaptren là Chủ tịch (R2).
2. Đăng nhập test.giamdoc → Thêm phòng ban thuộc VHS, trực thuộc Phòng Kinh doanh (TEST). Mong đợi: lưu được; không chọn được công ty MPN, không đổi được trưởng phòng (R12). Xoá phòng vừa tạo. Mong đợi: xoá được (R9).
3. test.nhanvien xin nghỉ phép 3 ngày. Mong đợi: chờ test.truongbp xác nhận, rồi tới test.giamdoc là Giám đốc công ty VHS (R6).
4. test.nhanvien gửi thêm một đơn 1 ngày. test.chutich chỉ định cấp trên riêng của test.nhanvien là test.kttruong. Mong đợi: test.kttruong thấy và duyệt được đơn; test.truongbp không còn duyệt được (E1). Xong thì bỏ chỉ định riêng.
5. Đăng nhập test.ketoan.mpn → Công việc & Nghỉ phép › Nghỉ phép. Mong đợi: người duyệt là Chủ tịch vì chưa có cấp trên (R2).
