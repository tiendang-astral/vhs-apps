# Quét hóa đơn điện tử `QUETHD`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** mã nguồn `Timori-ke-toan-app/einvoice.mjs`, `einvauto.mjs`, `einvflow.mjs`, `einvdocs.mjs`, `einvmail.mjs`, `invrates.mjs`; hàm nhập hóa đơn XML trong `server.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Kế toán đăng nhập cổng hóa đơn điện tử của Cục Thuế thay cho từng công ty, phần mềm kế toán lấy về toàn bộ hóa đơn mua vào, bán ra trong kỳ kèm tệp XML gốc. Hóa đơn cũng có thể vào phần mềm qua tệp người bán gửi hoặc qua hộp thư nhận hóa đơn. Từ dữ liệu này, phần mềm đối chiếu với sổ sách và tờ khai GTGT, cảnh báo hóa đơn rủi ro, rà soát tình trạng người bán, lập sẵn chứng từ nháp có định khoản gợi ý, và giữ hồ sơ hóa đơn để phục vụ thanh tra, kiểm toán. Kết quả là kế toán biết hóa đơn nào chưa hạch toán, hóa đơn nào không được khấu trừ, và có chứng từ nháp để xem lại rồi ghi sổ.

**Yêu cầu kỹ thuật:** Máy chủ phải đặt tại Việt Nam (cổng thuế chặn địa chỉ nước ngoài). Mỗi lượt quét tối đa 24 tháng. Phiên đăng nhập cổng thuế giữ tối đa 8 giờ. Tệp XML gốc tối đa 20 MB; tệp kèm tối đa 8 MB, 20 tệp mỗi hóa đơn; thư nhận hóa đơn tối đa 25 MB. Lưu mật khẩu cổng thuế cần máy chủ có khóa mã hóa riêng. Chưa có số liệu về khối lượng hóa đơn.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán chọn công ty, nhập mật khẩu cổng thuế và mã captcha"] --> B["Kế toán chọn kỳ, loại hóa đơn và bấm quét"]
    B --> C["Kế toán nhập thêm mã captcha cho hóa đơn máy tính tiền (nếu chọn)"]
    C --> E["Kế toán xem cảnh báo rủi ro, rà soát người bán"]
    A2["Kế toán nạp tệp XML, ZIP, thư; hoặc hộp thư tự nhận"] --> E
    E --> F["Kế toán chọn hóa đơn, tạo chứng từ nháp"]
    subgraph CT["Chứng từ kế toán"]
        G["Kế toán xem lại định khoản, ghi sổ"]
    end
    F --> G
    G --> H["Kế toán đối chiếu tờ khai GTGT, xem thuế không được khấu trừ"]
    H --> I(["Kết thúc"])
```

Kế toán chọn công ty, nhập mật khẩu tài khoản cổng thuế của chính công ty đó (hoặc dùng mật khẩu đã lưu) và mã captcha do mình đọc trên màn hình. Sau khi đăng nhập, kế toán chọn kỳ và loại hóa đơn để quét; phần mềm tự chia theo tháng, tải danh sách và XML gốc. Nếu chọn hóa đơn khởi tạo từ máy tính tiền, phần mềm hỏi thêm một mã captcha. Khi quét xong, kế toán xem các thẻ cảnh báo, chọn những hóa đơn chưa hạch toán để phần mềm tạo chứng từ nháp, rồi mở từng chứng từ ở phân hệ chứng từ để xem lại và ghi sổ. Cuối kỳ, kế toán dùng thẻ Đối chiếu tờ khai GTGT và Thuế không được khấu trừ trước khi lập tờ khai.

Hóa đơn người bán gửi qua tệp hoặc qua hộp thư đi thẳng vào bước xem cảnh báo, và được cổng thuế xác nhận lại ở lần quét sau.

**Quét tự động** – không có tuyến duyệt; phần mềm có các lượt chạy tự động sau:

| Lượt chạy | Khi nào | Điều kiện | Mã |
|---|---|---|---|
| Quét ngay khi đăng nhập | Lúc kế toán đăng nhập có chọn tự quét | Quét kỳ kế toán chọn, hoặc từ đầu tháng trước đến hôm nay | `autoStart()` |
| Quét hằng ngày | 16:00 giờ Việt Nam | Công ty còn phiên cổng thuế và người đăng nhập đã bật tự quét. Không có hóa đơn máy tính tiền | `TAX_AUTO_SCAN_AT` · `autoTick()` |
| Đọc hộp thư nhận hóa đơn | Cùng mốc 16:00, hoặc khi kế toán bấm | Đã cấu hình hộp thư | `poll()` |
| Rà lại tình trạng người bán | Mỗi 24 giờ | Người bán có hóa đơn đầu vào trong 12 tháng gần đây, kết quả tra cũ hơn 7 ngày; tối đa 500 người bán mỗi lượt | `autoRecheck()` |

- Máy chủ khởi động lại thì không chạy bù mốc 16:00 đã qua.
- Sau 16:00, công ty đã từng quét hoặc đã lưu mật khẩu mà chưa được quét sẽ hiện nhắc ở Kiểm tra số liệu.

## 2. Sơ đồ trạng thái

Sơ đồ dưới là vòng trạng thái của một **lượt quét**:

```mermaid
stateDiagram-v2
    state "Đang quét" as running
    state "Chờ nhập captcha" as need_captcha
    state "Hoàn tất" as done
    state "Lỗi" as error
    state "Đã dừng" as cancelled
    [*] --> running: Bấm quét
    running --> need_captcha: Cần mã cho hóa đơn máy tính tiền
    need_captcha --> running: Nhập mã hoặc bỏ qua
    running --> done: Quét xong
    running --> error: Cổng thuế lỗi, hết phiên
    running --> cancelled: Kế toán dừng
    need_captcha --> cancelled: Kế toán dừng
    done --> [*]
    error --> [*]
    cancelled --> [*]
```

Chờ captcha quá 10 phút thì phần mềm bỏ qua bước máy tính tiền và quét tiếp. Máy chủ khởi động lại khi đang quét thì lượt quét chuyển sang Lỗi. Ở mọi kết thúc, hóa đơn đã lấy được vẫn được giữ.

| Trạng thái lượt quét | Ý nghĩa | Mã |
|---|---|---|
| Đang quét | Phần mềm đang lấy danh sách, tải XML gốc, rà người bán | `running` |
| Chờ nhập captcha | Cổng thuế đòi thêm mã captcha để tra hóa đơn máy tính tiền | `need_captcha` |
| Hoàn tất | Đã quét xong; kỳ này được tính là "đã quét" khi đối chiếu | `done` |
| Lỗi | Dừng giữa chừng vì cổng thuế lỗi, hết phiên hoặc máy chủ khởi động lại | `error` |
| Đã dừng | Kế toán bấm dừng | `cancelled` |

Mỗi **hóa đơn** đã quét mang trạng thái do cổng thuế ghi; phần mềm lưu lại và so với lần quét trước:

| Trạng thái hóa đơn | Ý nghĩa với kế toán | Mã |
|---|---|---|
| Hóa đơn mới | Còn giá trị | `tthai=1` |
| Hóa đơn thay thế / điều chỉnh | Còn giá trị; được nối với hóa đơn gốc ở thẻ Điều chỉnh, thay thế | `tthai=2` · `tthai=3` |
| Đã bị điều chỉnh | Còn giá trị, nhắc kiểm tra hóa đơn điều chỉnh đi kèm | `tthai=5` |
| Đã bị thay thế / đã bị hủy | Không còn giá trị: không kê khai, không đối chiếu, không thanh toán | `tthai=4` · `tthai=6` |
| Chưa được cấp mã / bị từ chối cấp mã | Chưa có giá trị cho đến khi cơ quan thuế cấp mã | `ttxly` ngoài 5, 6, 7, 8 |
| Nhận qua tệp | Hóa đơn vào phần mềm từ tệp hoặc hộp thư, chưa được cổng thuế xác nhận | `source='file'` |

## 3. Input & Output

**Input** – thông tin kế toán nhập khi đăng nhập và quét:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty được giao, đã khai mã số thuế 10 số hoặc 10 số-3 số | `company_id` |
| Tên đăng nhập cổng thuế | Không | Mặc định là mã số thuế công ty; phải bắt đầu bằng mã số thuế công ty | `username` |
| Mật khẩu cổng thuế | Có, trừ khi đã lưu | Tối đa 200 ký tự | `password` |
| Mã captcha | Có | Do kế toán đọc trên ảnh; dùng một lần, hết hạn sau ít phút | `ckey` · `cvalue` |
| Lưu mật khẩu | Không | Chỉ lưu được khi máy chủ đã đặt khóa mã hóa | `remember` |
| Bật tự quét | Không | Chọn ít nhất một loại: mua vào hoặc bán ra; có thể thêm máy tính tiền cho lượt quét ngay | `auto` · `auto_types` |
| Kỳ quét | Có | Từ ngày đến ngày; tối đa 24 tháng; không sau hôm nay | `from` · `to` |
| Loại hóa đơn | Có | Mua vào (mặc định), bán ra, hoặc cả hai | `directions` |
| Hóa đơn máy tính tiền | Không | Cần nhập thêm captcha trong lúc quét | `mtt` |
| Tệp hóa đơn | Khi nạp tệp | Tối đa 40 tệp mỗi lần: XML, ZIP (tối đa 200 tệp bên trong) hoặc thư .eml; PDF, ảnh đi kèm được gắn làm bản thể hiện | `files[]` |
| Tệp kèm hồ sơ | Không | PDF, JPG, PNG, DOC, DOCX, XLS, XLSX; tối đa 8 MB; tối đa 20 tệp mỗi hóa đơn; chọn loại hồ sơ (Hợp đồng, Biên bản nghiệm thu, Phiếu nhập kho…) | `einv_attach` |
| Hộp thư nhận hóa đơn | Không | Địa chỉ hộp thư, mật khẩu ứng dụng (8–200 ký tự), thư mục; mặc định máy chủ thư Gmail | `einv_mailbox` |
| Khớp tên hàng với mã hàng | Không | Chỉ chọn mã hàng nhập kho đang dùng, hoặc đánh dấu "không nhập kho" | `einv_item_map` |

**Theo nguồn** – điểm khác nhau giữa các cách hóa đơn vào phần mềm:

| | Quét cổng thuế | Hóa đơn máy tính tiền | Nạp tệp | Hộp thư |
|---|---|---|---|---|
| Nguồn ghi trên hóa đơn | `query` | `sco-query` | `file` | `file` |
| Thông tin cần thêm | Mật khẩu, captcha | Thêm một captcha trong lúc quét | Tệp XML | Hộp thư, mật khẩu ứng dụng |
| Xác định công ty | Công ty đang chọn | Công ty đang chọn | Theo mã số thuế người mua / người bán trong các công ty kế toán phụ trách | Theo mã số thuế trong toàn bộ công ty của phần mềm |
| Trạng thái ban đầu | Theo cổng thuế | Theo cổng thuế | Nhận qua tệp, chờ cổng thuế xác nhận | Như nạp tệp |
| Tự chạy | Có, lúc 16:00 nếu còn phiên | Không | Không | Có, lúc 16:00 |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Danh sách hóa đơn mua vào, bán ra | Mỗi lượt quét, nạp tệp, đọc hộp thư | Thẻ Hóa đơn mua vào, Hóa đơn bán ra; mỗi dòng kèm chứng từ đã khớp trên sổ | `einv` |
| XML gốc | Khi quét (tải ngay sau danh sách), khi tải lại từng hóa đơn, khi nạp tệp | Lưu theo hóa đơn; tải từng tệp hoặc gói ZIP theo kỳ | `einv_file` |
| Lịch sử lượt quét | Mỗi lượt quét | 20 lượt gần nhất trên thẻ Quét từ cổng thuế, kèm ghi chú (thiếu hóa đơn, XML không tải được và lý do) | `einv_scan` |
| Tình trạng người bán | Khi quét, khi bấm Rà soát, khi tự rà | Thẻ Rà soát người bán; dùng chung cho mọi công ty trong Group | `einv_seller` |
| Cảnh báo rủi ro | Khi xem | Thẻ Cảnh báo rủi ro, Kiểm tra số liệu, bảng Kiểm tra kế toán của Chủ tịch trên TIMORI ONE | `analyse()` · `summary()` |
| Chứng từ nháp | Khi kế toán chọn hóa đơn và bấm tạo | Chứng từ mua hàng hoặc bán hàng nháp, có định khoản gợi ý, mã hàng, số lượng; kế toán xem lại rồi ghi sổ | `toVouchers()` |
| Định khoản bổ sung | Khi kế toán bấm tự định khoản hoặc điền mã hàng nhập kho | Điền vào chứng từ nháp tạo từ hóa đơn còn dòng trống | `fillDrafts()` · `stockApply()` |
| Đối chiếu tờ khai GTGT | Khi chọn kỳ tháng hoặc quý | So số trên cổng thuế, trên sổ và trên tờ khai 01/GTGT; liệt kê từng hóa đơn lệch | `recon()` |
| Thuế không được khấu trừ | Khi xem | Danh sách hóa đơn đã ghi sổ chia ba mức Loại, Đề xuất loại, Theo dõi; số gợi ý chuyển sang tờ khai | `nondeduct()` |
| Bảng kê mua vào, bán ra | Khi xem | Theo kỳ, có cột số trên sổ, chênh lệch và tổng theo thuế suất | `listing()` |
| Chuỗi điều chỉnh, thay thế | Khi xem | Nối hóa đơn gốc với hóa đơn mới, việc phải làm trên sổ, bút toán đề xuất, nhắc khai bổ sung | `chain()` |
| Đã chi, chưa có hóa đơn | Khi xem | Khoản đã trả nhà cung cấp chưa có hóa đơn bù; khoản chi thẳng vào chi phí không kèm hóa đơn | `nobill()` |
| Phân tích cho lãnh đạo | Khi xem | Biến động theo tháng, tỷ trọng nhà cung cấp, hóa đơn đã / chưa thanh toán, người bán lạ | `insights()` |
| Gói hồ sơ hóa đơn | Khi tải | Tệp ZIP gồm XML gốc và các tệp kèm của một hóa đơn | `dossier()` |
| Nhật ký | Mỗi lần đăng nhập, quét, lưu / xóa mật khẩu, nạp tệp, đính kèm, tự định khoản | Nhật ký của phần mềm kế toán | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

*Đăng nhập và bảo vệ mật khẩu*

- **R1** Mỗi công ty chỉ được quét bằng tài khoản cổng thuế của chính công ty đó: tên đăng nhập phải bắt đầu bằng mã số thuế công ty.
- **R2** Mã captcha luôn do người dùng tự đọc và gõ; phần mềm không tự giải captcha.
- **R3** Mật khẩu cổng thuế chỉ được lưu khi kế toán chọn lưu. Mật khẩu được mã hóa bằng khóa riêng của máy chủ; khóa này không nằm trong cơ sở dữ liệu và bản sao lưu. Mật khẩu không bao giờ hiện lại trên giao diện hay ghi vào nhật ký. Mật khẩu ứng dụng của hộp thư được bảo vệ cùng cách.
- **R4** Phiên đăng nhập cổng thuế chỉ giữ trong bộ nhớ máy chủ, theo từng người và từng công ty, hết sau 8 giờ hoặc khi máy chủ khởi động lại.
- **R5** Sai mật khẩu hoặc captcha 3 lần liên tiếp thì phần mềm tạm khóa đăng nhập của công ty đó 15 phút, để cổng thuế không khóa tài khoản.

*Quét và lưu hóa đơn*

- **R6** Mỗi công ty chỉ có một lượt quét chạy tại một thời điểm.
- **R7** Hóa đơn cổng thuế trả về mà không mang mã số thuế của công ty đang quét thì phần mềm dừng cả lượt quét.
- **R8** Mỗi hóa đơn được nhận diện bằng công ty, chiều mua / bán, mã số thuế người bán, mẫu số, ký hiệu và số hóa đơn; quét lại chỉ cập nhật, không tạo bản trùng. Trạng thái đổi so với lần trước thì được ghi lại để cảnh báo.
- **R9** Hóa đơn mua vào được hỏi theo từng "kết quả kiểm tra" (đã cấp mã, Cục Thuế đã nhận không mã) trước, rồi mới hỏi một lượt chung; một cách hỏi bị cổng từ chối không làm hỏng lượt quét.
- **R10** Hóa đơn đã bị thay thế, đã bị hủy, chưa được cấp mã hoặc bị từ chối cấp mã không được tính vào kê khai, đối chiếu, thanh toán và không được tạo chứng từ.
- **R11** Hóa đơn trên cổng thuế và chứng từ trên sổ được coi là một khi trùng mã số thuế đối tác, ký hiệu (bỏ chữ số mẫu ở đầu) và số hóa đơn (bỏ số 0 ở đầu).
- **R12** XML gốc tải về được so lại với dữ liệu cổng thuế (mã số thuế hai bên, ký hiệu, số, giá trị, thuế) và được xem có khối chữ ký số hay không.

*Tạo chứng từ và định khoản*

- **R13** Chứng từ tạo từ hóa đơn luôn ở trạng thái nháp; kế toán phải xem lại rồi mới ghi sổ.
- **R14** Tài khoản chỉ được điền sẵn khi lịch sử ghi sổ đủ rõ: cùng đối tượng và nội dung, hoặc một tài khoản chiếm từ 70% số lần đã ghi sổ. Căn cứ gợi ý được ghi vào nhật ký chứng từ.
- **R15** Mã hàng chỉ được tự gắn khi kế toán đã xác nhận khớp, hoặc khi trùng mã / tên hàng trong danh mục (cùng đơn vị tính), hoặc khi tên hàng đã từng hạch toán vào đúng một mã.
- **R16** Phần mềm chỉ tự tạo mã hàng mới khi dòng hóa đơn được hạch toán vào tài khoản kho (152, 153, 155, 156) theo lịch sử; dịch vụ, chi phí không tự tạo mã.
- **R17** Hóa đơn điều chỉnh giảm được lập thành bút toán đảo chiều, lấy tài khoản của chứng từ gốc.

*Đối chiếu và cảnh báo*

- **R18** Một kỳ chỉ được coi là "đã quét" khi có lượt quét hoàn tất phủ kỳ đó; hóa đơn có trên sổ mà không có trên cổng chỉ bị báo lỗi trong kỳ đã quét.
- **R19** Hóa đơn đầu vào từ 5 triệu đồng ghi thanh toán tiền mặt bị cảnh báo không được khấu trừ thuế GTGT.
- **R20** Người bán có trạng thái "không hoạt động tại địa chỉ đăng ký", "ngừng hoạt động" hoặc "chấm dứt hiệu lực mã số thuế" bị xếp mức Lỗi và được đề xuất loại khỏi khấu trừ; Kế toán trưởng quyết định theo ngày thông báo của cơ quan thuế.
- **R21** Người bán đã tra trong 7 ngày thì không hỏi lại cổng thuế, trừ khi kế toán chọn rà lại tất cả.
- **R22** Khi cổng thuế không trả thông tin cho một mã số thuế đã từng tra được, phần mềm giữ nguyên tình trạng cũ và hỏi lại ở lượt sau, không ghi đè thành "không tìm thấy".
- **R23** Hóa đơn điều chỉnh, thay thế làm đổi số của một kỳ mà tờ khai GTGT kỳ đó đã nộp thì phần mềm nhắc Kế toán trưởng xem xét khai bổ sung.
- **R24** Khoản đã trả nhà cung cấp được trừ dần vào hóa đơn theo thứ tự ngày (trả trước bù trước); quá 30 ngày chưa có hóa đơn bù thì cảnh báo.

**Edge case**

*Khi đăng nhập và quét*

- **E1** Kế toán chọn công ty A nhưng nhập tài khoản cổng thuế của công ty B → phần mềm chặn và hướng dẫn chọn đúng công ty (R1).
- **E2** Cổng thuế báo phiên hết hạn giữa lượt quét → lượt quét chuyển Lỗi, hóa đơn đã quét vẫn giữ; kế toán đăng nhập lại rồi quét tiếp (R4).
- **E3** Cổng thuế giới hạn tần suất truy cập → phần mềm thử lại vài lần, vẫn không được thì báo chờ 10–15 phút.
- **E4** Cổng thuế báo tổng số hóa đơn khác số lấy được → lượt quét vẫn hoàn tất, có ghi chú đề nghị quét lại kỳ đó.
- **E5** Máy chủ đặt ngoài Việt Nam, lỗi tên miền hoặc chứng chỉ → phần mềm báo rõ nguyên nhân; nút "Kiểm tra kết nối cổng thuế" kiểm từng bước mạng, bảo mật, lấy captcha và tra cứu mã số thuế.
- **E6** Bước máy tính tiền bị cổng từ chối captcha 4 lần → phần mềm bỏ qua riêng bước này; hóa đơn thường và XML đã tải vẫn giữ.
- **E7** Máy chủ khởi động lại khi đang quét → lượt quét chuyển Lỗi, phiên đăng nhập mất; kế toán đăng nhập và quét lại. Mốc quét 16:00 đã qua không được chạy bù.
- **E8** Khóa mã hóa của máy chủ bị đổi → mật khẩu đã lưu không mở được; phần mềm yêu cầu nhập lại mật khẩu (R3).

*XML gốc và hóa đơn nhận qua tệp*

- **E9** Cổng thuế không trả XML của một hóa đơn → phần mềm ghi lý do cho từng hóa đơn, cho tải lại từng hóa đơn; lượt tự quét tải bù tối đa 300 XML của kỳ cũ mỗi lần. Hóa đơn cổng báo không có hồ sơ gốc thì kế toán xin tệp của người bán.
- **E10** XML gốc lệch dữ liệu cổng thuế → cảnh báo mức Lỗi, không hạch toán theo tệp đó (R12).
- **E11** XML không có chữ ký số → cảnh báo. ⚠ Hiện phần mềm chỉ xem tệp có khối chữ ký hay không, chưa xác thực chữ ký và chứng thư số.
- **E12** Tệp XML chứa khai báo DOCTYPE hoặc ENTITY → phần mềm từ chối tệp đó.
- **E13** Hóa đơn nhận qua tệp, lần quét sau của kỳ đó không thấy trên cổng thuế → cảnh báo mức Lỗi, không hạch toán, không kê khai.
- **E14** Hóa đơn nhận qua tệp chưa được cổng thuế xác nhận → phải đứng riêng khỏi số "trên cổng thuế". ⚠ Hiện hóa đơn nhận qua tệp vẫn được cộng vào cột "trên cổng thuế" ở thẻ Đối chiếu tờ khai GTGT và được tạo chứng từ như hóa đơn đã xác nhận; chỉ có một cảnh báo mức Thông tin.
- **E15** Tệp kèm bị đổi đuôi → phải bị từ chối dựa trên nội dung tệp. ⚠ Hiện phần mềm kiểm nội dung với PDF, ảnh, DOCX, XLSX khi đính kèm tay; tệp DOC, XLS và mọi tệp đi kèm trong thư hoặc ZIP chỉ được kiểm tra đuôi.
- **E16** Tải gói XML theo kỳ có hơn 5.000 hóa đơn → phải tải đủ hoặc báo rõ. ⚠ Hiện phần mềm chỉ đóng gói 5.000 hóa đơn đầu và không báo còn thiếu.

*Hộp thư nhận hóa đơn*

- **E17** Hộp thư từ chối đăng nhập → phần mềm hướng dẫn dùng mật khẩu ứng dụng và bật IMAP. Thư lớn hơn 25 MB bị bỏ qua và ghi lại.
- **E18** Lần đọc đầu tiên hoặc đổi hộp thư → phần mềm đọc thư 30 ngày gần nhất, tối đa 60 thư mỗi lượt; các lượt sau chỉ đọc thư mới. Phần mềm chỉ đọc, không đánh dấu đã đọc, không xóa thư.
- **E19** Một hộp thư nhận hóa đơn dùng chung cho cả hệ thống, đưa hóa đơn vào mọi công ty theo mã số thuế → việc cấu hình phải giới hạn cho người có trách nhiệm chung. ⚠ Hiện mọi Kế toán viên, của bất kỳ công ty nào, đều cấu hình, đổi hoặc gỡ được hộp thư này.

*Tạo chứng từ và cảnh báo*

- **E20** Hóa đơn đã có chứng từ nhập tay → màn hình chỉ cho chọn hóa đơn chưa hạch toán. ⚠ Hiện máy chủ không kiểm tra lại, chỉ chặn trùng với chứng từ đã tạo từ chính hóa đơn đó; gọi thẳng vào phần mềm vẫn tạo được chứng từ nháp thứ hai.
- **E21** XML ghi hình thức thanh toán "Tiền mặt/Chuyển khoản" → không được coi là trả tiền mặt (R19). ⚠ Hiện khi tạo chứng từ, phần mềm đánh dấu "thanh toán tiền mặt" cho mọi hóa đơn có chữ "tiền mặt" trong hình thức thanh toán, nên hóa đơn từ 5 triệu ghi "Tiền mặt/Chuyển khoản" bị tờ khai 01/GTGT tự loại thuế khỏi chỉ tiêu [25]. Thẻ Cảnh báo rủi ro thì xử lý đúng.
- **E22** Hóa đơn đã hạch toán sau đó bị thay thế hoặc hủy → cảnh báo mức Lỗi "vẫn hạch toán"; thẻ Điều chỉnh, thay thế nêu việc bỏ ghi sổ và hạch toán hóa đơn thay thế (R10).
- **E23** Hóa đơn điều chỉnh ghi số dương nhưng không lớn hơn hóa đơn gốc → phần mềm nhắc mở hóa đơn kiểm tra là điều chỉnh tăng hay giảm.
- **E24** Tên người mua trên hóa đơn khác tên công ty → cảnh báo, đề nghị bên bán lập hóa đơn điều chỉnh. Địa chỉ khác chỉ báo mức Thông tin.
- **E25** Người bán chưa có trong danh mục nhà cung cấp mà đã xuất hóa đơn cho công ty → báo để bộ phận mua hàng xác nhận có giao dịch thật.
- **E26** Hai hóa đơn cùng người bán, cùng ngày, cùng số tiền → báo có thể lập trùng.
- **E27** Cổng thuế ghi hóa đơn "Bất hợp pháp" → cảnh báo mức Lỗi, đưa vào danh sách Loại khỏi khấu trừ.

## 5. Phân quyền

Quyền theo vai trò trong phần mềm kế toán và công ty được giao. Công ty đang chờ duyệt ở TIMORI ONE thì chỉ xem được, không quét hay ghi được gì.

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Với công ty được giao: đăng nhập cổng thuế, lưu / xóa mật khẩu, quét, dừng quét, rà soát người bán, nạp tệp, tải lại XML, tạo chứng từ nháp, tự định khoản, khớp mã hàng, đính kèm và xóa tệp mình đã đính kèm. Cấu hình hộp thư nhận hóa đơn (E19) | `ketoan` |
| Kế toán trưởng (KTTH, Kế toán trưởng nhóm) | Như Kế toán viên; xóa được tệp kèm của người khác | `ktt` |
| Chỉ xem (CFO, Chủ tịch, Kiểm soát nội bộ) | Xem danh sách hóa đơn, cảnh báo, bảng kê, phân tích; tải XML, gói hồ sơ. Không đăng nhập cổng thuế, không quét | `viewer` |
| Quản trị hệ thống | Như Kế toán trưởng với mọi công ty | `admin` |
| Hành chính nhân sự | Không vào được chức năng này | `hcns` |
| Người không được giao công ty | Không xem được hóa đơn của công ty đó | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Cổng thuế | Trang hóa đơn điện tử của Cục Thuế, nơi phần mềm đăng nhập thay kế toán để tra hóa đơn | `hoadondientu.gdt.gov.vn` |
| Captcha | Mã chữ trong ảnh mà cổng thuế yêu cầu người dùng gõ lại khi đăng nhập | `captcha` |
| XML gốc | Tệp dữ liệu gốc của hóa đơn điện tử, có chữ ký số của người bán | `einv_file` |
| Hóa đơn máy tính tiền | Hóa đơn khởi tạo từ máy tính tiền, tra riêng trên cổng thuế và cần thêm captcha | `sco-query` |
| Cấp mã | Cơ quan thuế xác nhận và gắn mã cho hóa đơn; hóa đơn có mã chỉ có giá trị khi đã được cấp mã | `ttxly` |
| Rà soát người bán | Tra tình trạng mã số thuế của người bán trên cổng thuế (đang hoạt động, tạm ngừng, không hoạt động tại địa chỉ đăng ký…) | `einv_seller` |
| Chưa hạch toán | Hóa đơn còn giá trị trên cổng thuế nhưng chưa có chứng từ nào trên sổ | – |
| Kỳ đã quét | Khoảng ngày có lượt quét hoàn tất | `covered()` |
| Tự định khoản | Phần mềm điền sẵn tài khoản cho chứng từ nháp theo cách công ty đã ghi sổ trước đây | `makeSuggest()` |
| Khóa mã hóa của máy chủ | Khóa bí mật đặt ở cấu hình máy chủ, dùng để mã hóa mật khẩu đã lưu | `TAX_VAULT_KEY` |
| Mật khẩu ứng dụng | Mật khẩu riêng do Gmail cấp cho phần mềm đọc thư, khác mật khẩu đăng nhập hộp thư | – |
| KTTH | Kế toán phụ trách công ty | `ktt` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ kế toán | Nhận chứng từ nháp tạo từ hóa đơn; kế toán xem lại và ghi sổ. Chứng từ đã ghi sổ là căn cứ để đối chiếu với hóa đơn trên cổng thuế |
| Tờ khai thuế | Lấy số thuế không đủ điều kiện khấu trừ gợi ý từ nghiệp vụ này; ngược lại, nghiệp vụ này đọc tờ khai 01/GTGT đã lưu để đối chiếu và để nhắc khai bổ sung |
| Kiểm soát chéo hóa đơn đầu vào | Dùng hóa đơn và tình trạng người bán do nghiệp vụ này quét về để đối chiếu với hợp đồng, ngân hàng, nội bộ Group, so giá |
| Đẩy hóa đơn nháp sang EasyInvoice | Hóa đơn bán ra đã phát hành qua EasyInvoice sẽ xuất hiện lại ở đây khi quét chiều bán ra |
| Danh mục đối tượng, vật tư hàng hóa, kho | Cung cấp nhà cung cấp, mã hàng, tài khoản kho để tạo chứng từ; nhận đối tượng và mã hàng phần mềm tự tạo từ hóa đơn |
| Kiểm tra số liệu | Hiển thị các cảnh báo của nghiệp vụ này cùng các cảnh báo khác của sổ sách |
| Kiểm tra kế toán hằng tuần (TIMORI ONE) | Nhận bản tóm tắt tình hình quét, hóa đơn chưa hạch toán, hóa đơn đã hủy vẫn hạch toán và người bán bất thường của từng công ty |
