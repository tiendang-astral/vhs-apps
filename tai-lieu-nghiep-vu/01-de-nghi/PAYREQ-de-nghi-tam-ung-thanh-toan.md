# Đề nghị tạm ứng / thanh toán `PAYREQ`

> **Căn cứ:** Quy định Chủ tịch ngày 15/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/payreq.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Nhân viên lập đề nghị tạm ứng, tạm ứng lương, thanh toán hoặc quyết toán tạm ứng ngay trên phần mềm, thay cho giấy in xin chữ ký tay. Đề nghị được gửi qua các cấp duyệt theo người lập; khi duyệt xong, phần mềm tự lập phiếu chi để kế toán duyệt chi và Ngân quỹ chi tiền.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên lập, gửi"] --> B{"Duyệt theo tuyến"}
    A -. "Hủy" .-> X(["Đã hủy"])
    B -- "Trả lại" --> A
    B -- "Duyệt" --> D
    subgraph CT["Thu Chi / Quỹ TM / Thanh toán đối tác"]
        D{"Kế toán duyệt chi"} -- "Đồng ý" --> E["Ngân quỹ chi"]
    end
    D -- "Trả lại" --> A
    E --> F(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Người lập có cấp trên là Trưởng bộ phận | Trưởng bộ phận → Giám đốc khối | `head → dir` |
| Người lập có cấp trên là Giám đốc khối hoặc Chủ tịch, hoặc chưa được khai báo cấp trên | Giám đốc khối | `dir` |
| Người lập là Giám đốc khối | Chủ tịch | `chair` |
| Người lập là Chủ tịch | Không cần duyệt; gửi là duyệt xong | – |

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ Trưởng bộ phận" as head
    state "Chờ Giám đốc khối" as dir
    state "Đã duyệt" as approved
    state "Chưa lập được chứng từ" as error
    state "Bị trả lại" as returned
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> head: Gửi
    head --> dir: Duyệt
    dir --> approved: Duyệt, lập chứng từ chi
    dir --> error: Duyệt, lập chứng từ lỗi
    error --> approved: Kế toán lập lại
    dir --> returned: Trả lại
    approved --> returned: Kế toán trả lại
    returned --> head: Gửi lại
    draft --> cancelled: Hủy
    approved --> [*]
    cancelled --> [*]
```

**Ghi chú**

- Sơ đồ vẽ tuyến dài nhất. Tuyến khác thì gửi xong chuyển thẳng tới bước đầu của tuyến đó, kể cả Chờ Chủ tịch.
- Đề nghị do Chủ tịch lập: gửi là chuyển Đã duyệt (hoặc Chưa lập được chứng từ).
- Ở mọi bước chờ duyệt, người duyệt trả lại được.
- Người lập hủy được khi đề nghị ở Nháp, Bị trả lại hoặc đang chờ duyệt.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | Người lập đang soạn, chưa gửi đi | `draft` | `create` |
| Chờ Trưởng bộ phận | Đang chờ cấp trên trực tiếp xác nhận | `head` | `submit` |
| Chờ Giám đốc khối | Đang chờ Giám đốc khối của công ty duyệt | `dir` | `submit` · `approve` |
| Chờ Chủ tịch | Đang chờ Chủ tịch duyệt | `chair` | `submit` |
| Đã duyệt | Đã duyệt xong và phần mềm đã lập chứng từ chi. Từ đây, việc chi tiền được theo dõi trên chứng từ chi | `approved` | `approve` (bước cuối) · `submit` (Chủ tịch lập) · `retry` |
| Chưa lập được chứng từ | Đã duyệt xong nhưng phần mềm chưa lập được chứng từ chi (ví dụ công ty chưa có tài khoản chi); đang chờ kế toán lập lại | `error` | `approve` (bước cuối) · `submit` (Chủ tịch lập) |
| Bị trả lại | Người duyệt hoặc kế toán đã trả lại; người lập cần sửa rồi gửi lại | `returned` | `return` · `voucher_returned()` |
| Đã hủy | Người lập đã hủy đề nghị; không thể mở lại | `cancelled` | `cancel` |

## 3. Input & Output

**Input** – thông tin người lập nhập vào đề nghị:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Loại đề nghị | Có | Tạm ứng, Tạm ứng lương, Thanh toán hoặc Quyết toán tạm ứng (xem bảng Theo loại) | `kind` |
| Công ty | Có | Công ty người lập được giao, đang hoạt động và không bị tạm dừng | `company_id` |
| Ngày đề nghị | Không | Mặc định là ngày hôm nay | `req_date` |
| Hình thức chi | Không | Chuyển khoản (mặc định) hoặc Tiền mặt | `method` |
| Dòng chi tiết | Có, ít nhất 1 dòng | Mỗi dòng gồm nội dung (tối đa 300 ký tự) và số tiền lớn hơn 0. Số hóa đơn (tối đa 60 ký tự) và ngày có thể bỏ trống. Dòng để trống hoàn toàn sẽ bị bỏ qua | `lines[]` |
| Số tiền | – | Phần mềm tự cộng từ các dòng chi tiết | `amount` |
| Lý do | Có | Tối đa 1.000 ký tự | `reason` |
| Kế hoạch công tác / mua sắm | Không | Chỉ có ở loại Tạm ứng; tối đa 2.000 ký tự | `plan` |
| Người nhận tiền | Với loại Thanh toán | Tối đa 200 ký tự. Các loại khác tự lấy tên người lập | `payee` |
| Tài khoản nhận tiền | Không | Tối đa 200 ký tự. Hiện chỉ chức năng Thiết bị điền trường này | `payee_bank` |
| Hạn hoàn ứng | Với loại Tạm ứng | Ngày phải hoàn ứng; nếu bỏ trống, phần mềm gợi ý một ngày | `due_date` |
| Hạng mục | Không | Chỉ chọn được hạng mục còn đang dùng | `category_id` |
| Tài khoản thanh toán của công ty | Không | Chỉ kế toán hoặc Ngân quỹ chọn (xem Phân quyền). Tiền mặt dùng tài khoản quỹ, chuyển khoản dùng tài khoản ngân hàng. Không áp dụng cho Quyết toán | `pay_account_id` |
| Tệp đính kèm | Với Thanh toán và Quyết toán, khi gửi | Ảnh, PDF, Excel, Word, XML, ZIP hoặc TXT; mỗi tệp tối đa 10 MB | `doc_files` |

**Theo loại** – điểm khác nhau giữa bốn loại đề nghị:

| | Tạm ứng | Tạm ứng lương | Thanh toán | Quyết toán tạm ứng |
|---|---|---|---|---|
| Mã loại | `advance` | `salary` | `payment` | `settle` |
| Số đề nghị bắt đầu bằng | DNTU | DNTL | DNTT | QTTU |
| Mẫu in | 03-TT | 03-TT | 05-TT | 04-TT |
| Thông tin bắt buộc thêm | Hạn hoàn ứng | – | Người nhận tiền, tệp đính kèm | Tệp đính kèm |
| Kiểm tra khi gửi | – | Không vượt mức được tạm ứng (R4) | Người nhận không có hợp đồng mua đang hiệu lực (R6) | Người lập còn dư tạm ứng (R5) |
| Phải có trong danh mục của phần mềm kế toán *(khi bật đồng bộ)* | Người lập | Người lập | Người nhận tiền | Người lập |
| Chứng từ chi phần mềm tự lập | Chuyển khoản: phiếu Thu Chi "Tạm ứng NV (chuyển khoản)". Tiền mặt: phiếu Quỹ TM "Tạm ứng nhân viên" | Chuyển khoản: phiếu Thu Chi "Tạm ứng lương (chuyển khoản)". Tiền mặt: phiếu Quỹ TM "Tạm ứng lương". Chuyển thẳng Ngân quỹ duyệt chi | Phiếu Thanh toán đối tác cho người nhận, kèm số hóa đơn | Phiếu Quỹ TM "Quyết toán tạm ứng" bằng số nhỏ hơn giữa dư tạm ứng và số tiền quyết toán. Phần chi vượt được lập thêm một phiếu Thanh toán đối tác trả cho nhân viên |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Số đề nghị | Khi lập; cấp lại khi đổi loại hoặc công ty | Ghi trên đề nghị theo dạng [tiền tố]-[mã công ty]-[năm tháng]-[số thứ tự 4 chữ số] | `no` |
| Chứng từ chi | Khi bước duyệt cuối hoàn tất, khi Chủ tịch gửi, hoặc khi kế toán lập lại | Lập ở Thu Chi, Quỹ TM hoặc Thanh toán đối tác và đưa vào luồng duyệt chi | `vouchers` |
| Thông báo chờ duyệt | Khi gửi và mỗi khi chuyển sang bước duyệt tiếp theo | Người duyệt của bước tiếp theo | `_notify()` |
| Thông báo kết quả | Khi duyệt xong hoặc bị trả lại (kể cả kế toán trả lại) | Người lập | `_notify()` |
| Thông báo lỗi lập chứng từ | Khi đề nghị chuyển sang Chưa lập được chứng từ | Ngân quỹ và KTTH của công ty | `_fin_people()` |
| Bản in | Khi xem hoặc in đề nghị | Theo mẫu của loại đề nghị và chế độ kế toán của công ty tại thời điểm gửi; có số tiền bằng chữ và dấu duyệt của từng bước | `company_snap` |
| Lịch sử | Mỗi thao tác | Ghi lại ai làm, lúc nào và ghi chú | `log()` |
| Danh sách tạm ứng lương đã chi | Khi phần mềm kế toán yêu cầu theo tháng | Các đề nghị Tạm ứng lương đã duyệt có chứng từ chi đã ghi sổ trong tháng, để trừ vào bảng lương | `salary_advances_export()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Người lập không được tự duyệt hoặc tự trả lại đề nghị của mình.
- **R2** Chỉ người duyệt của bước hiện tại được duyệt hoặc trả lại.
  - Chủ tịch được duyệt thay ở bước Giám đốc khối. Giám đốc khối là giám đốc phụ trách công ty (màn hình phân quyền ghi "Giám đốc nhóm").
  - Công ty không có Giám đốc khối thì đề nghị hiện trong mục Chờ tôi duyệt của Chủ tịch.
  - Trả lại phải ghi lý do.
- **R3** Tuyến duyệt được xác định lại mỗi lần gửi. Trưởng bộ phận là cấp trên trực tiếp của người lập (TOCHUC-R2) lúc gửi.
- **R4** Tổng tạm ứng lương trong tháng của một người tại một công ty không quá 50% tổng lương tháng trước (lấy từ phần mềm kế toán).
  - Tính cả đề nghị đang chờ duyệt, đã duyệt và chưa lập được chứng từ.
  - Kiểm tra cả khi lưu lẫn khi gửi. Vượt mức thì bị chặn, phần mềm cho biết mức tối đa, số đã ứng và số còn được ứng.
- **R5** Chỉ được quyết toán khi người lập còn dư tạm ứng tại công ty đó. Dư tạm ứng là số tạm ứng đã ghi sổ trừ số đã hoàn ứng, đã quyết toán và đã trừ lương. Không còn dư thì bị chặn, phần mềm gợi ý lập đề nghị Thanh toán.
- **R6** Thanh toán cho nhà cung cấp đang có hợp đồng mua còn hiệu lực phải lập trong hợp đồng, không lập ở đây. Phần mềm chặn và hiện nút mở hợp đồng đó.
- **R7** Khi bật đồng bộ danh mục (danh mục đối tượng, nhân viên lấy từ phần mềm kế toán), người lập hoặc người nhận chưa có trong danh mục thì không gửi được. Với người nhận, phần mềm gợi ý các tên gần đúng.
- **R8** Lập chứng từ chi là trọn gói: lỗi một phần thì không chứng từ nào được lập, đề nghị chuyển Chưa lập được chứng từ, không mất dữ liệu. Ví dụ công ty không có tài khoản ngân hàng hoặc quỹ nào đang dùng; khi đó phần mềm báo Ngân quỹ và KTTH.
- **R9** Kế toán trả lại một chứng từ chi thì mọi chứng từ chưa ghi sổ của cùng đề nghị bị hủy (ví dụ Quyết toán có hai chứng từ) và đề nghị về Bị trả lại.
- **R10** Tài khoản đã chọn bị ngừng dùng hoặc không đúng hình thức chi thì không được dùng. Chưa có tài khoản hợp lệ thì phần mềm tạm chọn tài khoản chi nhiều nhất 180 ngày gần đây và đánh dấu "chưa chọn" để kế toán chọn lại.
- **R11** Bản in theo chế độ kế toán công ty áp dụng (TT99/2025 hoặc TT133/2016). Thông tin công ty trên bản in chốt lúc gửi, không đổi theo chỉnh sửa về sau.
- **R12** Sau khi gửi, người lập vẫn bổ sung tệp được cho đến khi chứng từ chi được ghi sổ (kế toán đã ghi vào sổ sách, không hủy hay sửa được nữa). Tệp bổ sung hiện cả trong lịch sử chứng từ chi để kế toán biết.
- **R13** Chức năng Thiết bị tự lập và gửi đề nghị Thanh toán tiền thuê thiết bị.

**Edge case**

*Khi lưu hoặc gửi*

- **E1** Nhân viên mới chưa có bảng lương tháng trước xin tạm ứng lương → vẫn lưu nháp được; khi gửi bị chặn và được hướng dẫn lập đề nghị Tạm ứng thường.
- **E2** Phần mềm kế toán chưa kết nối hoặc đang lỗi khi lập Tạm ứng lương → vẫn lưu nháp được, nhưng chưa gửi được.
- **E3** Hạng mục đã ngừng dùng → không chọn mới được; đề nghị cũ đã có hạng mục này vẫn lưu bình thường.
- **E4** Công ty đang bị tạm dừng → không lập và không gửi được đề nghị.

*Khi duyệt*

- **E5** Hai người cùng bấm duyệt bước cuối một lúc → chỉ lần đầu có hiệu lực, lần sau được báo "đã được xử lý". ⚠ Hiện chưa chặn, có thể lập ra hai bộ chứng từ chi.

*Số đề nghị, danh sách và tệp*

- **E6** Hai đề nghị cùng loại, cùng công ty, cùng tháng được lập cùng lúc → phải có số khác nhau. ⚠ Hiện vẫn có thể trùng số.
- **E7** Có hơn 1.000 đề nghị → danh sách Tất cả và Chờ tôi duyệt vẫn phải hiện đủ đề nghị người dùng được xem. ⚠ Hiện chỉ xét 1.000 đề nghị mới nhất, đề nghị cũ đang chờ duyệt có thể không hiện.
- **E8** Tệp giả dạng (ví dụ tệp .exe đổi đuôi thành .pdf) → phải bị từ chối. ⚠ Hiện chưa phát hiện được.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người lập | Lập, gửi và xem đề nghị của mình (kể cả bản nháp). Sửa đề nghị và xoá tệp khi đề nghị ở trạng thái Nháp hoặc Bị trả lại. Hủy đề nghị khi chưa duyệt xong. Bổ sung tệp sau khi gửi (R12) | `created_by` |
| Trưởng bộ phận | Duyệt hoặc trả lại đề nghị đang chờ mình; xem các đề nghị mình đã hoặc đang duyệt | `head_id` |
| Giám đốc khối | Duyệt hoặc trả lại ở bước Giám đốc khối; xem mọi đề nghị của công ty mình | `director` |
| Chủ tịch | Duyệt hoặc trả lại ở bước Chủ tịch và duyệt thay ở bước Giám đốc khối; tự lập đề nghị không cần duyệt; xem tất cả; lập lại chứng từ khi có lỗi | `chairman` |
| CFO, Kiểm soát nội bộ | Xem tất cả đề nghị; lập lại chứng từ khi có lỗi | `cfo` · `auditor` |
| Ngân quỹ | Xem tất cả đề nghị; chọn tài khoản thanh toán của công ty (trước khi duyệt xong); lập lại chứng từ khi có lỗi | `treasury` |
| KTTH, Kế toán trưởng nhóm | Xem đề nghị của công ty mình; chọn tài khoản thanh toán (trước khi duyệt xong); lập lại chứng từ khi có lỗi | `chief_accountant` · `group_chief` |
| Kế toán viên có quyền lập chứng từ chi | Giống KTTH | `staff` |
| Người duyệt chi ở Thu Chi / Quỹ TM / Thanh toán đối tác | Trả lại chứng từ chi; khi đó đề nghị trở về Bị trả lại (R9) | – |
| Quản trị hệ thống | Chỉ xem được đề nghị do mình lập | `admin` |

Đề nghị ở trạng thái Nháp chỉ người lập nhìn thấy.

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Đề nghị** | |
| ├ Đề nghị tạm ứng / thanh toán › tab Của tôi | Lập, sửa, gửi, hủy, bổ sung tệp, in |
| ├ Đề nghị tạm ứng / thanh toán › tab Chờ tôi duyệt | Duyệt, trả lại |
| └ Đề nghị tạm ứng / thanh toán › tab Tất cả | Xem, chọn tài khoản thanh toán, lập lại chứng từ |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập | Bất kỳ vai trò nào trừ Quản trị hệ thống | Được giao công ty VHS. Muốn đi tuyến dài nhất thì cấp trên trực tiếp phải là trưởng bộ phận | test.nhanvien |
| Trưởng bộ phận | Nhân viên (Trưởng phòng Kinh doanh) | Là cấp trên trực tiếp của người lập | test.truongbp |
| Giám đốc khối | Giám đốc khối (màn hình phân quyền ghi "Giám đốc nhóm") | Được giao công ty VHS | test.giamdoc |
| Chủ tịch | Chủ tịch | Duyệt đề nghị do Giám đốc khối lập; tự lập thì không cần duyệt | test.chutich |
| Kế toán chọn tài khoản chi, lập lại chứng từ khi lỗi | KTTH, hoặc Kế toán viên | Được giao VHS; Kế toán viên cần quyền lập Thu Chi & Vay nợ, Quỹ TM & tạm ứng hoặc Thanh toán đối tác | test.ktth · test.ketoan |
| Kế toán duyệt chi (trả lại được chứng từ chi) | Kế toán viên, KTTH, Kế toán trưởng nhóm, CFO, Giám đốc khối | Theo tuyến duyệt chi hiện trên chứng từ | test.ketoan → test.ktth → test.kttruong → test.cfo → test.giamdoc |
| Ngân quỹ chi | Ngân quỹ – Thanh toán | – | test.nganquy |
| Người chỉ xem tất cả | CFO, Kiểm soát nội bộ | – | test.cfo · test.ksnb |

**Kịch bản thử nhanh:**

1. **Chuẩn bị:** không cần thêm. Công ty VHS đã có tài khoản ngân hàng MB-VHS, VP-VHS-358 và quỹ TM-VHS để phần mềm lập chứng từ chi.
2. Đăng nhập test.nhanvien → Đề nghị › Đề nghị tạm ứng / thanh toán → lập đề nghị loại Tạm ứng, công ty VHS, chuyển khoản, một dòng 2.000.000 đ, ghi lý do và hạn hoàn ứng → Gửi. Mong đợi: trạng thái Chờ Trưởng bộ phận.
3. Đăng nhập test.truongbp → Đề nghị › Việc chờ tôi duyệt → bấm Trả lại mà bỏ trống lý do (phải bị chặn, R2), rồi ghi lý do và trả lại. test.nhanvien sửa, gửi lại; test.truongbp duyệt. Mong đợi: Chờ Giám đốc khối.
4. Đăng nhập test.giamdoc → Đề nghị › Việc chờ tôi duyệt → Duyệt. Mong đợi: đề nghị Đã duyệt, có phiếu Thu Chi "Tạm ứng NV (chuyển khoản)" của VHS.
5. Lần lượt test.ketoan (chọn tài khoản chi, tiếp nhận), test.ktth, test.kttruong, test.cfo, test.giamdoc duyệt phiếu ở Nghiệp vụ › Chứng từ chờ tôi xử lý, rồi test.nganquy chi. Mong đợi: phiếu Đã ghi sổ; test.nhanvien thấy đề nghị "Đã xong" ở Đề nghị › Đề nghị của tôi đang ở đâu.
6. Lập thêm một đề nghị như bước 2 và duyệt tới bước 4, sau đó test.ketoan trả lại phiếu chi. Mong đợi: đề nghị về Bị trả lại và test.nhanvien được báo (R9). Thử thêm tuyến ngắn: test.giamdoc tự lập đề nghị thì chỉ test.chutich duyệt.
