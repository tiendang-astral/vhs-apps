# Kiểm soát chéo hóa đơn đầu vào `KSCHEO`

> **Căn cứ:** mã nguồn `Timori-ke-toan-app/einvcross.mjs`; phía TIMORI ONE: `Timori-Quan-tri-tai-chinh/app/services/invrisk.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Phần mềm kế toán lấy hóa đơn đầu vào đã quét từ cổng thuế đối chiếu với bốn nguồn khác: hợp đồng mua, chứng từ trả tiền, hóa đơn của các công ty khác trong Group, và giá mua cùng mặt hàng ở các nhà cung cấp khác. Kế toán và lãnh đạo xem các chỗ lệch theo kỳ để xử lý trước khi kê khai, thanh toán. Ngoài ra, khi người duyệt chi trên TIMORI ONE mở một chứng từ Thanh toán đối tác, TIMORI ONE hỏi phần mềm kế toán về rủi ro của người bán, hóa đơn và hợp đồng; cảnh báo đỏ buộc người duyệt ghi lý do nếu vẫn duyệt.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán chọn công ty, kỳ, mở Kiểm soát chéo"] --> B["Kế toán xem bốn bảng: hợp đồng, ngân hàng, nội bộ Group, so giá"]
    B --> C["Kế toán xử lý: gắn hợp đồng, sửa chứng từ trả tiền, hạch toán bên còn thiếu"]
    C --> Z(["Kết thúc"])
    subgraph T1["TIMORI ONE · Thanh toán đối tác"]
        P["Người lập lập chứng từ, gửi duyệt"] --> D{"Người duyệt chi xem cảnh báo hóa đơn, người bán"}
        D -- "Trả lại" --> P
    end
    D -- "Duyệt" --> Z
```

## 2. Sơ đồ trạng thái

**Ghi chú**

- Nghiệp vụ không lưu trạng thái riêng: mỗi lần xem, phần mềm tính lại từ hóa đơn đã quét, sổ sách và hợp đồng.
- Mỗi dòng đối chiếu mang một mức cảnh báo. Trên bảng Ngân hàng, mỗi hóa đơn từ 5 triệu đồng mang thêm một tình trạng thanh toán.

**Mức cảnh báo**

| Mức | Ý nghĩa | Mã |
|---|---|---|
| Lỗi | Sai phải sửa trước khi kê khai hoặc chi tiền; trên TIMORI ONE buộc ghi lý do nếu vẫn duyệt | `Lỗi` |
| Cảnh báo | Cần kiểm tra hoặc bổ sung hồ sơ | `Cảnh báo` |
| Thông tin | Để biết, chưa chắc là sai | `Thông tin` |

**Tình trạng thanh toán**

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
| Kết quả rủi ro một đề nghị chi | Khi TIMORI ONE hỏi | Khối cảnh báo trên chứng từ Thanh toán đối tác: mức cao nhất, tình trạng người bán, hóa đơn tìm thấy, số liệu hợp đồng. Dấu mức cảnh báo cạnh từng chứng từ trong Việc chờ tôi duyệt | `risk()` · `/api/fin/invoice-risk` |
| Dòng hàng hóa của hóa đơn | Lần đầu xem bảng So giá hoặc Nhập kho từ hóa đơn | Đọc từ XML gốc, bỏ dòng khuyến mại, chiết khấu, ghi chú; tối đa 3.000 hóa đơn mỗi lần | `einv_line` |
| Ghi nhật ký lý do vẫn duyệt | Khi người duyệt chi duyệt chứng từ có cảnh báo đỏ | Nhật ký chứng từ trên TIMORI ONE | `guard_approve()` |

## 4. Quy tắc & Edge case

**Quy tắc**

*Đối chiếu ở phần mềm kế toán*

- **R1** Chỉ hóa đơn còn giá trị (không bị thay thế, không bị hủy, đã được cấp mã) mới được đưa vào đối chiếu.
- **R2** Bảng Hợp đồng khớp ba chiều: hóa đơn, hợp đồng và thanh toán của cùng một giao dịch mua.
  - Giá trị hợp đồng gồm giá trị ký, các phụ lục đến cuối kỳ và thuế GTGT theo thuế suất của hợp đồng.
  - Số đã có hóa đơn chỉ tính hóa đơn mua vào trên chứng từ đã ghi sổ có gắn hợp đồng.
  - Số đã thanh toán chỉ tính tiền trả qua quỹ hoặc ngân hàng.
- **R3** Tiền đã trả cho một nhà cung cấp được trừ dần vào hóa đơn của nhà cung cấp đó theo thứ tự ngày (hóa đơn cũ trả trước), để biết từng hóa đơn được trả bằng kênh nào.
- **R4** Hóa đơn từ 5 triệu đồng có phần trả tiền mặt thì thuế GTGT của hóa đơn đó không được khấu trừ (Luật 48/2024/QH15). Muốn khấu trừ phải thanh toán không dùng tiền mặt, tức trả qua ngân hàng.
- **R5** Chứng từ ngân hàng chỉ được coi là đã khớp sao kê khi TIMORI ONE báo chứng từ đó đã được ghép với một dòng sao kê ở Đối chiếu sao kê.
- **R6** Hóa đơn nội bộ là hóa đơn có mã số thuế bên kia thuộc một công ty trong Group. Hai bên phải trùng số, số tiền, trạng thái và cùng đã hạch toán.
- **R7** Một bên báo "không thấy hóa đơn" chỉ là Lỗi khi bên đó đã quét cổng thuế kỳ có hóa đơn; chưa quét thì chỉ báo Thông tin.
- **R8** Mặt hàng được coi là giống nhau khi tên hàng và đơn vị tính trùng nhau sau khi bỏ dấu, bỏ ký tự đặc biệt. Cùng mặt hàng mà tên ghi khác nhau thì không được so. Chỉ so khi mặt hàng được mua của từ hai nhà cung cấp trở lên.

*Khi duyệt chi trên TIMORI ONE*

- **R9** TIMORI ONE hỏi phần mềm kế toán mỗi khi chứng từ Thanh toán đối tác ở trạng thái nháp hoặc đang chờ duyệt được mở, và mỗi khi được bấm duyệt.
  - Chỉ hỏi với chứng từ có tên đối tác hoặc mã số thuế, và khi hai phần mềm đã được kết nối.
  - Mỗi lần hỏi phải kèm khóa kết nối, là khóa bí mật chung của hai phần mềm.
  - TIMORI ONE chờ trả lời tối đa 12 giây (10 giây với danh sách Việc chờ tôi duyệt) và giữ kết quả 5 phút.
  - Mỗi lần hỏi tối đa 30 chứng từ; danh sách Việc chờ tôi duyệt hỏi tối đa 60 chứng từ.
- **R10** Cảnh báo đỏ là cảnh báo mức Lỗi. TIMORI ONE dùng kết quả như sau:

  | Kết quả | Bước duyệt | Xử lý |
  |---|---|---|
  | Có cảnh báo đỏ | Mọi bước trừ Ngân quỹ xác nhận đã chi | Muốn duyệt phải ghi lý do vẫn chi, ít nhất 10 ký tự |
  | Có cảnh báo đỏ | Ngân quỹ xác nhận đã chi | Không chặn, vì tiền đã ra khỏi tài khoản |
  | Chỉ có Cảnh báo, Thông tin | Mọi bước | Hiện cảnh báo, không chặn |
  | Phần mềm kế toán không trả lời | Mọi bước | Không chặn; màn hình ghi "chưa kiểm tra được" |

- **R11** Tình trạng người bán đã tra quá 7 ngày thì phần mềm tra lại cổng thuế; cổng không trả lời thì dùng kết quả cũ.
- **R12** Số hóa đơn trên đề nghị chi được so theo phần số ở cuối mỗi số đã ghi, bỏ số 0 ở đầu.
- **R13** Cảnh báo "Số tiền chi lớn hơn hóa đơn" chỉ đưa ra khi mọi số hóa đơn ghi trên đề nghị đều tìm thấy và còn giá trị.
- **R14** Chi thêm làm tổng đã thanh toán vượt giá trị hợp đồng là Lỗi. Vượt số đã có hóa đơn nhưng chưa vượt giá trị hợp đồng chỉ là Thông tin (trả trước).

**Edge case**

*Ở phần mềm kế toán*

- **E1** Công ty chưa quét hóa đơn kỳ đang xem → các bảng không có cảnh báo; Kiểm tra số liệu không thêm dòng nào từ nghiệp vụ này.
- **E2** Công ty chưa khai mã số thuế → bảng Nội bộ Group báo cần khai mã số thuế.
- **E3** Hóa đơn chưa có XML gốc → không có dòng hàng nên không vào bảng So giá; bảng báo chưa có dữ liệu dòng hàng.
- **E4** Bảng Nội bộ Group cho xem hóa đơn của công ty kia → chỉ người được giao công ty kia mới thấy chứng từ của họ. ⚠ Hiện người chỉ được giao công ty này vẫn thấy số chứng từ và tình trạng hạch toán của công ty kia.

*Khi TIMORI ONE hỏi lúc duyệt chi*

- **E5** Đối tác chưa có mã số thuế → báo Thông tin "chưa tra được tình trạng người bán và hóa đơn".
- **E6** Số hóa đơn không tìm thấy trong hóa đơn đã quét → Cảnh báo nếu công ty đã từng quét hóa đơn mua vào; chưa quét thì không báo.
- **E7** Hóa đơn ghi trên đề nghị đã bị hủy, bị thay thế, chưa được cấp mã hoặc bị cổng thuế ghi "Bất hợp pháp" → Lỗi.
- **E8** Chi tiền mặt từ 5 triệu cho nhà cung cấp có hóa đơn → Cảnh báo, gợi ý chuyển khoản.
- **E9** Chi từ 50 triệu đồng cho đối tác không có hợp đồng mua nào và đề nghị không gắn hợp đồng → Cảnh báo.
- **E10** Danh mục đối tác của TIMORI ONE có hai đối tác trùng tên → phải lấy đúng mã số thuế của người nhận tiền. ⚠ Hiện TIMORI ONE lấy mã số thuế theo tên (không phân biệt hoa thường) và dùng đối tác đầu tiên tìm được.
- **E11** Người bán cần tra lại mà cổng thuế chậm → TIMORI ONE vẫn phải có kết quả kiểm tra hóa đơn, hợp đồng. ⚠ Hiện phần mềm kế toán có thể chờ cổng thuế quá 12 giây; khi đó TIMORI ONE ghi "chưa kiểm tra được", bỏ qua cả phần hóa đơn, hợp đồng và không chặn duyệt.
- **E12** Phần mềm kế toán bản cũ chưa có chức năng này → TIMORI ONE ghi "cần bản 0.22 trở lên", không chặn.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên, Kế toán trưởng, Chỉ xem, Quản trị hệ thống | Xem bốn bảng đối chiếu của công ty được giao (Quản trị: mọi công ty). Nghiệp vụ không có thao tác ghi | `ketoan` · `ktt` · `viewer` · `admin` |
| Hành chính nhân sự | Không vào được | `hcns` |
| TIMORI ONE (máy với máy) | Hỏi rủi ro của đề nghị chi bằng khóa kết nối, không cần tài khoản người dùng | `X-Integration-Key` |
| Người duyệt chi Thanh toán đối tác (TIMORI ONE) | Xem cảnh báo; vẫn duyệt được khi có cảnh báo đỏ nếu ghi lý do; hoặc trả lại | – |
| Ngân quỹ (TIMORI ONE) | Xác nhận đã chi không bị chặn bởi cảnh báo | – |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** (phần mềm Kế toán) | |
| └ Quét hóa đơn cổng thuế › tab Kiểm soát chéo | Xem Hợp đồng – hóa đơn – thanh toán, Chứng từ ngân hàng (HĐ từ 5 triệu), Hóa đơn nội bộ Group, So giá nhà cung cấp |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán xem và xử lý đối chiếu | Kế toán viên (phần mềm Kế toán) | Được giao công ty VHS ở phần mềm Kế toán | test.ketoan |
| Kế toán trưởng xem đối chiếu | Kế toán trưởng (phần mềm Kế toán) | Được giao công ty | test.ktth |
| Lãnh đạo chỉ xem | Chỉ xem (phần mềm Kế toán) | Được giao công ty | test.cfo (test.chutich, test.ksnb cùng quyền) |
| Người không được vào | Hành chính nhân sự (phần mềm Kế toán) | – | test.hcns |
| Người lập chứng từ Thanh toán đối tác | Kế toán viên (TIMORI ONE) | Có quyền lập Thanh toán đối tác; được giao công ty VHS | test.ketoan |
| Người duyệt chi bước KTTH kiểm tra | KTTH – Phụ trách kế toán | Phụ trách công ty VHS | test.ktth |
| Các bước duyệt sau | Kế toán trưởng nhóm, CFO, Giám đốc nhóm; trên ngưỡng N thêm KSNB và Chủ tịch | Theo tuyến duyệt của Chứng từ thu chi | test.kttruong, test.cfo, test.giamdoc; test.ksnb, test.chutich |
| Ngân quỹ xác nhận đã chi | Ngân quỹ – Thanh toán | Không bị chặn bởi cảnh báo đỏ | test.nganquy |

**Chuẩn bị:** làm xong kịch bản thử nhanh của [Quét hóa đơn điện tử](QUETHD-quet-hoa-don-dien-tu.md) (cổng thuế giả lập, đã quét tháng 10/2026 của VHS). Kết nối giữa TIMORI ONE và phần mềm Kế toán ở local đã được cấu hình sẵn.

**Kịch bản thử nhanh:**

1. Đăng nhập phần mềm Kế toán bằng test.ketoan, chọn VHS, kỳ 01/10/2026 – 31/10/2026, vào Quét hóa đơn cổng thuế › tab Kiểm soát chéo › So giá nhà cung cấp. Mong đợi: mặt hàng "Pallet nhựa 1200x1000" hiện chênh giá giữa Công ty TNHH Thiết bị Kho vận Một (500.000 đ) và Công ty CP Vật tư Hai (800.000 đ).
2. Chuyển sang Chứng từ ngân hàng (HĐ từ 5 triệu). Mong đợi: các hóa đơn từ 5 triệu chưa ghi sổ hiện tình trạng Chưa hạch toán.
3. Đăng nhập test.cfo: xem được bốn bảng, không có thao tác ghi. Đăng nhập test.hcns: không vào được.
4. Đăng nhập TIMORI ONE bằng test.ketoan, vào Nghiệp vụ › Thanh toán đối tác, lập chứng từ cho VHS: chọn một đối tác có sẵn trong danh sách, số tiền 60.000.000 đ, không gắn hợp đồng, rồi gửi duyệt. Mong đợi: khối cảnh báo trên chứng từ báo "Đối tác chưa có mã số thuế" (Thông tin) và "Chi từ 50 triệu không có hợp đồng" (Cảnh báo).
5. Đăng nhập test.ktth, mở chứng từ từ Đề nghị › Việc chờ tôi duyệt. Mong đợi: thấy cùng khối cảnh báo; duyệt được mà không phải ghi lý do vì không có cảnh báo đỏ.

Chưa thử được cảnh báo đỏ (buộc ghi lý do) bằng dữ liệu local: cần một đối tác trong danh mục TIMORI ONE có mã số thuế 0103333333 – người bán của hóa đơn đã hủy số 33 trên cổng thuế giả lập – rồi lập Thanh toán đối tác ghi số hóa đơn 33. Hiện danh mục đối tác ở local chưa có đối tác nào khai mã số thuế.
