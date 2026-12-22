# Kiểm soát chéo hóa đơn đầu vào `KSCHEO`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** mã nguồn `Timori-ke-toan-app/einvcross.mjs`; phía TIMORI ONE: `Timori-Quan-tri-tai-chinh/app/services/invrisk.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Phần mềm kế toán lấy hóa đơn đầu vào đã quét từ cổng thuế đối chiếu với bốn nguồn khác: hợp đồng mua, chứng từ trả tiền, hóa đơn của các công ty khác trong Group, và giá mua cùng mặt hàng ở các nhà cung cấp khác. Kế toán và lãnh đạo xem các chỗ lệch theo kỳ để xử lý trước khi kê khai, thanh toán. Ngoài ra, khi người duyệt chi trên TIMORI ONE mở một chứng từ Thanh toán đối tác, TIMORI ONE hỏi phần mềm kế toán về rủi ro của người bán, hóa đơn và hợp đồng; cảnh báo đỏ buộc người duyệt ghi lý do nếu vẫn duyệt.

**Yêu cầu kỹ thuật:** Chỉ có số liệu khi công ty đã quét hóa đơn từ cổng thuế. Khi duyệt chi, TIMORI ONE chờ phần mềm kế toán trả lời tối đa 12 giây (10 giây với danh sách "Việc chờ tôi duyệt") và giữ kết quả 5 phút. Mỗi lần hỏi tối đa 30 chứng từ; danh sách chờ duyệt hỏi tối đa 60 chứng từ.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán chọn công ty, kỳ, mở Kiểm soát chéo"] --> B["Kế toán xem bốn bảng: hợp đồng, ngân hàng, nội bộ Group, so giá"]
    B --> C["Kế toán xử lý: gắn hợp đồng, sửa chứng từ trả tiền, hạch toán bên còn thiếu"]
    C --> Z(["Kết thúc"])
    subgraph T1["TIMORI ONE · Thanh toán đối tác"]
        D{"Người duyệt chi xem cảnh báo hóa đơn, người bán"}
        D -- "Trả lại" --> E["Người lập sửa chứng từ"]
    end
    D -- "Duyệt (cảnh báo đỏ thì ghi lý do)" --> Z
```

Ở phần mềm kế toán, kế toán chọn kỳ và xem lần lượt bốn bảng đối chiếu; các lỗi chính cũng hiện ở Kiểm tra số liệu và bảng Kiểm tra kế toán của Chủ tịch. Kế toán xử lý ngay trên sổ: gắn chứng từ vào hợp đồng, sửa chứng từ trả tiền, nhắc công ty kia trong Group hạch toán cùng kỳ.

Ở TIMORI ONE, mỗi khi một chứng từ Thanh toán đối tác ở trạng thái nháp hoặc đang chờ duyệt được mở, và mỗi khi được bấm duyệt, TIMORI ONE gửi tên đối tác, mã số thuế, số hóa đơn, số tiền, hợp đồng và hình thức chi sang phần mềm kế toán. Kết quả hiện thành khối cảnh báo trên chứng từ và thành dấu mức cảnh báo trong "Việc chờ tôi duyệt".

**Chặn khi duyệt chi** – cách TIMORI ONE dùng kết quả kiểm tra:

| Kết quả | Bước duyệt | TIMORI ONE xử lý | Mã |
|---|---|---|---|
| Có cảnh báo mức Lỗi | Mọi bước duyệt trừ Ngân quỹ xác nhận đã chi | Muốn duyệt phải ghi lý do vẫn chi, ít nhất 10 ký tự; lý do được ghi vào nhật ký chứng từ | `guard_approve()` |
| Có cảnh báo mức Lỗi | Ngân quỹ xác nhận đã chi | Không chặn, vì tiền đã ra khỏi tài khoản | `step == 'pay'` |
| Chỉ có Cảnh báo, Thông tin | Mọi bước | Hiện cảnh báo, không chặn | – |
| Phần mềm kế toán không trả lời | Mọi bước | Không chặn; màn hình ghi "chưa kiểm tra được" | `unavailable` |

- Chỉ áp dụng cho chứng từ Thanh toán đối tác có tên đối tác hoặc mã số thuế, và khi TIMORI ONE đã cấu hình kết nối với phần mềm kế toán.

## 2. Sơ đồ trạng thái

Nghiệp vụ này không lưu trạng thái riêng: mỗi lần xem, phần mềm tính lại từ hóa đơn đã quét, sổ sách và hợp đồng. Mỗi dòng đối chiếu mang một mức cảnh báo:

| Mức | Ý nghĩa | Mã |
|---|---|---|
| Lỗi | Sai phải sửa trước khi kê khai hoặc chi tiền; trên TIMORI ONE buộc ghi lý do nếu vẫn duyệt | `Lỗi` |
| Cảnh báo | Cần kiểm tra hoặc bổ sung hồ sơ | `Cảnh báo` |
| Thông tin | Để biết, chưa chắc là sai | `Thông tin` |

Trên bảng ngân hàng, mỗi hóa đơn từ 5 triệu đồng mang một tình trạng thanh toán:

| Tình trạng | Ý nghĩa | Mã |
|---|---|---|
| Trả tiền mặt | Có phần trả bằng tiền mặt; thuế GTGT không được khấu trừ | `cash` |
| Bù trừ, khác | Có phần trả bằng bù trừ công nợ hoặc tài khoản không phải tiền | `other` |
| Qua ngân hàng, chưa khớp sao kê | Trả qua ngân hàng nhưng chứng từ chưa được khớp sao kê ở TIMORI ONE | `bank` |
| Qua ngân hàng, đã khớp sao kê | Đủ chứng cứ thanh toán không dùng tiền mặt | `bank_matched` |
| Chưa thanh toán | Đã ghi sổ nhưng chưa có khoản trả nào bù | `unpaid` |
| Chưa hạch toán | Hóa đơn chưa có chứng từ đã ghi sổ | `unbooked` |

## 3. Input & Output

**Input** – thông tin người dùng chọn khi xem:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty được giao | `company` |
| Kỳ | Có | Từ ngày đến ngày | `from` · `to` |
| Bảng | Không | Hợp đồng (mặc định), Ngân hàng, Nội bộ Group, So giá | `view` |

**Input từ TIMORI ONE** – thông tin TIMORI ONE gửi khi duyệt chi:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Mã công ty bên TIMORI ONE, phải khớp một công ty của phần mềm kế toán | `company` |
| Đối tác | Khi không có mã số thuế | Tên người nhận tiền trên chứng từ | `partner` |
| Mã số thuế | Không | Lấy từ danh mục đối tác của TIMORI ONE theo tên đối tác | `tax_code` |
| Số hóa đơn | Không | Nhiều số cách nhau bằng dấu phẩy, chấm phẩy hoặc xuống dòng; tối đa 20 số | `invoice_no` |
| Số tiền | Có | Số tiền đề nghị chi | `amount` |
| Hợp đồng | Không | Hợp đồng gắn với chứng từ ở TIMORI ONE | `contract_ref` |
| Chi tiền mặt | Không | Đúng khi tài khoản chi là quỹ tiền mặt | `cash` |

**Theo bảng** – nội dung và ngưỡng của từng bảng đối chiếu:

| | Hợp đồng | Ngân hàng | Nội bộ Group | So giá |
|---|---|---|---|---|
| Mã | `contracts` | `bank` | `interco` | `prices` |
| Đối chiếu | Hóa đơn – hợp đồng mua – thanh toán | Hóa đơn từ 5 triệu – chứng từ trả tiền | Hóa đơn bán ra của công ty này – hóa đơn mua vào của công ty kia, và ngược lại | Đơn giá cùng mặt hàng giữa các nhà cung cấp |
| Ngưỡng | Mua từ 50 triệu đồng trong kỳ của một nhà cung cấp mà không có hợp đồng | Hóa đơn từ 5 triệu đồng | – | Chênh đơn giá từ 10% |
| Mức Lỗi | Hóa đơn hoặc thanh toán vượt giá trị hợp đồng (gồm phụ lục và thuế) | Có phần trả tiền mặt | Hai bên lệch số tiền, lệch trạng thái, một bên đã quét mà không thấy, hóa đơn đã hủy còn hạch toán | – |
| Mức Cảnh báo | Hóa đơn chưa gắn hợp đồng; mua từ 50 triệu không có hợp đồng | – | Mới hạch toán ở một bên hoặc chưa bên nào hạch toán | – |
| Mức Thông tin | – | Trả bù trừ; trả qua ngân hàng chưa khớp sao kê | Bên kia chưa quét kỳ này | Mặt hàng chênh giá và số tiền có thể tiết kiệm |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Bốn bảng đối chiếu | Khi xem | Thẻ Kiểm soát chéo trong Quét hóa đơn cổng thuế | `/api/einvoice/cross` |
| Cảnh báo tổng hợp | Khi xem Kiểm tra số liệu | Kiểm tra số liệu và bảng Kiểm tra kế toán của Chủ tịch; tối đa 10 dòng mỗi loại lỗi nội bộ và mua không hợp đồng | `checks()` |
| Kết quả rủi ro một đề nghị chi | Khi TIMORI ONE hỏi | Khối cảnh báo trên chứng từ Thanh toán đối tác; mức cao nhất, tình trạng người bán, hóa đơn tìm thấy, số liệu hợp đồng | `risk()` · `/api/fin/invoice-risk` |
| Dòng hàng hóa của hóa đơn | Lần đầu xem bảng So giá hoặc Nhập kho từ hóa đơn | Đọc từ XML gốc, bỏ dòng khuyến mại, chiết khấu, ghi chú; tối đa 3.000 hóa đơn mỗi lần | `einv_line` |
| Ghi nhật ký lý do vẫn duyệt | Khi người duyệt chi duyệt chứng từ có cảnh báo đỏ | Nhật ký chứng từ trên TIMORI ONE | `guard_approve()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ hóa đơn còn giá trị (không bị thay thế, không bị hủy, đã được cấp mã) mới được đưa vào đối chiếu.
- **R2** Giá trị hợp đồng để so sánh gồm giá trị ký, các phụ lục đến cuối kỳ và thuế GTGT theo thuế suất của hợp đồng.
- **R3** Số đã có hóa đơn của hợp đồng chỉ tính hóa đơn mua vào trên chứng từ đã ghi sổ có gắn hợp đồng; số đã thanh toán chỉ tính tiền trả qua quỹ hoặc ngân hàng.
- **R4** Tiền đã trả cho một nhà cung cấp được trừ dần vào hóa đơn của nhà cung cấp đó theo thứ tự ngày (hóa đơn cũ trả trước) để xác định từng hóa đơn được trả bằng kênh nào.
- **R5** Hóa đơn từ 5 triệu đồng có phần trả tiền mặt thì thuế GTGT của hóa đơn đó không được khấu trừ (Luật 48/2024/QH15).
- **R6** Chứng từ ngân hàng chỉ được coi là đã khớp sao kê khi TIMORI ONE báo đã khớp ở Đối chiếu sao kê.
- **R7** Hóa đơn nội bộ là hóa đơn có mã số thuế bên kia thuộc một công ty trong Group; hai bên phải trùng số, số tiền, trạng thái và cùng đã hạch toán.
- **R8** Một bên báo "không thấy hóa đơn" chỉ là Lỗi khi bên đó đã quét cổng thuế kỳ có hóa đơn; chưa quét thì chỉ báo Thông tin.
- **R9** Mặt hàng được coi là giống nhau khi tên hàng và đơn vị tính trùng nhau sau khi bỏ dấu, bỏ ký tự đặc biệt; chỉ so khi mặt hàng được mua của từ hai nhà cung cấp trở lên.
- **R10** Khi duyệt chi, tình trạng người bán đã tra quá 7 ngày thì phần mềm tra lại cổng thuế; cổng không trả lời thì dùng kết quả cũ.
- **R11** Số hóa đơn trên đề nghị chi được so theo phần số ở cuối mỗi số đã ghi, bỏ số 0 ở đầu.
- **R12** Cảnh báo "Số tiền chi lớn hơn hóa đơn" chỉ đưa ra khi mọi số hóa đơn ghi trên đề nghị đều tìm thấy và còn giá trị.
- **R13** Chi thêm làm tổng đã thanh toán vượt giá trị hợp đồng là Lỗi; vượt số đã có hóa đơn nhưng chưa vượt giá trị hợp đồng chỉ là Thông tin (trả trước).
- **R14** Mọi lần hỏi rủi ro từ TIMORI ONE phải kèm khóa kết nối giữa hai phần mềm.

**Edge case**

*Ở phần mềm kế toán*

- **E1** Công ty chưa quét hóa đơn kỳ đang xem → các bảng không có cảnh báo; Kiểm tra số liệu không thêm dòng nào từ nghiệp vụ này.
- **E2** Công ty chưa khai mã số thuế → bảng Nội bộ Group báo cần khai mã số thuế.
- **E3** Hóa đơn chưa có XML gốc → không có dòng hàng nên không vào bảng So giá; bảng báo chưa có dữ liệu dòng hàng.
- **E4** Hai mặt hàng giống nhau nhưng tên ghi khác nhau trên hóa đơn → không được so (R9).
- **E5** Bảng Nội bộ Group cho xem hóa đơn của công ty kia → chỉ người được giao công ty kia mới thấy chứng từ của họ. ⚠ Hiện người chỉ được giao công ty này vẫn thấy số chứng từ và tình trạng hạch toán của công ty kia trên các hóa đơn nội bộ.

*Khi TIMORI ONE hỏi lúc duyệt chi*

- **E6** Đối tác chưa có mã số thuế → báo Thông tin "chưa tra được tình trạng người bán và hóa đơn".
- **E7** Số hóa đơn không tìm thấy trong hóa đơn đã quét → Cảnh báo nếu công ty đã từng quét hóa đơn mua vào; chưa quét thì không báo.
- **E8** Hóa đơn ghi trên đề nghị đã bị hủy, bị thay thế, chưa được cấp mã hoặc bị cổng thuế ghi "Bất hợp pháp" → Lỗi, người duyệt phải ghi lý do nếu vẫn duyệt.
- **E9** Chi tiền mặt từ 5 triệu cho nhà cung cấp có hóa đơn → Cảnh báo, gợi ý chuyển khoản.
- **E10** Chi từ 50 triệu đồng cho đối tác không có hợp đồng mua nào và đề nghị không gắn hợp đồng → Cảnh báo.
- **E11** Danh mục đối tác của TIMORI ONE có hai đối tác trùng tên → phải lấy đúng mã số thuế của người nhận tiền. ⚠ Hiện TIMORI ONE lấy mã số thuế theo tên (không phân biệt hoa thường) và dùng bản ghi đầu tiên tìm được.
- **E12** Người bán cần tra lại mà cổng thuế chậm → TIMORI ONE vẫn phải có kết quả kiểm tra hóa đơn, hợp đồng. ⚠ Hiện phần mềm kế toán có thể chờ cổng thuế lâu hơn 12 giây, khi đó TIMORI ONE ghi "chưa kiểm tra được" và bỏ qua cả phần kiểm tra hóa đơn, hợp đồng; việc duyệt không bị chặn.
- **E13** Phần mềm kế toán bản cũ chưa có chức năng này → TIMORI ONE ghi "cần bản 0.22 trở lên", không chặn.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên, Kế toán trưởng, Chỉ xem, Quản trị hệ thống | Xem bốn bảng đối chiếu của công ty được giao (Quản trị: mọi công ty). Nghiệp vụ không có thao tác ghi | `ketoan` · `ktt` · `viewer` · `admin` |
| Hành chính nhân sự | Không vào được | `hcns` |
| TIMORI ONE (máy với máy) | Hỏi rủi ro của đề nghị chi bằng khóa kết nối, không cần tài khoản người dùng | `X-Integration-Key` |
| Người duyệt chi Thanh toán đối tác (TIMORI ONE) | Xem cảnh báo; vẫn duyệt được khi có cảnh báo đỏ nếu ghi lý do; hoặc trả lại | – |
| Ngân quỹ (TIMORI ONE) | Xác nhận đã chi không bị chặn bởi cảnh báo | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Cảnh báo đỏ | Cảnh báo mức Lỗi | `level == 'Lỗi'` |
| Khớp ba chiều | So hóa đơn, hợp đồng và thanh toán của cùng một giao dịch mua | `contracts()` |
| Thanh toán không dùng tiền mặt | Trả qua ngân hàng; điều kiện để khấu trừ thuế GTGT với hóa đơn từ 5 triệu đồng | `CASH_LIMIT` |
| Khớp sao kê | Chứng từ trả tiền đã được ghép với một dòng trên sao kê ngân hàng ở TIMORI ONE | `fin_bank.matched` |
| Hóa đơn nội bộ | Hóa đơn giữa hai công ty cùng trong Group | `interco()` |
| Khóa kết nối | Khóa bí mật chung giữa TIMORI ONE và phần mềm kế toán để hai phần mềm gọi nhau | `INTEGRATION_KEY` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Quét hóa đơn điện tử | Cung cấp hóa đơn đầu vào, XML gốc và tình trạng người bán để đối chiếu |
| Hợp đồng (phần mềm kế toán) | Cung cấp hợp đồng mua, phụ lục, chứng từ gắn hợp đồng để khớp ba chiều |
| Chứng từ kế toán | Cung cấp chứng từ đã ghi sổ: hóa đơn đã hạch toán, khoản trả nhà cung cấp theo kênh tiền mặt, ngân hàng, bù trừ |
| Đối chiếu sao kê ngân hàng (TIMORI ONE) | Báo chứng từ ngân hàng đã khớp sao kê, làm chứng cứ thanh toán không dùng tiền mặt |
| Chứng từ thu chi – Thanh toán đối tác (TIMORI ONE) | Hỏi rủi ro ở bước duyệt chi; buộc ghi lý do khi vẫn duyệt chứng từ có cảnh báo đỏ |
| Việc chờ tôi duyệt (TIMORI ONE) | Hiện dấu mức cảnh báo cạnh từng chứng từ Thanh toán đối tác đang chờ |
| Kiểm tra số liệu, Kiểm tra kế toán hằng tuần (TIMORI ONE) | Hiển thị các lỗi, cảnh báo của nghiệp vụ này |
