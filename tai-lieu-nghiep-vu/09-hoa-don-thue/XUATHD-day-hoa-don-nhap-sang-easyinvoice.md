# Đẩy hóa đơn nháp sang EasyInvoice `XUATHD`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quyết định của Chủ tịch ngày 01/12/2026; mã nguồn `Timori-ke-toan-app/easyinvoice.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Từ chứng từ bán hàng có khai hóa đơn bán ra, kế toán viên phụ trách công ty soạn hóa đơn nháp và gửi KTTH kiểm tra. KTTH (khác người soạn) kiểm tra đạt thì đẩy bản nháp sang phần mềm hóa đơn điện tử EasyInvoice; chưa đạt thì trả lại kèm lý do. Kế toán ký số và phát hành trên EasyInvoice như hiện nay; phần mềm kế toán đọc lại trạng thái và gắn số hóa đơn vào chứng từ bán hàng. Phần mềm không tự ký, phát hành, điều chỉnh, thay thế hay hủy hóa đơn. Hiện áp dụng cho các công ty đã cấu hình kết nối (ASTRAL-X và TPE theo yêu cầu ban đầu).

**Yêu cầu kỹ thuật:** Chờ EasyInvoice trả lời tối đa 30 giây mỗi lần gọi. Đọc trạng thái theo lô 50 hóa đơn, tối đa 400 hóa đơn mỗi công ty mỗi lần. Bản nháp để quá 3 ngày chưa ký thì cảnh báo. Mật khẩu tích hợp cần máy chủ có khóa mã hóa riêng.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán viên lập chứng từ bán hàng có hóa đơn bán ra"] --> B["Kế toán viên mở bản xem trước, gửi KTTH kiểm tra"]
    B --> C{"KTTH kiểm tra"}
    C -- "Trả lại" --> A
    C -- "Đạt" --> D["KTTH đẩy bản nháp sang EasyInvoice"]
    subgraph EI["EasyInvoice"]
        E["Kế toán ký số, phát hành"]
    end
    D --> E
    E --> F["Kế toán bấm Cập nhật trạng thái"]
    F --> G(["Kết thúc: số hóa đơn gắn vào chứng từ"])
```

Kế toán viên lập chứng từ bán hàng như thường lệ, khai mục hóa đơn bán ra nhưng để trống số hóa đơn. Ở thẻ Xuất hóa đơn (EasyInvoice), kế toán viên mở bản xem trước: phần mềm dựng hóa đơn từ các dòng doanh thu, liệt kê lỗi phải sửa và điểm cần lưu ý. Không còn lỗi thì kế toán viên chọn hình thức thanh toán, người mua hàng, email nhận hóa đơn và gửi KTTH kiểm tra. KTTH xem lại; đạt thì đẩy, chưa đạt thì trả lại kèm lý do để kế toán viên sửa và gửi lại. Sau khi bản nháp đã sang EasyInvoice, kế toán ký số (USB Token) và phát hành ngay trên EasyInvoice. Phần mềm kế toán đọc trạng thái khi kế toán bấm Cập nhật trạng thái và tự đọc lại mỗi ngày lúc 16:00; hóa đơn đã ký có số thì số được gắn vào chứng từ.

Nghiệp vụ này bắt đầu từ chứng từ bán hàng trong phần mềm kế toán. Kế hoạch xuất hóa đơn lập ở TIMORI ONE được mô tả riêng ở tài liệu Xuất hóa đơn & thu tiền.

**Tuyến duyệt**

| Người soạn | Bước duyệt | Mã |
|---|---|---|
| Kế toán viên hoặc Kế toán trưởng được giao công ty | Một Kế toán trưởng khác người soạn kiểm tra và đẩy | `pending → push` |

- KTTH và Kế toán trưởng nhóm cùng một nhóm quyền trong phần mềm kế toán; "khác người soạn" được so theo tên đăng nhập.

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

Ba trạng thái đầu là của yêu cầu kiểm tra; khi KTTH đẩy thành công, yêu cầu được xóa và hóa đơn mang các trạng thái còn lại. Người gửi hoặc KTTH có thể rút lại yêu cầu đang chờ. Với hóa đơn Chưa rõ kết quả, Nháp trên EasyInvoice, EasyInvoice từ chối hoặc Không còn trên EasyInvoice, kế toán viên có thể gửi kiểm tra lại để KTTH đẩy lần nữa (dùng lại khóa cũ nên bản nháp còn trên EasyInvoice được cập nhật, không sinh bản mới), hoặc xóa bản nháp. Bấm Cập nhật trạng thái có thể đưa Chưa rõ kết quả về Nháp trên EasyInvoice hoặc Đã ký.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ KTTH kiểm tra | Kế toán viên đã gửi, chờ KTTH đẩy hoặc trả lại | `einv_issue_req.state='pending'` |
| Bị trả lại | KTTH đã trả lại kèm lý do; kế toán viên sửa và gửi lại | `einv_issue_req.state='returned'` |
| Đang gửi | Phần mềm đang gọi EasyInvoice | `einv_issue.state='sending'` |
| Nháp trên EasyInvoice | Bản nháp chưa ký, chưa có số đã nằm trên EasyInvoice | `draft` |
| Chưa rõ kết quả | Lần gửi bị lỗi mạng hoặc quá giờ, chưa biết EasyInvoice đã nhận chưa | `unknown` |
| EasyInvoice từ chối | EasyInvoice báo lỗi, bên đó chưa có gì | `failed` |
| Đã ký, có số | Đã ký số trên EasyInvoice (kể cả đã khai báo thuế, bị điều chỉnh, bị thay thế); không đẩy lại, không xóa được | `signed` |
| Đã hủy trên EasyInvoice | Hóa đơn bị hủy bên EasyInvoice | `cancelled` |
| Không còn trên EasyInvoice | Bản nháp đã bị xóa bên EasyInvoice | `gone` |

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
| Trạng thái, số hóa đơn, mã tra cứu, kết quả của cơ quan thuế | Khi bấm Cập nhật trạng thái và lúc 16:00 hằng ngày | Lưu theo chứng từ; số hóa đơn, mẫu số, ký hiệu được gắn vào mục hóa đơn của chứng từ bán hàng | `getInvoicesByIkeys` · `apply()` |
| Cảnh báo | Khi xem Kiểm tra số liệu | Nháp quá 3 ngày chưa ký, chưa rõ kết quả, số tiền hoặc số hóa đơn lệch chứng từ, cơ quan thuế không chấp nhận, hóa đơn đã hủy mà chứng từ còn, yêu cầu bị trả lại | `checks()` |
| Nhật ký | Mỗi lần cấu hình, gửi, trả lại, rút lại, đẩy, xóa bản nháp, gắn số | Nhật ký chứng từ | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Phần mềm chỉ được tạo, cập nhật, đọc và xóa hóa đơn nháp chưa ký trên EasyInvoice; không gọi bất kỳ chức năng ký, phát hành, điều chỉnh, thay thế hay hủy nào.
- **R2** Chỉ KTTH được đẩy, và chỉ khi hóa đơn đang ở Chờ KTTH kiểm tra.
- **R3** Người đẩy phải khác người soạn (người đã gửi kiểm tra).
- **R4** Chứng từ thay đổi sau khi gửi kiểm tra thì không đẩy được; kế toán viên phải gửi kiểm tra lại.
- **R5** Tổng tiền trên màn hình phải bằng tổng tính lại tại lúc gửi và lúc đẩy, nếu không phần mềm yêu cầu mở lại bản xem trước.
- **R6** Hóa đơn đã ký hoặc đã hủy trên EasyInvoice không đẩy lại và không xóa được; cần sửa thì lập hóa đơn điều chỉnh, thay thế trên EasyInvoice.
- **R7** Chứng từ đã có số hóa đơn (không phải số do EasyInvoice cấp cho chính chứng từ đó) thì không đẩy được, vì hóa đơn đã lập ở nơi khác.
- **R8** Phần mềm không đẩy hóa đơn điều chỉnh giảm, hóa đơn ngoại tệ, chứng từ có dòng chiết khấu giảm giá (TK 521), hóa đơn ngày trong tương lai; những hóa đơn này lập trên EasyInvoice.
- **R9** Các dòng doanh thu của mỗi thuế suất phải cộng đúng bằng giá trị ghi ở mục hóa đơn; mỗi dòng phải có tên hàng và thuế suất.
- **R10** Mỗi chứng từ chỉ có một khóa trên EasyInvoice; đẩy lại luôn cập nhật đúng bản nháp đã có, không sinh hóa đơn trùng.
- **R11** Số hóa đơn chỉ được gắn vào chứng từ khi EasyInvoice báo đã ký và có số; nếu kế toán đã tự ghi một số khác trên chứng từ thì phần mềm không ghi đè mà báo lệch.
- **R12** Mật khẩu tích hợp được mã hóa bằng khóa riêng của máy chủ (cùng kho với mật khẩu cổng thuế), không hiện lại trên giao diện, không ghi vào nhật ký, không đưa vào thông báo lỗi.
- **R13** Trả lại phải ghi lý do từ 5 ký tự.
- **R14** Công ty phải khai mã số thuế hợp lệ mới cấu hình được kết nối; đổi cấu hình thì kết quả thử kết nối cũ bị xóa.

**Edge case**

*Khi soạn và gửi*

- **E1** Ký hiệu hóa đơn của năm trước, hóa đơn ngày năm nay → phần mềm chặn và nhắc KTTH cập nhật ký hiệu năm mới.
- **E2** Khách hàng không có mã số thuế → chỉ lưu ý (phù hợp khách lẻ); mã số thuế sai dạng (không phải 10 số, 10 số-3 số hoặc 12 số) → chặn.
- **E3** Khách hàng chưa có địa chỉ, hoặc số lượng × đơn giá khác thành tiền → chỉ lưu ý, vẫn gửi được.
- **E4** Tiền thuế trên chứng từ lệch so với thuế suất × giá trị → lưu ý; tiền thuế thấp đến mức một dòng bị âm → chặn.
- **E5** Chứng từ bán hàng đã bị hủy → không được đẩy hóa đơn. ⚠ Hiện phần mềm không kiểm tra trạng thái chứng từ nên vẫn soạn, gửi và đẩy được hóa đơn của chứng từ đã hủy.

*Khi đẩy*

- **E6** Mất kết nối hoặc quá giờ khi đẩy → hóa đơn chuyển Chưa rõ kết quả, giữ nguyên khóa; bấm Cập nhật trạng thái để biết EasyInvoice đã nhận chưa, đẩy lại sẽ cập nhật đúng bản đó (R10).
- **E7** EasyInvoice từ chối → báo lý do và mã lỗi của EasyInvoice; hóa đơn đã có bản nháp trước đó thì giữ trạng thái cũ.
- **E8** Hai người cùng bấm đẩy một chứng từ → lần bấm sau bị báo "đang gửi, chờ giây lát".
- **E9** Khóa mã hóa của máy chủ bị đổi → mật khẩu tích hợp không mở được; KTTH nhập lại.

*Sau khi đẩy*

- **E10** Bản nháp bị xóa trực tiếp trên EasyInvoice → lần cập nhật sau chuyển Không còn trên EasyInvoice.
- **E11** Số tiền trên EasyInvoice khác chứng từ → Cảnh báo khi còn nháp, Lỗi khi đã ký.
- **E12** Ngày phát hành trên EasyInvoice khác ngày hóa đơn trên chứng từ → danh sách ghi chú để kế toán sửa.
- **E13** Cơ quan thuế báo hóa đơn không hợp lệ → Lỗi, xử lý trên EasyInvoice.
- **E14** Hóa đơn bị hủy trên EasyInvoice mà chứng từ bán hàng vẫn còn → Cảnh báo kiểm tra lại doanh thu và thuế.
- **E15** Xóa bản nháp khi EasyInvoice không cho xóa → báo lỗi, gợi ý cập nhật trạng thái xem hóa đơn đã được ký chưa.
- **E16** Số hóa đơn chỉ về chứng từ khi có lượt cập nhật trạng thái → kế toán bấm Cập nhật trạng thái sau khi ký, hoặc chờ lượt tự động lúc 16:00.

## 5. Phân quyền

Quyền theo vai trò trong phần mềm kế toán và công ty được giao.

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Xem danh sách, bản xem trước; gửi kiểm tra; rút lại yêu cầu của mình; bấm Cập nhật trạng thái; xóa bản nháp chưa ký trên EasyInvoice | `ketoan` |
| Kế toán trưởng (KTTH, Kế toán trưởng nhóm) | Như Kế toán viên; cấu hình, thử, gỡ kết nối EasyInvoice; trả lại; rút lại yêu cầu của người khác; đẩy hóa đơn do người khác soạn (R3) | `ktt` |
| Chỉ xem | Xem danh sách, bản xem trước và cấu hình (không thấy mật khẩu) | `viewer` |
| Quản trị hệ thống | Như Kế toán trưởng với mọi công ty | `admin` |
| Hành chính nhân sự | Không vào được | `hcns` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| EasyInvoice | Phần mềm hóa đơn điện tử của SoftDreams mà công ty dùng để ký và phát hành hóa đơn | `api.easyinvoice.vn` |
| Hóa đơn nháp | Hóa đơn đã nằm trên EasyInvoice nhưng chưa ký số, chưa có số | `draft` |
| Tài khoản tích hợp | Tài khoản SoftDreams cấp riêng cho phần mềm khác gọi vào EasyInvoice | `username` |
| Ký hiệu hóa đơn | Chuỗi 7 ký tự gồm loại hóa đơn, năm và ký hiệu riêng của công ty, ví dụ 1C26TAA | `pattern` |
| Khóa hóa đơn | Mã riêng phần mềm gán cho mỗi chứng từ khi đẩy, để EasyInvoice nhận ra đúng bản nháp | `ikey` |
| KTTH | Kế toán phụ trách công ty | `ktt` |
| Khóa mã hóa của máy chủ | Khóa bí mật đặt ở cấu hình máy chủ, dùng để mã hóa mật khẩu đã lưu | `TAX_VAULT_KEY` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ kế toán (bán hàng) | Cung cấp dòng doanh thu, mục hóa đơn bán ra và khách hàng để dựng hóa đơn; nhận lại số hóa đơn, mẫu số, ký hiệu khi đã ký |
| Xuất hóa đơn & thu tiền (TIMORI ONE) | Lập kế hoạch xuất hóa đơn, theo dõi hạn và tiền thu về; mô tả ở tài liệu riêng |
| Quét hóa đơn điện tử | Hóa đơn đã phát hành xuất hiện lại khi quét chiều bán ra, để đối chiếu với sổ |
| Danh mục đối tượng, vật tư hàng hóa | Cung cấp tên, mã số thuế, địa chỉ khách hàng; mã, tên, đơn vị tính của hàng hóa |
| Kiểm tra số liệu | Hiển thị các cảnh báo của nghiệp vụ này |
