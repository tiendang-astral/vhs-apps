# Đề nghị tạm ứng / thanh toán `PAYREQ`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 15/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/payreq.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Nhân viên lập đề nghị tạm ứng, tạm ứng lương, thanh toán hoặc quyết toán tạm ứng ngay trên phần mềm, thay cho giấy in xin chữ ký tay. Đề nghị được gửi qua các cấp duyệt theo người lập; khi duyệt xong, phần mềm tự lập phiếu chi để kế toán duyệt chi và Ngân quỹ chi tiền.

**Yêu cầu kỹ thuật:** Mỗi tệp đính kèm không quá 10 MB. Mẫu in theo chế độ kế toán mà từng công ty áp dụng (TT99/2025 hoặc TT133/2016). Chưa có số liệu về khối lượng đề nghị.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên lập, gửi"] --> B{"Duyệt theo tuyến"}
    B -- "Trả lại" --> A
    B -- "Duyệt xong" --> D
    subgraph CT["Thu Chi / Quỹ TM / Thanh toán đối tác"]
        D{"Kế toán duyệt chi"} -- "Đồng ý" --> E["Ngân quỹ chi"]
    end
    D -- "Trả lại" --> A
    E --> F(["Kết thúc"])
```

Nhân viên lập đề nghị và gửi đi duyệt. Đề nghị lần lượt qua các cấp duyệt trong tuyến của người lập (bảng dưới). Khi cấp cuối cùng duyệt, phần mềm tự lập chứng từ chi và chuyển sang kế toán. Kế toán kiểm tra rồi duyệt chi, sau đó Ngân quỹ chuyển khoản hoặc chi tiền mặt. Ở bất kỳ bước duyệt nào, người duyệt hoặc kế toán đều có thể trả lại để người lập sửa và gửi lại.

**Tuyến duyệt**

Tuyến duyệt phụ thuộc vào vị trí của người lập:

| Người lập | Các bước duyệt | Mã |
|---|---|---|
| Nhân viên có cấp trên là Trưởng bộ phận | Trưởng bộ phận → Giám đốc khối | `head → dir` |
| Người có cấp trên là Giám đốc khối hoặc Chủ tịch, hoặc chưa được khai báo cấp trên | Giám đốc khối | `dir` |
| Giám đốc khối | Chủ tịch | `chair` |
| Chủ tịch | Không cần duyệt; gửi là duyệt xong | – |

- Nếu công ty chưa có Giám đốc khối, Chủ tịch sẽ duyệt thay ở bước Giám đốc khối.
- Trưởng bộ phận là cấp trên trực tiếp của người lập, được xác định tại thời điểm gửi.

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

Sơ đồ thể hiện tuyến dài nhất (Trưởng bộ phận → Giám đốc khối). Với các tuyến khác, đề nghị chuyển thẳng tới bước đầu tiên của tuyến đó; đề nghị do Chủ tịch lập được duyệt ngay khi gửi. Ở mọi bước đang chờ duyệt, người duyệt có thể trả lại và người lập có thể hủy đề nghị.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | Người lập đang soạn, chưa gửi đi | `draft` |
| Chờ Trưởng bộ phận | Đang chờ cấp trên trực tiếp xác nhận | `head` |
| Chờ Giám đốc khối | Đang chờ Giám đốc khối của công ty duyệt | `dir` |
| Chờ Chủ tịch | Đang chờ Chủ tịch duyệt | `chair` |
| Đã duyệt | Đã duyệt xong và phần mềm đã lập chứng từ chi. Từ đây, việc chi tiền được theo dõi trên chứng từ chi | `approved` |
| Chưa lập được chứng từ | Đã duyệt xong nhưng phần mềm chưa lập được chứng từ chi (ví dụ công ty chưa có tài khoản chi); đang chờ kế toán lập lại | `error` |
| Bị trả lại | Người duyệt hoặc kế toán đã trả lại; người lập cần sửa rồi gửi lại | `returned` |
| Đã hủy | Người lập đã hủy đề nghị; không thể mở lại | `cancelled` |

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
| Kiểm tra khi gửi | – | Không vượt mức được tạm ứng (R5) | Người nhận không có hợp đồng mua đang hiệu lực (R7) | Người lập còn dư tạm ứng (R6) |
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

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Người lập không được tự duyệt hoặc tự trả lại đề nghị của mình.
- **R2** Chỉ người duyệt của bước hiện tại mới được duyệt hoặc trả lại. Chủ tịch được duyệt thay ở bước Giám đốc khối.
- **R3** Chỉ người lập được sửa đề nghị, và chỉ khi đề nghị đang ở trạng thái Nháp hoặc Bị trả lại.
- **R4** Tuyến duyệt được xác định lại mỗi lần gửi.
- **R5** Tổng tạm ứng lương trong một tháng của một người tại một công ty không được vượt quá 50% tổng lương tháng trước (lấy từ phần mềm kế toán). Mức này tính cả các đề nghị đang chờ duyệt, đã duyệt và chưa lập được chứng từ, và được kiểm tra cả khi lưu lẫn khi gửi.
- **R6** Chỉ được quyết toán khi người lập còn dư tạm ứng tại công ty đó.
- **R7** Khoản thanh toán cho nhà cung cấp đang có hợp đồng mua còn hiệu lực phải được lập trong hợp đồng, không lập ở đây.
- **R8** Việc lập chứng từ chi diễn ra trọn gói: nếu có lỗi, toàn bộ chứng từ vừa lập bị hủy và đề nghị chuyển sang Chưa lập được chứng từ, không mất dữ liệu.
- **R9** Khi kế toán trả lại một chứng từ chi, mọi chứng từ chưa ghi sổ của cùng đề nghị đều bị hủy và đề nghị trở về Bị trả lại.
- **R10** Nếu tài khoản đã chọn bị ngừng dùng hoặc không đúng hình thức chi, phần mềm bỏ qua tài khoản đó. Khi chưa có tài khoản hợp lệ, phần mềm tự chọn tài khoản chi nhiều nhất trong 180 ngày gần đây và đánh dấu "chưa chọn" để kế toán chọn lại.
- **R11** Mọi thao tác trên đề nghị đều được ghi vào lịch sử.
- **R12** Thông tin công ty trên bản in được chốt tại thời điểm gửi và không thay đổi theo các chỉnh sửa về sau.
- **R13** Sau khi gửi, người lập vẫn được bổ sung tệp cho đến khi chứng từ chi được ghi sổ. Tệp bổ sung cũng được ghi vào lịch sử của chứng từ chi để kế toán biết.

**Edge case**

*Khi lưu hoặc gửi*

- **E1** Tạm ứng lương vượt mức cho phép → phần mềm chặn và cho biết mức tối đa, số đã ứng và số còn được ứng (R5).
- **E2** Nhân viên mới chưa có bảng lương tháng trước xin tạm ứng lương → vẫn lưu nháp được, nhưng khi gửi sẽ bị chặn và được hướng dẫn lập đề nghị Tạm ứng thường (R5).
- **E3** Phần mềm kế toán chưa kết nối hoặc đang lỗi khi lập Tạm ứng lương → vẫn lưu nháp được, nhưng chưa gửi được.
- **E4** Lập Quyết toán khi không còn dư tạm ứng → phần mềm chặn và gợi ý lập đề nghị Thanh toán (R6).
- **E5** Người nhận tiền đang có hợp đồng mua còn hiệu lực → phần mềm chặn và hiện nút mở hợp đồng đó (R7).
- **E6** Khi bật đồng bộ danh mục, người nhận hoặc người lập chưa có trong danh mục của phần mềm kế toán → phần mềm chặn; với người nhận, phần mềm gợi ý các tên gần đúng.
- **E7** Hạng mục đã ngừng dùng → không chọn mới được; đề nghị cũ đã có hạng mục này vẫn lưu bình thường.
- **E8** Công ty đang bị tạm dừng → không lập và không gửi được đề nghị.

*Khi duyệt và lập chứng từ*

- **E9** Đề nghị đang chờ Giám đốc khối nhưng công ty không còn Giám đốc khối → đề nghị hiện trong mục "Chờ tôi duyệt" của Chủ tịch (R2).
- **E10** Trả lại mà không ghi lý do → phần mềm chặn.
- **E11** Hai người cùng bấm duyệt bước cuối một lúc → chỉ lần bấm đầu có hiệu lực, lần sau được báo "đã được xử lý". ⚠ Hiện phần mềm chưa chặn trường hợp này nên có thể lập ra hai bộ chứng từ chi.
- **E12** Công ty không có tài khoản ngân hàng hoặc quỹ nào đang dùng → đề nghị chuyển sang Chưa lập được chứng từ, phần mềm báo cho Ngân quỹ và KTTH (R8).
- **E13** Quyết toán có số chi vượt dư tạm ứng → phần mềm lập hai chứng từ; nếu kế toán trả lại một chứng từ thì chứng từ còn lại cũng bị hủy (R9).

*Số đề nghị, danh sách và tệp*

- **E14** Hai đề nghị cùng loại, cùng công ty, cùng tháng được lập cùng lúc → phải có số khác nhau. ⚠ Hiện số được cấp bằng cách đếm rồi cộng 1 và không kiểm tra trùng, nên vẫn có thể trùng số.
- **E15** Có hơn 1.000 đề nghị → danh sách "Tất cả" và "Chờ tôi duyệt" vẫn phải hiện đủ những đề nghị người dùng được xem. ⚠ Hiện phần mềm chỉ lấy 1.000 đề nghị mới nhất rồi mới lọc theo quyền, nên đề nghị cũ đang chờ duyệt có thể không hiện.
- **E16** Tệp bị đổi đuôi (ví dụ tệp .exe đổi thành .pdf) → phải bị từ chối dựa trên nội dung tệp. ⚠ Hiện phần mềm chỉ kiểm tra đuôi tệp.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người lập | Lập, gửi và xem đề nghị của mình (kể cả bản nháp). Sửa đề nghị và xoá tệp khi đề nghị ở trạng thái Nháp hoặc Bị trả lại. Hủy đề nghị khi chưa duyệt xong. Bổ sung tệp sau khi gửi (R13) | `created_by` |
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

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Tuyến duyệt | Các bước duyệt mà một đề nghị phải đi qua, xác định khi gửi | `route` |
| Người duyệt bước | Người đang có quyền duyệt đề nghị ở bước hiện tại | `holders()` |
| Trưởng bộ phận | Cấp trên trực tiếp của người lập, khai báo ở mục Phòng ban & cấp trên | `head` |
| Giám đốc khối | Giám đốc phụ trách công ty; trên màn hình phân quyền hiện là "Giám đốc nhóm" | `director` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| Kế toán trưởng nhóm | Kế toán trưởng phụ trách một nhóm công ty | `group_chief` |
| Chứng từ chi | Phiếu chi phần mềm tự lập sau khi đề nghị được duyệt, nằm ở Thu Chi, Quỹ TM hoặc Thanh toán đối tác | `cashbook` · `cash_fund` · `partner_payment` |
| Ghi sổ | Kế toán đã ghi chứng từ vào sổ sách; từ đó chứng từ không hủy hay sửa được | `posted` |
| Dư tạm ứng | Số tiền tạm ứng người lập còn nợ công ty, bằng tạm ứng đã ghi sổ trừ đi số đã hoàn ứng, đã quyết toán và đã trừ lương | `outstanding_advance()` |
| Đồng bộ danh mục | Chế độ lấy danh mục đối tượng và nhân viên từ phần mềm kế toán | `master_mode()` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Phần mềm kế toán | Cung cấp lương tháng trước để tính mức tạm ứng lương, danh mục đối tượng và nhân viên, và chế độ kế toán của từng công ty để chọn mẫu in. Ngược lại, phần mềm kế toán lấy danh sách tạm ứng lương đã chi để trừ vào bảng lương |
| Thu Chi, Quỹ TM, Thanh toán đối tác | Nhận chứng từ chi do đề nghị tự lập và đưa vào luồng duyệt chi; báo lại cho đề nghị khi kế toán trả lại chứng từ |
| Hợp đồng | Cho biết nhà cung cấp có đang có hợp đồng mua còn hiệu lực hay không, để chặn việc thanh toán ngoài hợp đồng |
| Thiết bị | Tự lập và gửi đề nghị thanh toán tiền thuê thiết bị |
