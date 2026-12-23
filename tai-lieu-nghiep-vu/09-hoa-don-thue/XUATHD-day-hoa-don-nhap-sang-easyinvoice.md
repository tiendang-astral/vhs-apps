# Đẩy hóa đơn nháp sang EasyInvoice `XUATHD`

> **Căn cứ:** Quyết định của Chủ tịch ngày 01/12/2026; mã nguồn `Timori-ke-toan-app/easyinvoice.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Từ chứng từ bán hàng có khai hóa đơn bán ra, kế toán viên phụ trách công ty soạn hóa đơn nháp và gửi KTTH kiểm tra. KTTH (khác người soạn) kiểm tra đạt thì đẩy bản nháp sang phần mềm hóa đơn điện tử EasyInvoice; chưa đạt thì trả lại kèm lý do. Kế toán ký số và phát hành trên EasyInvoice như hiện nay; phần mềm kế toán đọc lại trạng thái và gắn số hóa đơn vào chứng từ bán hàng. Phần mềm không tự ký, phát hành, điều chỉnh, thay thế hay hủy hóa đơn. Hiện áp dụng cho các công ty đã cấu hình kết nối (ASTRAL-X và TPE theo yêu cầu ban đầu). Kế hoạch xuất hóa đơn lập ở TIMORI ONE thuộc tài liệu riêng Xuất hóa đơn & thu tiền.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán viên lập chứng từ bán hàng có hóa đơn bán ra, để trống số hóa đơn"] --> B["Kế toán viên mở bản xem trước, gửi KTTH kiểm tra"]
    B --> C{"KTTH kiểm tra"}
    C -- "Trả lại" --> A
    C -. "Rút lại" .-> A
    C -- "Đạt – đẩy sang EasyInvoice" --> E
    subgraph EI["EasyInvoice"]
        E["Kế toán ký số (USB Token), phát hành"]
    end
    E --> F["Kế toán bấm Cập nhật trạng thái"]
    F --> G(["Kết thúc: số hóa đơn gắn vào chứng từ"])
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ KTTH kiểm tra" as pending
    state "Bị trả lại" as returned
    state "Đang gửi" as sending
    state "Nháp trên EasyInvoice" as draft
    state "Chưa rõ kết quả" as unknown
    state "EasyInvoice từ chối" as failed
    state "Đã ký, có số" as signed
    state "Đã hủy trên EasyInvoice" as cancelled
    state "Không còn trên EasyInvoice" as gone
    [*] --> pending: Kế toán viên gửi kiểm tra
    pending --> returned: KTTH trả lại
    returned --> pending: Gửi lại
    pending --> sending: KTTH đẩy
    sending --> draft: EasyInvoice nhận
    sending --> unknown: Mất kết nối
    sending --> failed: EasyInvoice từ chối
    draft --> signed: Ký trên EasyInvoice
    signed --> cancelled: Hủy trên EasyInvoice
    draft --> gone: Bị xóa bên EasyInvoice
    signed --> [*]
```

**Ghi chú**

- Chờ KTTH kiểm tra và Bị trả lại là trạng thái của yêu cầu kiểm tra. KTTH đẩy thành công thì yêu cầu được xóa; hóa đơn mang các trạng thái còn lại.
- Người gửi hoặc KTTH rút lại được yêu cầu kiểm tra; chứng từ trở về như chưa gửi.
- Chưa rõ kết quả, Nháp trên EasyInvoice, EasyInvoice từ chối, Không còn trên EasyInvoice: kế toán viên gửi kiểm tra lại để KTTH đẩy lần nữa, hoặc xóa bản nháp.
- Cập nhật trạng thái đưa Chưa rõ kết quả về Nháp trên EasyInvoice hoặc Đã ký, có số.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ KTTH kiểm tra | Kế toán viên đã gửi, chờ KTTH đẩy hoặc trả lại | `einv_issue_req.state='pending'` | `submit` |
| Bị trả lại | KTTH đã trả lại kèm lý do; kế toán viên sửa và gửi lại | `einv_issue_req.state='returned'` | `giveBack` |
| Đang gửi | Phần mềm đang gọi EasyInvoice | `einv_issue.state='sending'` | `push` |
| Nháp trên EasyInvoice | Bản nháp chưa ký, chưa có số đã nằm trên EasyInvoice | `draft` | `push` · `refresh` |
| Chưa rõ kết quả | Lần gửi bị lỗi mạng hoặc quá giờ, chưa biết EasyInvoice đã nhận chưa | `unknown` | `push` |
| EasyInvoice từ chối | EasyInvoice báo lỗi, bên đó chưa có gì | `failed` | `push` · `refresh` |
| Đã ký, có số | Đã ký số trên EasyInvoice (kể cả đã khai báo thuế, bị điều chỉnh, bị thay thế); không đẩy lại, không xóa được | `signed` | `refresh` |
| Đã hủy trên EasyInvoice | Hóa đơn bị hủy bên EasyInvoice | `cancelled` | `refresh` |
| Không còn trên EasyInvoice | Bản nháp đã bị xóa bên EasyInvoice | `gone` | `refresh` |

## 3. Input & Output

**Input** – cấu hình kết nối do KTTH nhập cho từng công ty:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Môi trường | Không | Chính thức (mặc định) hoặc Thử nghiệm | `env` |
| Tài khoản tích hợp | Có | Do SoftDreams cấp; 1–60 ký tự chữ, số, dấu chấm, gạch dưới, @, gạch ngang | `username` |
| Mật khẩu tích hợp | Có ở lần đầu hoặc khi đổi tài khoản | Tối đa 200 ký tự, không chứa dấu hai chấm hay khoảng trắng | `password` |
| Ký hiệu hóa đơn | Có | 7 ký tự như trên hóa đơn, ví dụ 1C26TAA; hai chữ số năm phải khớp năm của hóa đơn | `pattern` |

**Input** – thông tin kế toán viên nhập khi gửi kiểm tra:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Hình thức thanh toán | Không | Tiền mặt/Chuyển khoản (mặc định), Chuyển khoản, Tiền mặt, Đối trừ công nợ, Không thu tiền. Chứng từ đánh dấu trả tiền mặt thì mặc định Tiền mặt | `payment_method` |
| Người mua hàng | Không | Tối đa 200 ký tự | `buyer` |
| Email nhận hóa đơn | Không | Một hoặc nhiều địa chỉ hợp lệ | `email` |
| Tổng tiền đang xem | Có | Phải bằng tổng tính lại lúc gửi | `total` |

Hóa đơn được dựng từ chứng từ, không nhập tay:

| Trên hóa đơn | Lấy từ chứng từ | Mã |
|---|---|---|
| Dòng hàng | Mỗi dòng Có TK 511, 515, 711; tên lấy từ diễn giải dòng hoặc mã hàng; số lượng, đơn giá nếu có | `lines` |
| Thuế suất | Thuế suất từng dòng; hóa đơn một thuế suất thì lấy theo mục hóa đơn | `vat_rate` |
| Tiền thuế từng dòng | Tính theo thuế suất; chênh lệch làm tròn dồn vào dòng cuối của mỗi thuế suất để khớp đúng tiền thuế trên chứng từ | `vat` |
| Khách hàng | Đối tượng trên chứng từ (tên, mã số thuế, địa chỉ); tên và mã số thuế ghi ở mục hóa đơn được ưu tiên | `buyer` |
| Ngày hóa đơn | Ngày hóa đơn trên chứng từ | `inv_date` |
| Số tiền bằng chữ | Phần mềm tự đọc | `vndWords()` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Bản xem trước | Khi mở chứng từ ở thẻ Xuất hóa đơn | Hóa đơn dựng sẵn, danh sách lỗi phải sửa và điểm cần lưu ý | `preview()` |
| Yêu cầu kiểm tra | Khi kế toán viên gửi | Danh sách Xuất hóa đơn của KTTH; Kiểm tra số liệu ghi "chờ KTTH kiểm tra" | `einv_issue_req` |
| Bản nháp trên EasyInvoice | Khi KTTH đẩy | EasyInvoice, mang khóa riêng của chứng từ để lần đẩy sau cập nhật đúng bản đó | `importInvoice` · `ikey` |
| Trạng thái, số hóa đơn, mã tra cứu, kết quả của cơ quan thuế | Khi bấm Cập nhật trạng thái và lúc 16:00 hằng ngày | Đọc theo lô 50 hóa đơn, tối đa 400 hóa đơn mỗi công ty mỗi lần. Lưu theo chứng từ; số hóa đơn, mẫu số, ký hiệu được gắn vào mục hóa đơn của chứng từ bán hàng | `getInvoicesByIkeys` · `apply()` |
| Cảnh báo | Khi xem Kiểm tra số liệu | Nháp quá 3 ngày chưa ký, chưa rõ kết quả, số tiền hoặc số hóa đơn lệch chứng từ, cơ quan thuế không chấp nhận, hóa đơn đã hủy mà chứng từ còn, yêu cầu bị trả lại | `checks()` |
| Nhật ký | Mỗi lần cấu hình, gửi, trả lại, rút lại, đẩy, xóa bản nháp, gắn số | Nhật ký chứng từ | `audit()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Phần mềm chỉ được tạo, cập nhật, đọc và xóa hóa đơn nháp chưa ký trên EasyInvoice; không gọi bất kỳ chức năng ký, phát hành, điều chỉnh, thay thế hay hủy nào.
- **R2** Người soạn là Kế toán viên hoặc Kế toán trưởng được giao công ty. Người đẩy là KTTH (kế toán phụ trách công ty) khác người soạn, tức khác người đã gửi kiểm tra. KTTH và Kế toán trưởng nhóm cùng một nhóm quyền; "khác người soạn" so theo tên đăng nhập.
- **R3** Số liệu lúc đẩy phải đúng như lúc gửi kiểm tra:
  - Chứng từ thay đổi sau khi gửi kiểm tra thì không đẩy được; kế toán viên phải gửi kiểm tra lại.
  - Tổng tiền trên màn hình phải bằng tổng tính lại lúc gửi và lúc đẩy; lệch thì phải mở lại bản xem trước.
- **R4** Hóa đơn đã ký hoặc đã hủy trên EasyInvoice không đẩy lại và không xóa được; cần sửa thì lập hóa đơn điều chỉnh, thay thế trên EasyInvoice.
- **R5** Chứng từ đã có số hóa đơn (không phải số do EasyInvoice cấp cho chính chứng từ đó) thì không đẩy được, vì hóa đơn đã lập ở nơi khác.
- **R6** Phần mềm không đẩy hóa đơn điều chỉnh giảm, hóa đơn ngoại tệ, chứng từ có dòng chiết khấu giảm giá (TK 521), hóa đơn ngày trong tương lai; những hóa đơn này lập trên EasyInvoice.
- **R7** Các dòng doanh thu của mỗi thuế suất phải cộng đúng bằng giá trị ghi ở mục hóa đơn; mỗi dòng phải có tên hàng và thuế suất.
- **R8** Mỗi chứng từ chỉ có một khóa hóa đơn, là mã riêng để EasyInvoice nhận ra đúng bản nháp. Đẩy lại luôn cập nhật đúng bản nháp đã có, không sinh hóa đơn trùng.
- **R9** Số hóa đơn chỉ được gắn vào chứng từ khi EasyInvoice báo đã ký và có số. Kế toán đã tự ghi một số khác trên chứng từ thì phần mềm không ghi đè mà báo lệch.
- **R10** Mật khẩu tích hợp được mã hóa bằng khóa riêng của máy chủ (cùng kho với mật khẩu cổng thuế), không hiện lại trên giao diện, không ghi vào nhật ký, không đưa vào thông báo lỗi. Khóa máy chủ bị đổi thì mật khẩu cũ không mở được; KTTH nhập lại.
- **R11** Trả lại phải ghi lý do từ 5 ký tự.
- **R12** Công ty phải khai mã số thuế hợp lệ mới cấu hình được kết nối; đổi cấu hình thì kết quả thử kết nối cũ bị xóa.

**Edge case**

*Khi soạn và gửi*

- **E1** Ký hiệu hóa đơn của năm trước, hóa đơn ngày năm nay → phần mềm chặn và nhắc KTTH cập nhật ký hiệu năm mới.
- **E2** Khách hàng không có mã số thuế → chỉ lưu ý (phù hợp khách lẻ). Mã số thuế sai dạng (không phải 10 số, 10 số-3 số hoặc 12 số) → chặn.
- **E3** Khách hàng chưa có địa chỉ, hoặc số lượng × đơn giá khác thành tiền → chỉ lưu ý, vẫn gửi được.
- **E4** Tiền thuế trên chứng từ lệch so với thuế suất × giá trị → lưu ý. Tiền thuế thấp đến mức một dòng bị âm → chặn.
- **E5** Chứng từ bán hàng đã bị hủy → không được đẩy hóa đơn. ⚠ Hiện vẫn soạn, gửi và đẩy được hóa đơn của chứng từ đã hủy.

*Khi đẩy*

- **E6** Mất kết nối hoặc EasyInvoice quá 30 giây chưa trả lời → hóa đơn chuyển Chưa rõ kết quả, giữ nguyên khóa; bấm Cập nhật trạng thái để biết EasyInvoice đã nhận chưa, đẩy lại sẽ cập nhật đúng bản đó (R8).
- **E7** EasyInvoice từ chối → báo lý do và mã lỗi của EasyInvoice; hóa đơn đã có bản nháp trước đó thì giữ trạng thái cũ.
- **E8** Hai người cùng bấm đẩy một chứng từ → lần bấm sau bị báo "đang gửi, chờ giây lát".

*Sau khi đẩy*

- **E9** Số tiền trên EasyInvoice khác chứng từ → Cảnh báo khi còn nháp, Lỗi khi đã ký.
- **E10** Ngày phát hành trên EasyInvoice khác ngày hóa đơn trên chứng từ → danh sách ghi chú để kế toán sửa.
- **E11** Cơ quan thuế báo hóa đơn không hợp lệ → Lỗi, xử lý trên EasyInvoice.
- **E12** Hóa đơn bị hủy trên EasyInvoice mà chứng từ bán hàng vẫn còn → Cảnh báo kiểm tra lại doanh thu và thuế.
- **E13** Xóa bản nháp khi EasyInvoice không cho xóa → báo lỗi, gợi ý cập nhật trạng thái xem hóa đơn đã được ký chưa.

## 5. Phân quyền

Quyền theo vai trò trong phần mềm kế toán và công ty được giao.

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Xem danh sách, bản xem trước; gửi kiểm tra; rút lại yêu cầu của mình; bấm Cập nhật trạng thái; xóa bản nháp chưa ký trên EasyInvoice | `ketoan` |
| Kế toán trưởng (KTTH, Kế toán trưởng nhóm) | Như Kế toán viên; cấu hình, thử, gỡ kết nối EasyInvoice; trả lại; rút lại yêu cầu của người khác; đẩy hóa đơn do người khác soạn (R2) | `ktt` |
| Chỉ xem | Xem danh sách, bản xem trước và cấu hình (không thấy mật khẩu) | `viewer` |
| Quản trị hệ thống | Như Kế toán trưởng với mọi công ty | `admin` |
| Hành chính nhân sự | Không vào được | `hcns` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** (phần mềm Kế toán) | |
| └ Quét hóa đơn cổng thuế › tab Xuất hóa đơn (EasyInvoice) | Cấu hình kết nối, Soạn hóa đơn, Gửi KTTH kiểm tra, Rút lại, Trả lại, Đẩy sang EasyInvoice, Xóa bản nháp, Cập nhật trạng thái |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán viên soạn hóa đơn, gửi kiểm tra | Kế toán viên (phần mềm Kế toán) | Được giao công ty VHS ở phần mềm Kế toán | test.ketoan |
| KTTH cấu hình kết nối, kiểm tra, trả lại, đẩy | Kế toán trưởng (phần mềm Kế toán) | Được giao công ty; khác người soạn | test.ktth |
| Kế toán trưởng khác, khi KTTH tự soạn | Kế toán trưởng (phần mềm Kế toán) | Được giao công ty; khác người soạn | test.kttruong |
| Lãnh đạo chỉ xem | Chỉ xem (phần mềm Kế toán) | Được giao công ty; không thấy mật khẩu tích hợp | test.cfo (test.chutich, test.ksnb cùng quyền) |
| Người không được vào | Hành chính nhân sự (phần mềm Kế toán) | – | test.hcns |
| Người ký số, phát hành trên EasyInvoice | Kế toán có tài khoản EasyInvoice và USB Token của công ty | Công ty có tài khoản tích hợp do SoftDreams cấp | Chưa có – cần tạo thêm: tài khoản tích hợp EasyInvoice (môi trường Thử nghiệm của SoftDreams) cho VHS |

**Giới hạn ở local:** chưa có tài khoản tích hợp EasyInvoice nên chỉ thử được đến bước gửi kiểm tra, trả lại, rút lại và các chặn trước khi đẩy. Đẩy sang EasyInvoice, ký, phát hành và Cập nhật trạng thái không thử được ở local.

**Chuẩn bị:**

1. Đăng nhập phần mềm Kế toán bằng test.ktth, chọn VHS, vào Quét hóa đơn cổng thuế › tab Xuất hóa đơn (EasyInvoice), nhập Kết nối EasyInvoice: Môi trường Thử nghiệm, Tài khoản tích hợp và Mật khẩu tích hợp tùy ý (ví dụ `api` / `ThuNghiem1`), Ký hiệu hóa đơn `1C26TAA`, bấm Lưu kết nối. Lưu không gọi sang EasyInvoice nên tài khoản giả vẫn lưu được; nút Kiểm tra kết nối sẽ báo lỗi.
2. Đăng nhập test.ketoan, vào Nghiệp vụ › Lập chứng từ mới, lập chứng từ bán hàng của VHS ngày trong năm 2026: chọn một khách hàng có sẵn, dòng doanh thu (ví dụ Nợ 131 / Có 511), đánh dấu Kèm hóa đơn GTGT, để trống số hóa đơn, lưu.

**Kịch bản thử nhanh:**

1. test.ketoan mở tab Xuất hóa đơn (EasyInvoice), bấm Soạn hóa đơn ở dòng chứng từ vừa lập, xem bản xem trước rồi bấm "Gửi KTTH kiểm tra". Mong đợi: tình trạng Chờ KTTH kiểm tra; chưa có gì gửi sang EasyInvoice.
2. test.ktth mở cùng tab, bấm "Trả lại kế toán viên" và ghi lý do từ 5 ký tự trở lên. Mong đợi: tình trạng Bị trả lại kèm lý do; ghi lý do ngắn hơn thì bị chặn.
3. test.ketoan bấm "Sửa & gửi lại". Mong đợi: lại về Chờ KTTH kiểm tra.
4. test.ketoan sửa số tiền trên chứng từ rồi thử để KTTH đẩy. Mong đợi: test.ktth bấm "Đạt – đẩy sang EasyInvoice" bị chặn vì chứng từ đã thay đổi sau khi gửi kiểm tra.
5. test.ktth tự soạn và gửi kiểm tra một chứng từ khác rồi tự bấm đẩy. Mong đợi: bị chặn "Người kiểm tra phải khác người soạn"; phải nhờ test.kttruong kiểm tra.
