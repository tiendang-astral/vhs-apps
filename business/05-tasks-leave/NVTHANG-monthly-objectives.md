# Nhiệm vụ tháng `NVTHANG`

> **Căn cứ:** Quy định Chủ tịch ngày 19/12/2026 và 20/12/2026; ghi chú họp chuẩn hoá nghiệp vụ tháng 12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần nhiệm vụ tháng) · **Cập nhật:** 25/12/2026

**Mô tả:** Đầu mỗi tháng, mỗi người đăng ký nhiệm vụ của mình (nhóm A) và gửi cấp trên trực tiếp duyệt. Cấp trên bổ sung nhiệm vụ (nhóm B), chọn mức ưu tiên và độ phức tạp rồi duyệt hoặc trả lại. Trong tháng, việc được giao phát sinh tự vào bản (nhóm C); người đăng ký ghi tiến độ, tự đánh giá và có thể đăng ký bổ sung. Cuối tháng, cấp trên chấm từng nhiệm vụ và chốt; phần mềm tính kết quả tháng, xếp mức và áp các khoản trừ do trễ hạn. Kết quả tháng là cơ sở cho Đánh giá cuối năm, Bảng xếp hạng và Hiệu suất.

---

## 1. Luồng hoạt động

```plantuml
@startuml NVTHANG
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 340

|Người đăng ký|
start
repeat
  :Lập hoặc sửa bản nhiệm vụ tháng\n(nhóm A), gửi;
  |Cấp trên trực tiếp|
  :Bổ sung nhóm B, chọn ưu tiên\nvà độ phức tạp cho từng nhiệm vụ;
repeat while (Quyết định?) is (Trả lại) not (Duyệt)
|Người đăng ký|
:Thực hiện, ghi tiến độ, tự đánh giá;
if (Có việc mới được giao?) then (Có)
  |Phần mềm|
  :Thêm nhiệm vụ nhóm C;
else (Không)
endif
|Người đăng ký|
if (Đăng ký bổ sung?) then (Có)
  :Thêm nhiệm vụ nhóm A\nnhãn Bổ sung;
  |Cấp trên trực tiếp|
  if (Quyết định?) then (Chấp nhận)
    :Chọn ưu tiên, độ phức tạp;
  else (Không chấp nhận)
    :Ghi lý do;
  endif
else (Không)
endif
|Cấp trên trực tiếp|
:Chấm từng nhiệm vụ, chốt;
|Phần mềm|
:Tính kết quả tháng, xếp mức,\náp khoản trừ;
|Người đăng ký|
:Xem kết quả, phản hồi;
if (Cấp trên mở lại?) then (Mở lại)
  |Cấp trên trực tiếp|
  :Ghi lý do, chấm lại, chốt lại;
  |Cấp trên của người chấm|
  if (Quyết định?) then (Duyệt)
    :Ghi nhận kết quả mới;
  else (Không duyệt)
    :Giữ kết quả cũ;
  endif
else (Không)
endif
|Người đăng ký|
stop
@enduml
```

## 2. Sơ đồ trạng thái

### 2.1. Bản nhiệm vụ tháng

```mermaid
stateDiagram-v2
    state "Nháp (draft)" as draft
    state "Chờ duyệt (submitted)" as submitted
    state "Bị trả lại (rejected)" as rejected
    state "Đang thực hiện (approved)" as approved
    state "Đã chốt đánh giá (closed)" as closed
    state "Kết quả mở lại – chờ cấp trên duyệt (review)" as review
    [*] --> draft: Lập
    draft --> submitted: Gửi
    submitted --> draft: Rút lại
    submitted --> approved: Duyệt
    submitted --> rejected: Trả lại
    rejected --> submitted: Gửi lại
    approved --> closed: Chốt
    closed --> approved: Mở lại
    approved --> review: Chốt lại sau mở lại
    review --> closed: Duyệt hoặc không duyệt
    closed --> [*]
```

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chưa đăng ký | `none` | Người đó chưa có bản cho tháng này (không phải trạng thái lưu, chỉ hiển thị) |
| Nháp | `draft` | Người đăng ký đang soạn, chưa gửi; hoặc phần mềm tự lập khi có việc được giao, nhiệm vụ chuyển tiếp |
| Chờ duyệt | `submitted` | Đã gửi, chờ cấp trên trực tiếp duyệt |
| Bị trả lại | `rejected` | Cấp trên trả lại kèm lý do; người đăng ký sửa rồi gửi lại |
| Đang thực hiện | `approved` | Đã duyệt; người đăng ký thực hiện, tự đánh giá, đăng ký bổ sung; cấp trên chấm. Bản của Chủ tịch hoặc của người không tìm được người duyệt vào thẳng trạng thái này khi gửi |
| Đã chốt đánh giá | `closed` | Cấp trên đã chốt; kết quả tháng được ghi nhận |
| Kết quả mở lại – chờ cấp trên duyệt | `review` | Cấp trên đã mở lại và chấm lại; chờ cấp trên của người chấm duyệt kết quả mới |

### 2.2. Đăng ký bổ sung

Mỗi nhiệm vụ người đăng ký thêm vào nhóm A sau khi bản đã duyệt là một đăng ký bổ sung, mang nhãn "Bổ sung".

```mermaid
stateDiagram-v2
    state "Chờ chấp nhận (pending)" as pending
    state "Đã chấp nhận (ok)" as ok
    state "Không chấp nhận (rejected)" as no
    [*] --> pending: Người đăng ký thêm nhiệm vụ
    pending --> ok: Cấp trên chấp nhận
    pending --> no: Cấp trên không chấp nhận
    ok --> [*]
    no --> [*]
```

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Chờ chấp nhận | `pending` | Nhiệm vụ mới, chưa tính vào kết quả tháng; người đăng ký còn rút được (R13) |
| Đã chấp nhận | `ok` | Tính vào kết quả tháng như nhiệm vụ nhóm A khác |
| Không chấp nhận | `rejected` | Vẫn nằm trên bản kèm lý do của cấp trên, không tính vào kết quả tháng |

## 3. Quy tắc nghiệp vụ

- **R1** Chỉ cấp trên trực tiếp (TOCHUC-R2) được duyệt, trả lại, chấp nhận bổ sung, chấm, chốt và mở lại bản của một người; không vượt cấp.
  - Chủ tịch và Giám đốc không chấm người cách mình từ hai cấp trở lên.
  - Không ai tự duyệt, tự chấm bản của mình, trừ Chủ tịch: bản của Chủ tịch gửi là có hiệu lực, Chủ tịch tự chấm và chốt.
  - Chưa khai cấp trên, thuộc công ty đã phân Giám đốc → Giám đốc của công ty đó; nhiều Giám đốc thì ai cũng duyệt được.
  - Giám đốc, người của phòng ban dùng chung, hoặc người thuộc công ty chưa có Giám đốc → Chủ tịch.
- **R2** Bản phải có ít nhất một nhiệm vụ mới gửi được. Người đăng ký chỉ sửa kế hoạch khi bản ở Nháp hoặc Bị trả lại; sau khi duyệt chỉ ghi tiến độ, tự đánh giá và đăng ký bổ sung.
- **R3** Cấp trên phải tự chọn mức ưu tiên và độ phức tạp ở ô cấp trên, không lấy theo ô người đăng ký khai:
  - Khi duyệt bản: cho mọi nhiệm vụ nhóm A và B. Còn nhiệm vụ thiếu thì không duyệt được.
  - Khi chấp nhận đăng ký bổ sung: cho nhiệm vụ đó.
  - Nhóm C: ưu tiên lấy theo việc được giao; độ phức tạp để trống tính Bình thường; cấp trên chọn lại được.
- **R4** Nhóm C đi theo Giao việc (GIAOVIEC):
  - Việc được giao tự vào bản tháng hiện tại của người nhận chính và từng người phối hợp; chưa có bản thì phần mềm lập bản Nháp.
  - Việc bị hủy → bỏ dòng chưa chấm.
  - Đổi người nhận (người cũ không làm, chuyển việc cho người khác) → dòng của người cũ được giữ, chấm phần người cũ đã làm; người mới có dòng mới từ lúc nhận.
  - Bản tháng hiện tại đã chốt → việc vào bản tháng sau.
- **R5** Chỉ chốt được khi mọi nhiệm vụ được tính đã được cấp trên chấm và không còn đăng ký bổ sung Chờ chấp nhận.
- **R6** Kết quả tháng là bình quân kết quả cấp trên chấm, tính theo sức nặng từng nhiệm vụ.
  - Sức nặng = hệ số ưu tiên × hệ số độ phức tạp. Mặc định: Cao 3, Trung bình 2, Thấp 1; Phức tạp 1,5, Bình thường 1, Đơn giản 0,75. Lấy ô cấp trên; ô cấp trên trống thì lấy ô cá nhân. Các hệ số là tham số cấu hình (D2).
  - Có trọng số hạng mục (ô cấp trên) thì chia theo hạng mục trước, rồi theo sức nặng trong từng hạng mục.
  - Chỉ tính nhiệm vụ nhóm A, B, C và đăng ký bổ sung Đã chấp nhận; bổ sung Chờ chấp nhận, Không chấp nhận không tính.
  - Cấp trên chấm bằng cách chọn một trong năm mức; mỗi mức có một giá trị đại diện để tính bình quân. Kết quả tháng xếp mức theo cùng bảng:

  | Mức | Khoảng kết quả | Giá trị đại diện |
  |---|---|---|
  | Hoàn thành | Từ 100% | 100% |
  | Hoàn thành nhưng cần cố gắng hơn | 90% đến dưới 100% | 95% |
  | Chưa hoàn thành, cần nỗ lực hơn | 70% đến dưới 90% | 80% |
  | Chưa đạt, cần cải thiện rõ rệt | 50% đến dưới 70% | 60% |
  | Không đạt | Dưới 50% | 25% |

- **R7** Khống chế kết quả tháng (một nhiệm vụ Không đạt là nhiệm vụ cấp trên chấm dưới 50%):
  - Có nhiệm vụ ưu tiên Cao bị Không đạt → kết quả tháng tối đa 89,9%, tức cao nhất nằm trong khoảng 70% đến dưới 90%. Kết quả tính ra thấp hơn thì giữ nguyên.
  - Nhiệm vụ Không đạt chiếm từ một nửa tổng sức nặng trở lên → kết quả tháng tối đa 49,9% (Không đạt).
  - Trên bản ghi rõ quy tắc khống chế nào đã áp dụng.
- **R8** Mở lại bản đã chốt:
  - Phải ghi lý do. Bản về Đang thực hiện; kết quả, xác nhận đã xem và phản hồi cũ được lưu lại.
  - Chốt lại phải được cấp trên của người chấm duyệt. Không duyệt (ghi lý do) → khôi phục toàn bộ kết quả cũ.
  - Người chấm là Chủ tịch thì không cần bước duyệt.
- **R9** Hạn và khoản trừ áp dụng cho nhiệm vụ từ tháng 01/2027. Các tháng trước vẫn đăng ký, chấm và chốt được nhưng không bị nhắc hay trừ. Số ngày hạn và mức trừ là tham số cấu hình (D2).

  | Mốc | Hạn (mặc định) | Khi trễ |
  |---|---|---|
  | Đăng ký | Hết ngày 3 của tháng (tính cả Thứ Bảy, Chủ nhật). Người vào làm trong tháng: 3 ngày kể từ ngày vào làm | Trừ 5% kết quả tháng của người đăng ký. Ngày 1 và ngày 3 nhắc người chưa gửi; ngày 4 báo cấp trên danh sách người chưa đăng ký |
  | Duyệt | 3 ngày kể từ lần gửi gần nhất | Trừ 5% kết quả tháng đó của cấp trên |
  | Ngày chấm | Ngày cuối tháng | Nhắc người chưa tự đánh giá đủ, nhắc cấp trên số bản chờ chấm |
  | Chốt | Hết ngày 5 tháng sau | Trừ 5% kết quả tháng đó của cấp trên |

  - Người đăng ký chỉ bị trừ khi gửi lần đầu sau hạn.
  - Cấp trên mỗi tháng chỉ bị trừ một lần, dù chậm với bao nhiêu nhân viên, dù chậm cả duyệt lẫn chốt. Bản của cấp trên đã chốt vẫn bị trừ khi phát hiện chậm. Cấp trên bị trừ được báo, kèm báo Giám đốc khối và Chủ tịch.
  - Chủ tịch không bị trừ.
- **R10** Tháng không đăng ký (chưa gửi bản lần nào) được tính 0 điểm khi đánh giá cuối năm và xếp hạng, từ tháng 01/2027. Không áp dụng cho Chủ tịch và cho tháng trước khi vào làm (không bị nhắc, không tính 0).
- **R11** Nhiệm vụ nhiều tháng (ngày kết thúc ở tháng sau, kéo dài tối đa 36 tháng): mỗi tháng một dòng, chấm phần làm được trong tháng.
  - Có mốc từng tháng (tiến độ lũy kế cần đạt cuối tháng); bỏ trống thì chia đều, tháng cuối là 100%. Gợi ý mức khi chấm theo tiến độ so với mốc.
  - Nhiệm vụ tự đăng ký chưa đạt 100% tự chuyển sang bản tháng sau. Dòng chuyển tiếp không xóa được; muốn dừng thì cấp trên sửa ngày kết thúc.
  - Việc được giao còn dở: dòng tháng cũ ghi tiến độ lúc hết tháng; bản tháng mới có dòng "chuyển tiếp" kèm số ngày trễ hạn.
- **R12** Bản nhiệm vụ gồm ba nhóm:

  | | Nhóm A – Nhân viên tự khai báo | Nhóm B – Cấp trên bổ sung | Nhóm C – Phát sinh trong tháng |
  |---|---|---|---|
  | Ai thêm | Người đăng ký, khi bản ở Nháp hoặc Bị trả lại; cấp trên sửa được đến trước khi chốt | Chỉ cấp trên, trước khi duyệt; khóa sau khi duyệt | Phần mềm tự thêm từ việc trưởng phòng, cấp trên giao sau khi bản đã duyệt; không ai thêm tay |
  | Thêm sau khi duyệt | Có, là đăng ký bổ sung (R13) | Không | Tự thêm khi có việc mới được giao |
  | Sang tháng sau | Nhiệm vụ nhiều tháng chưa đạt 100% tự chuyển (R11) | Như nhóm A | Việc còn dở tự có dòng mới (R11) |
  | Gợi ý khi chấm | Theo tiến độ so với mốc tháng | Như nhóm A | Tình trạng việc, số ngày trễ hạn, mức người giao đánh giá khi xác nhận |

- **R13** Đăng ký bổ sung:
  - Là nhiệm vụ nhóm A, mang nhãn "Bổ sung"; chỉ người đăng ký thêm, khi bản ở Đang thực hiện.
  - Chấp nhận phải chọn ưu tiên và độ phức tạp (R3). Không chấp nhận phải ghi lý do.
  - Không có trạng thái "Bị bỏ": khi còn Chờ chấp nhận, người đăng ký rút được (dòng mất khỏi bản, ghi lịch sử). Cấp trên không xóa dòng chờ mà phải chọn Chấp nhận hoặc Không chấp nhận.
- **R14** Người dùng Nhiệm vụ tháng phải có đủ dữ liệu tổ chức: công ty phân về, phòng ban, vai trò và cấp trên trực tiếp xác định được theo TOCHUC-R2. Thiếu dữ liệu là việc HCNS phải bổ sung, không phải tình huống bình thường; tuyến dự phòng ở R1 chỉ để không treo bản.
- **R15** Cảnh báo và tổng hợp:
  - Kết quả tháng Không đạt (dưới 50%) hai tháng liền → khi chốt, cảnh báo nguy cơ bị cho nghỉ việc gửi người đó, cấp trên trực tiếp, người chốt và Trưởng phòng HCNS.
  - Đánh giá cuối năm cần từ 6 tháng có kết quả; từ 3 tháng Không đạt thì mức cả năm không vượt Chưa đạt, cần cải thiện rõ rệt. Giám đốc và Chủ tịch ghi thêm xếp loại cuối năm.
  - Bảng xếp hạng công khai theo năm (cần từ 6 tháng có kết quả) và theo quý (cần từ 2 tháng), toàn tập đoàn và trong từng công ty; không xếp Chủ tịch.
- **R16** Quyền:

  | Vai trò | Được làm | Được xem |
  |---|---|---|
  | Người đăng ký | Lập, sửa, gửi khi Nháp hoặc Bị trả lại; rút lại khi Chờ duyệt; sau duyệt: ghi tiến độ, tự đánh giá, đăng ký bổ sung; sau chốt: xác nhận đã xem, phản hồi | Bản của mình |
  | Cấp trên trực tiếp | Sửa kế hoạch, thêm nhóm B (trước duyệt), ghi ô cấp trên, duyệt, trả lại, chấp nhận bổ sung, chấm, chốt, mở lại | Bản người mình quản lý |
  | Cấp trên của người chấm | Duyệt hoặc không duyệt kết quả sau mở lại | Bản người thuộc quyền |
  | Cấp trên các cấp, Giám đốc | Không duyệt, chấm nếu không phải cấp trên trực tiếp | Bản người thuộc quyền; Giám đốc: nhân viên các công ty mình phụ trách, trừ phòng ban dùng chung |
  | Chủ tịch | Như cấp trên trực tiếp với người mình quản lý trực tiếp; tự chốt bản của mình | Tất cả |
  | Trưởng phòng HCNS, Nhân viên HCNS | Không | Đánh giá cuối năm |
  | Quản trị hệ thống, tài khoản đã tắt Công việc & Nghỉ phép | Không dùng chức năng này | Không |

**Đề xuất**

- **D1** *Bổ sung* — Hệ số chủ động: người tự đăng ký nhiều (nhóm A nhiều) được đánh giá cao hơn người chủ yếu do cấp trên bổ sung (nhóm B nhiều). Cách tính đề xuất: tỉ lệ chủ động = sức nặng nhóm A (gồm bổ sung Đã chấp nhận) ÷ sức nặng nhóm A + B; điểm cộng = tỉ lệ chủ động × mức cộng tối đa (mặc định 5%). Chỉ cộng khi bình quân nhóm A đạt từ 90%, để tránh đăng ký nhiều việc dễ; nhóm C không tính. Cộng trước khi áp khống chế R7, kết quả không quá 150%; trên bản ghi rõ điểm cộng. Tham khảo SAP SuccessFactors Goal Management (trọng số mục tiêu, điều chỉnh điểm tổng), Odoo Appraisal (mục tiêu do nhân viên tự đặt). Lý do: hiện ai nhiều việc A hay B đều tính như nhau, không khuyến khích chủ động.
- **D2** *Bổ sung* — Chuẩn hoá tham số cấu hình (theo mô hình Rating Scale / Performance Template của ERP): hệ số ưu tiên, độ phức tạp (R6); ngưỡng khống chế 89,9% và 50% sức nặng (R7); hạn đăng ký 3 ngày, hạn duyệt 3 ngày, hạn chốt ngày 5, mức trừ 5% (R9); mức cộng chủ động (D1); ngưỡng cảnh báo 50% hai tháng, số tháng tối thiểu cuối năm, theo quý (R15). Chủ tịch duyệt, Trưởng phòng HCNS nhập; mặc định là các giá trị hiện tại; phạm vi toàn tập đoàn, được ghi đè theo công ty; có hiệu lực từ một tháng chỉ định, không áp hồi tố cho tháng đã có bản; mỗi lần đổi ghi lịch sử. Lý do: hiện các giá trị nằm cứng trong phần mềm, đổi chính sách phải sửa phần mềm và dễ áp sai cho tháng cũ.
- **D3** *Chưa đúng* — R4: hiện đổi người nhận thì dòng chưa chấm của người cũ bị gỡ khỏi bản; cần giữ dòng, ghi tiến độ lúc chuyển để cấp trên chấm phần người cũ đã làm.
- **D4** *Chưa đúng* — R13: hiện cấp trên xóa được dòng bổ sung đang Chờ chấp nhận mà không cần lý do, và việc người đăng ký rút dòng không được ghi lịch sử; cần chặn cấp trên xóa, bắt buộc Không chấp nhận kèm lý do, ghi "Rút đăng ký bổ sung" khi người đăng ký rút.
- **D5** *Chưa đúng* — R7: hiện lời giải thích trên bản ghi "mức tháng cao nhất là Chưa hoàn thành, cần nỗ lực hơn"; cần ghi trần theo con số "tối đa 89,9% (khoảng 70% đến dưới 90%)".
- **D6** *Bổ sung* — R14: kiểm tra dữ liệu tổ chức. Đầu tháng, phần mềm lập danh sách người thiếu công ty, phòng ban, vai trò hoặc đang phải dùng tuyến dự phòng (không khai cấp trên) gửi Trưởng phòng HCNS; bản của người đó ghi cảnh báo "chưa khai cấp trên". Không cho khai cấp trên tạo vòng (hai người là cấp trên của nhau, TOCHUC-E2). Lý do: thiếu cấp trên thì bản rơi về Giám đốc, Chủ tịch mà không ai biết, dễ chậm duyệt và trừ điểm sai người.

## 4. Edge case

- **E1** Công ty có nhiều Giám đốc, nhân viên chưa khai cấp trên → Giám đốc nào cũng duyệt, chấm được; HCNS được báo để khai cấp trên (R14).
- **E2** Nhân viên và cấp trên cùng mở, cùng lưu một bản → phần mềm tự xử lý: mỗi người chỉ ghi phần của mình, không làm mất nhiệm vụ người kia vừa thêm (kể cả đăng ký bổ sung); người bấm lưu sau được báo "bản vừa được thay đổi" và thấy phần mới trước khi lưu tiếp.
- **E3** Cấp trên xóa nhiệm vụ của bản đã duyệt (kể cả bổ sung đã chấp nhận) → đối chiếu với bản lúc duyệt lần đầu (mốc đầu): xóa phải ghi lý do; lịch sử và màn chấm hiện rõ nhiệm vụ nào bị xóa so với mốc đầu.
- **E4** Đổi cấp trên giữa tháng → xác định chặt theo cơ cấu tổ chức tại lúc thao tác (TOCHUC-E1): bản đang chờ chuyển sang cấp trên mới và cấp trên mới được báo; cấp trên cũ không duyệt, chấm được nữa; khoản trừ chậm duyệt, chậm chốt tính cho người là cấp trên lúc quá hạn.
- **E5** Bản còn Nháp, chưa gửi:
  - Cấp trên không chấm, không chốt được.
  - Việc được giao vẫn vào bản (nhóm C) nhưng chỉ được chấm sau khi bản được gửi và duyệt.
  - Hết hạn đăng ký vẫn gửi được, bị trừ 5% (R9). Hết tháng mà chưa gửi lần nào → tháng không đăng ký, tính 0 điểm (R10).
- **E6** Nghỉ việc giữa tháng → làm bao nhiêu chấm bấy nhiêu: các dòng của người nghỉ giữ nguyên, cấp trên chấm phần đã làm tới ngày nghỉ, không quy đổi theo số ngày làm; việc bàn giao cho người khác có dòng mới ở bản của người nhận (NGHIVIEC). Các tháng sau ngày nghỉ không bị nhắc, không tính 0.

**Đề xuất**

- **D7** *Chưa đúng* — E1: hiện khi chậm duyệt, chậm chốt, tất cả các Giám đốc này đều bị trừ 5%; cần chỉ trừ người đã được khai là cấp trên, tình huống không khai cấp trên thì không trừ ai mà báo HCNS.
- **D8** *Chưa đúng* — E2: hiện người lưu sau gửi lên cả danh sách nhiệm vụ đã mở trước đó, nên nhiệm vụ người kia vừa thêm có thể bị xóa mà không báo; cần kiểm tra bản đã đổi kể từ lúc mở, nếu có thì báo người lưu sau và không xóa dòng họ chưa thấy.
- **D9** *Chưa đúng* — E3: hiện xóa được mà lịch sử chỉ ghi "Cấp trên cập nhật", không lưu bản lúc duyệt; cần lưu bản tại lúc duyệt lần đầu làm mốc đầu, bắt buộc lý do khi xóa và ghi tên nhiệm vụ bị xóa.
- **D10** *Chưa đúng* — E4: hiện cấp trên mới không được báo khi nhận bản đang chờ; cần báo cấp trên mới.
- **D11** *Chưa đúng* — E5: hiện màn hình không cho chấm bản Nháp, Chờ duyệt, nhưng gửi điểm từ trang Nhiệm vụ tháng thì điểm vẫn được ghi; cần chặn ghi điểm khi bản chưa ở Đang thực hiện.
- **D12** *Bổ sung* — E5: bản đã gửi rồi rút về Nháp và không gửi lại tới hết tháng → hiện không có kết quả mà cũng không tính 0; cần coi như tháng không đăng ký (R10). Lý do: người đăng ký có thể rút bản để tránh bị chấm.
- **D13** *Chưa đúng* — E6: hiện sau ngày nghỉ việc, người đó không còn trong phân hệ nên cấp trên không mở, chấm, chốt được bản tháng cuối và không bị trừ khi chậm chốt; cần cho chấm, chốt bản tháng cuối tới hạn chốt của tháng đó như người đang làm.
- **D14** *Bổ sung* — Hạn duyệt hiện tính lại từ lần gửi gần nhất, nên trả lại rồi gửi lại thì hạn duyệt kéo dài. Cần quyết định: giữ như hiện tại, hay tính từ lần gửi đầu. Lý do: cấp trên có thể trả lại để kéo dài hạn duyệt, tránh bị trừ.

## 5. Input & Output

### 5.1. Bản nhiệm vụ tháng

**Input**

Mỗi bản gồm các hạng mục, mỗi hạng mục gồm các nhiệm vụ. Nhiều trường có hai ô song song: ô cá nhân do người đăng ký ghi, ô cấp trên do cấp trên ghi.

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Tháng | Tháng đăng ký | Bắt buộc; mỗi người một bản cho mỗi tháng | 01/2027 |
| Hạng mục | Nhóm nhiệm vụ cùng chủ đề | Không bắt buộc; tối đa 200 ký tự; thuộc nhóm A, B hoặc C (R12) | Phát triển khách hàng |
| Trọng số hạng mục | Phần của hạng mục trong kết quả tháng | Không bắt buộc; 0 đến 100; chỉ ô cấp trên được dùng để tính (R6) | 40 |
| Nội dung nhiệm vụ | Việc phải làm | Bắt buộc; tối đa 1.000 ký tự; dòng trống bị bỏ qua | Ký 3 hợp đồng mới |
| Ngày bắt đầu, ngày kết thúc | Thời gian thực hiện | Không bắt buộc; kết thúc sau tháng đăng ký là nhiệm vụ nhiều tháng, tối đa 36 tháng | 02/01/2027 – 31/03/2027 |
| Kết quả mong đợi | Sản phẩm cần có khi xong | Không bắt buộc; tối đa 1.000 ký tự | Hợp đồng đã ký, đã nhận cọc |
| Mốc từng tháng | Tiến độ lũy kế cần đạt cuối mỗi tháng | Chỉ nhiệm vụ nhiều tháng; bỏ trống thì chia đều (R11) | 30% / 70% / 100% |
| Chỉ tiêu | Con số cần đạt | Không bắt buộc; tối đa 200 ký tự; ô cá nhân và ô cấp trên | 3 hợp đồng |
| Mức ưu tiên | Cao, Trung bình, Thấp | Ô cấp trên bắt buộc khi duyệt (R3) | Cao |
| Độ phức tạp | Phức tạp, Bình thường, Đơn giản | Ô cấp trên bắt buộc khi duyệt (R3) | Bình thường |
| Tiến độ lũy kế | Phần đã làm | 0 đến 100%; việc được giao lấy theo tiến độ của việc | 60% |
| Tự đánh giá | Người đăng ký tự chấm | 0 đến 150%; chỉ ghi sau khi bản được duyệt | 95% |
| Ghi chú cá nhân | Giải trình của người đăng ký | Không bắt buộc; tối đa 1.000 ký tự | Chờ khách ký phụ lục |
| Kết quả cấp trên chấm | Mức cấp trên chọn | Bắt buộc với mọi nhiệm vụ được tính trước khi chốt; chọn một trong 5 mức (R6) | Hoàn thành |
| Nhận xét của cấp trên | Nhận xét từng nhiệm vụ | Không bắt buộc; tối đa 1.000 ký tự | Đúng hạn, chất lượng tốt |
| Lý do | Lý do trả lại, mở lại, không duyệt kết quả sau mở lại | Bắt buộc với các thao tác đó | Thiếu chỉ tiêu doanh số |
| Phản hồi kết quả | Ý kiến của người được đánh giá | Không bắt buộc; sau khi chốt; tối đa 2.000 ký tự | Xin xem lại nhiệm vụ 2 |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Bản nhiệm vụ tháng | Khi lập; khi phần mềm thêm việc được giao, nhiệm vụ chuyển tiếp | Người đăng ký; màn Nhóm và Chấm điểm của cấp trên |
| Kết quả tháng, mức xếp loại | Tạm tính mỗi khi xem; ghi nhận khi chốt | Trên bản, kèm giải thích quy tắc khống chế và khoản trừ đã áp |
| Khoản trừ do trễ hạn | Gửi đăng ký sau hạn; rà soát hằng ngày thấy cấp trên chậm duyệt, chậm chốt | Trừ vào kết quả tháng; cấp trên bị trừ được báo, kèm Giám đốc khối và Chủ tịch |
| Thông báo duyệt | Gửi, duyệt, trả lại, đăng ký bổ sung, cấp trên cập nhật bản | Cấp trên trực tiếp hoặc người đăng ký |
| Thông báo kết quả | Chốt, mở lại, trình duyệt và duyệt kết quả sau mở lại, nhân viên phản hồi | Người được đánh giá, cấp trên trực tiếp, cấp trên của người chấm |
| Nhắc hạn | Ngày 1, 3, 4 của tháng và ngày cuối tháng | Người chưa đăng ký, chưa tự đánh giá; cấp trên có bản chờ chấm |
| Cảnh báo Không đạt hai tháng liền | Khi chốt (R15) | Người đó, cấp trên trực tiếp, người chốt, Trưởng phòng HCNS |
| Việc chờ xử lý | Mỗi khi xem; bản tin nhắc việc hằng ngày | Việc chờ tôi duyệt: bản chờ duyệt, chờ chấm, bổ sung chờ chấp nhận, kết quả mở lại chờ duyệt |
| Đánh giá cuối năm, Bảng xếp hạng | Mỗi khi xem (R15) | Trang Đánh giá cuối năm, Bảng xếp hạng |
| Thống kê Hiệu suất | Mỗi khi xem | Số nhiệm vụ theo mức, độ phức tạp, ưu tiên; điểm bình quân từng người; kèm việc được giao và ngày nghỉ, đi muộn; chỉ người mình được xem |
| Số liệu cho báo cáo nhân sự | Mỗi khi xem | Điều hành nhân sự, Hiệu quả nhân sự: kết quả tháng theo người, phòng ban, công ty |
| Lịch sử | Mỗi thao tác, kể cả thao tác phần mềm tự làm | Ai làm, lúc nào, ghi chú |

### 5.2. Đăng ký bổ sung

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| Nhiệm vụ bổ sung | Như một nhiệm vụ nhóm A (5.1), mang nhãn "Bổ sung" | Chỉ người đăng ký thêm, khi bản ở Đang thực hiện | Chuẩn bị hồ sơ thầu gói X |
| Ưu tiên, độ phức tạp (ô cấp trên) | Sức nặng của nhiệm vụ | Bắt buộc khi chấp nhận | Trung bình, Phức tạp |
| Lý do không chấp nhận | Vì sao không tính | Bắt buộc khi không chấp nhận; tối đa 1.000 ký tự | Đã nằm trong nhiệm vụ 3 |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| Đăng ký bổ sung Chờ chấp nhận | Người đăng ký lưu nhiệm vụ mới | Cấp trên trực tiếp được báo; hiện ở Việc chờ tôi duyệt |
| Chấp nhận / Không chấp nhận | Cấp trên quyết định | Người đăng ký được báo; nhiệm vụ được tính hoặc không vào kết quả tháng |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| ├ Nhiệm vụ tháng | Lập, gửi, rút lại, ghi tiến độ, tự đánh giá, đăng ký bổ sung, xem kết quả, phản hồi; cấp trên duyệt, trả lại, chấp nhận bổ sung, chấm, chốt, mở lại |
| ├ Chấm điểm | Chấm từng nhiệm vụ của cấp dưới, chốt (dùng được trên điện thoại) |
| ├ Đánh giá cuối năm | Xem kết quả 12 tháng, ghi xếp loại cuối năm |
| ├ Bảng xếp hạng | Xem hạng theo năm, theo quý |
| └ Hiệu suất | Xem thống kê theo khoảng tháng, lọc người, phòng ban, công ty |

## 7. Tài khoản kiểm thử

Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../../tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người đăng ký | Bất kỳ, trừ Quản trị hệ thống | Có cấp trên trực tiếp | test.nhanvien |
| Cấp trên trực tiếp | Bất kỳ | Là cấp trên trực tiếp của người đăng ký | test.truongbp |
| Cấp trên của người chấm | Bất kỳ | Là cấp trên trực tiếp của test.truongbp | test.giamdoc |
| Người nhận việc mới khi đổi người nhận (R4) | Bất kỳ | Cùng cấp trên | test.nhanvien2 |
| Giám đốc đăng ký bản của mình | Giám đốc khối | Bản do Chủ tịch duyệt | test.giamdoc |
| Chủ tịch | Chủ tịch | Bản của mình không cần duyệt | test.chutich |
| Người xem Đánh giá cuối năm, nhận cảnh báo | Trưởng phòng HCNS, Nhân viên HCNS | Chỉ Trưởng phòng HCNS nhận cảnh báo | test.truonghcns · test.hcns |
| Người chưa khai cấp trên (R1, R14) | Bất kỳ | Không thuộc phòng ban, không khai cấp trên | test.khongcaptren |
| Người vào làm giữa tháng (R9, R10) | Bất kỳ | Vào làm 15/12/2026 | test.thuviec |
| Hai Giám đốc cùng một công ty (E1) | Giám đốc khối | Cùng được giao một công ty | Chưa có – cần tạo thêm |

**Kịch bản thử nhanh:**

1. test.nhanvien → Công việc & Nghỉ phép › Nhiệm vụ tháng → tháng hiện tại → thêm một hạng mục với hai nhiệm vụ → Gửi. Mong đợi: Chờ duyệt.
2. test.truongbp → Việc chờ tôi duyệt → mở bản → thêm một nhiệm vụ nhóm B → bấm Duyệt khi chưa chọn ưu tiên, độ phức tạp. Mong đợi: bị chặn (R3). Chọn đủ ở cột cấp trên, Lưu, Duyệt. Mong đợi: Đang thực hiện; nhóm B bị khóa.
3. test.truongbp giao một việc cho test.nhanvien (GIAOVIEC). Mong đợi: việc hiện ở nhóm C của bản (R4).
4. test.nhanvien thêm hai nhiệm vụ đăng ký bổ sung. Mong đợi: nằm ở nhóm A, nhãn "Bổ sung – chờ chấp nhận" (R13). test.nhanvien xóa một dòng. Mong đợi: dòng mất, không có trạng thái "Bị bỏ". test.truongbp chấp nhận dòng còn lại (chọn ưu tiên, độ phức tạp).
5. test.truongbp đổi người nhận việc ở bước 3 sang test.nhanvien2. Mong đợi: dòng của test.nhanvien còn để chấm phần đã làm (R4; hiện chưa đúng – D3).
6. test.truongbp → Chấm điểm → chọn mức cho từng nhiệm vụ, trong đó một nhiệm vụ ưu tiên Cao chọn Không đạt, các nhiệm vụ khác Hoàn thành → Chốt. Mong đợi: kết quả tháng tối đa 89,9% (R7); test.nhanvien bấm "Tôi đã xem kết quả".
7. test.truongbp mở lại bản (ghi lý do), chấm lại, chốt. Mong đợi: Kết quả mở lại – chờ cấp trên duyệt. test.giamdoc → Việc chờ tôi duyệt → Không duyệt (ghi lý do). Mong đợi: kết quả cũ được khôi phục (R8).
8. Hạn, khoản trừ và tháng không đăng ký tính 0 chỉ áp dụng từ tháng 01/2027; thử ở tháng 12/2026 sẽ không có nhắc hạn hay trừ 5%.
