# Hồ sơ pháp lý công ty `PHAPLY`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 30/11/2026 và 18/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/legal.py`, `legaldocs.py`; `Timori-ke-toan-app/legal.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Kế toán của từng công ty khai báo và cập nhật hồ sơ pháp lý trên TIMORI ONE: loại hình, số và ngày giấy chứng nhận đăng ký doanh nghiệp, địa chỉ trụ sở theo đăng ký, người đại diện theo pháp luật, vốn điều lệ, cổ đông hoặc thành viên góp vốn (giá trị cam kết, đã góp, hạn góp, tỷ lệ). Mỗi lần khai báo hoặc thay đổi phải kèm hồ sơ gốc và qua các cấp duyệt đến Chủ tịch. Khi duyệt xong, hồ sơ hiện hành được cập nhật, phần mềm tự sinh các nghĩa vụ hồ sơ kèm hạn (đăng ký thay đổi với cơ quan đăng ký kinh doanh, sổ đăng ký cổ đông, ngân hàng, hóa đơn điện tử…) và gửi hồ sơ sang phần mềm kế toán để đối chiếu vốn góp trên sổ.

**Yêu cầu kỹ thuật:** Mỗi tệp hồ sơ gốc tối đa 10 MB, nhận PDF, ảnh, Word, Excel. Không lưu số căn cước, hộ chiếu của cổ đông. Danh mục hồ sơ bắt buộc và số ngày hạn của từng nghĩa vụ do Chủ tịch, CFO chỉnh (1–365 ngày).

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán lập hồ sơ, đính kèm hồ sơ gốc, gửi"] --> B{"Duyệt theo tuyến"}
    B -- "Trả lại" --> A
    B -- "Chủ tịch duyệt" --> C["Kế toán trưởng thực hiện các nghĩa vụ hồ sơ, đính kèm bằng chứng"]
    subgraph KT["Phần mềm kế toán"]
        D["Kế toán đối chiếu vốn góp trên sổ với hồ sơ"]
    end
    B -- "Chủ tịch duyệt" --> D
    C --> E(["Kết thúc"])
    D --> E
```

Kế toán viên hoặc KTTH của công ty lập hồ sơ, đính kèm đủ hồ sơ gốc bắt buộc rồi gửi duyệt. Hồ sơ lần lượt qua các cấp trong tuyến; ở bất kỳ bước nào người duyệt cũng có thể trả lại kèm lý do để người lập sửa và gửi lại. Khi Chủ tịch duyệt, hồ sơ hiện hành của công ty được cập nhật, người đại diện theo pháp luật được dùng cho mẫu chứng từ và báo cáo tài chính. Với thay đổi vốn hoặc thay đổi người đại diện, trụ sở, tên, ngành nghề, phần mềm sinh danh sách nghĩa vụ hồ sơ giao cho Kế toán trưởng của công ty. Hồ sơ cũng được gửi sang phần mềm kế toán; ở đó mỗi cổ đông thành một đối tượng của tài khoản vốn góp để kế toán đối chiếu số đã góp.

**Tuyến duyệt**

Tuyến duyệt giống nhau cho mọi loại hồ sơ, phụ thuộc vào người được giao công ty:

| Người lập | Các bước duyệt | Mã |
|---|---|---|
| Kế toán viên hoặc KTTH của công ty | Kế toán trưởng nhóm → CFO → Giám đốc khối → Chủ tịch | `ktt → cfo → dir → chair` |

- Công ty chưa có Kế toán trưởng nhóm hoặc Giám đốc khối được giao thì bỏ bước đó; bước CFO và Chủ tịch luôn có.
- Tuyến được xác định lại mỗi lần gửi.

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ Kế toán trưởng nhóm" as ktt
    state "Chờ CFO" as cfo
    state "Chờ Giám đốc khối" as dir
    state "Chờ Chủ tịch" as chair
    state "Đã duyệt" as approved
    state "Bị trả lại" as returned
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> ktt: Gửi
    ktt --> cfo: Duyệt
    cfo --> dir: Duyệt
    dir --> chair: Duyệt
    chair --> approved: Duyệt, áp dụng
    chair --> returned: Trả lại
    returned --> ktt: Gửi lại
    draft --> cancelled: Hủy
    approved --> [*]
    cancelled --> [*]
```

Sơ đồ thể hiện tuyến dài nhất; khi bỏ bước, hồ sơ chuyển thẳng tới bước tiếp theo trong tuyến. Ở mọi bước đang chờ, người duyệt bước đó có thể trả lại. Người lập chỉ hủy được hồ sơ đang Nháp hoặc Bị trả lại.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | Người lập đang soạn, chưa gửi | `draft` |
| Chờ Kế toán trưởng nhóm | Đang chờ Kế toán trưởng nhóm của công ty | `ktt` |
| Chờ CFO | Đang chờ CFO | `cfo` |
| Chờ Giám đốc khối | Đang chờ Giám đốc khối của công ty | `dir` |
| Chờ Chủ tịch | Đang chờ Chủ tịch | `chair` |
| Đã duyệt | Chủ tịch đã duyệt; thông tin đã áp dụng vào hồ sơ hiện hành | `approved` |
| Bị trả lại | Người duyệt đã trả lại; người lập sửa và gửi lại | `returned` |
| Đã hủy | Người lập đã hủy | `cancelled` |

Mỗi nghĩa vụ hồ sơ sinh ra sau thay đổi có ba trạng thái: Chưa làm (`open`), Đã xong (`done`), Không áp dụng (`na`). Nghĩa vụ đã đóng được Chủ tịch, CFO hoặc Kế toán trưởng nhóm mở lại kèm lý do.

## 3. Input & Output

**Input** – thông tin kế toán nhập vào hồ sơ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty người lập được giao; công ty không có hồ sơ khác đang dở | `company_id` |
| Loại hồ sơ | Có | Xem bảng Theo loại | `kind` |
| Loại hình | Với khai báo hồ sơ | TNHH một thành viên, TNHH hai thành viên trở lên hoặc Cổ phần | `type` |
| Số giấy chứng nhận đăng ký doanh nghiệp | Với khai báo hồ sơ | Tối đa 30 ký tự | `reg_no` |
| Ngày cấp lần đầu | Với khai báo hồ sơ | Ngày hợp lệ | `reg_date` |
| Lần thay đổi, ngày thay đổi | Với đăng ký thay đổi | Lần thay đổi từ 1, chưa khai lần đó; ngày cấp không ở tương lai | `change_no` · `change_date` |
| Địa chỉ trụ sở theo đăng ký | Với khai báo hồ sơ; với thay đổi trụ sở | Tối đa 500 ký tự; thay đổi trụ sở thì phải khác địa chỉ hiện tại | `reg_address` |
| Người đại diện theo pháp luật | Với khai báo hồ sơ; với thay đổi người đại diện | Ít nhất một người, mỗi người có họ tên và chức danh; thay đổi thì phải khác hiện tại | `reps` |
| Mệnh giá cổ phần | Không | Công ty cổ phần mặc định 10.000 đ | `par_value` |
| Vốn điều lệ | Với khai báo lần đầu; với thay đổi vốn | Lớn hơn 0 và bằng tổng vốn góp của các cổ đông | `capital` |
| Cổ đông, thành viên | Với khai báo lần đầu; với thay đổi vốn | Ít nhất một; không trùng tên; công ty TNHH một thành viên chỉ một chủ sở hữu; công ty không là cổ đông của chính mình. Mỗi dòng: tên, cá nhân hay tổ chức, công ty trong group (nếu có), giá trị cam kết lớn hơn 0, đã góp không vượt cam kết, hạn góp, có là cổ đông sáng lập không. Công ty cổ phần: giá trị góp là bội số mệnh giá | `holders` |
| Hạn góp | Không | Khai báo lần đầu bỏ trống thì phần mềm đặt 90 ngày từ ngày cấp đăng ký | `due_date` |
| Loại thay đổi | Với thay đổi vốn; với thay đổi khác | Xem bảng Theo loại | `change` |
| Số và ngày nghị quyết, quyết định | Với thay đổi vốn; với thay đổi khác | Bắt buộc cả hai | `resolution` · `resolution_date` |
| Ngày hiệu lực | Với thay đổi vốn (ngày cơ quan đăng ký kinh doanh ghi nhận); với thay đổi khác | Ngày hợp lệ | `effective_date` |
| Tên mới / ngành nghề bổ sung, rút bớt | Với thay đổi tên / ngành nghề | Ngành nghề ít nhất 5 ký tự | `new_name` · `detail` |
| Hồ sơ gốc | Theo danh mục khi gửi | Mỗi tệp tối đa 10 MB; PDF, ảnh, Word, Excel; gắn vào đúng mục tài liệu | `doc_files` |

**Theo loại** – điểm khác nhau giữa các loại hồ sơ:

| | Khai báo / sửa hồ sơ | Thay đổi vốn điều lệ / cổ đông | Thay đổi người đại diện / trụ sở / tên / ngành nghề | Đăng ký thay đổi |
|---|---|---|---|---|
| Mã loại | `profile` | `capital` | `change` | `reg` |
| Điều kiện | – | Đã có hồ sơ được duyệt | Đã có hồ sơ được duyệt | Đã có hồ sơ được duyệt |
| Loại thay đổi | – | Tăng vốn, Giảm vốn, Chuyển nhượng, Tăng vốn và chuyển nhượng, Khác | Người đại diện theo pháp luật, Trụ sở, Tên công ty, Ngành nghề kinh doanh | Chọn các nội dung ghi trên giấy chứng nhận mới |
| Hồ sơ gốc bắt buộc mặc định | Lần đầu: giấy chứng nhận đăng ký doanh nghiệp | Chuyển nhượng: hợp đồng chuyển nhượng, chứng từ thanh toán, sổ đăng ký cổ đông. Tăng, giảm vốn: biên bản họp và nghị quyết, chứng từ góp hoặc hoàn vốn, sổ đăng ký cổ đông | Biên bản họp và nghị quyết | Giấy chứng nhận hoặc giấy xác nhận thay đổi |
| Kiểm tra thêm | – | Phải có thay đổi so với hiện tại | Phải có thay đổi so với hiện tại | Lần thay đổi chưa khai |
| Khi duyệt | Cập nhật hồ sơ hiện hành | Cập nhật vốn và cổ đông, lưu lịch sử thay đổi vốn, sinh nghĩa vụ | Cập nhật thông tin thay đổi, sinh nghĩa vụ | Cập nhật lần thay đổi; đóng các nghĩa vụ đăng ký với cơ quan đăng ký kinh doanh có trước ngày thay đổi |

**Nghĩa vụ hồ sơ** – phần mềm sinh khi duyệt thay đổi vốn hoặc thay đổi khác. Hạn tính từ ngày nghị quyết; số ngày dưới đây là mặc định:

| Loại thay đổi | Nghĩa vụ (số ngày) | Mã |
|---|---|---|
| Tăng vốn, Giảm vốn | Đăng ký với cơ quan đăng ký kinh doanh, chủ sở hữu hưởng lợi, sổ đăng ký cổ đông, sửa điều lệ (10) | `dkkd` · `cshhl` · `so_dk` · `dieule` |
| Chuyển nhượng | Như trên, thay sửa điều lệ bằng khai và nộp thuế chuyển nhượng (10) | `thue_cn` |
| Người đại diện theo pháp luật | Đăng ký với cơ quan đăng ký kinh doanh, ngân hàng, chữ ký số và tài khoản thuế, bảo hiểm điện tử (10) | `bank` · `cks` |
| Trụ sở | Đăng ký, điều lệ, cơ quan thuế và bảo hiểm, hóa đơn điện tử, ngân hàng (10); giấy phép con và hợp đồng lớn (30) | `cq_thue` · `hddt` · `gpc` |
| Tên công ty | Đăng ký, điều lệ, hóa đơn điện tử, ngân hàng (10); con dấu, mẫu văn bản, biển hiệu và giấy phép con (30) | `condau` |
| Ngành nghề kinh doanh | Đăng ký, điều lệ (10); giấy phép con (30) | – |

Với thay đổi vốn, nghĩa vụ đăng ký với cơ quan đăng ký kinh doanh được đánh dấu xong ngay vì hồ sơ đã khai ngày cơ quan ghi nhận. Phần mềm không tự tính số thuế chuyển nhượng, chỉ nhắc khai, nộp và lưu tờ khai.

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Hồ sơ hiện hành | Khi Chủ tịch duyệt | Trang Hồ sơ pháp lý của công ty; người đại diện đầu tiên ghi vào thông tin công ty | `company_legal` |
| Lịch sử giấy chứng nhận | Khi duyệt khai báo có giấy chứng nhận và mỗi lần đăng ký thay đổi | Danh sách lần đầu và từng lần thay đổi, kèm bản scan | `regs` |
| Nghĩa vụ hồ sơ | Khi duyệt thay đổi vốn hoặc thay đổi khác | Giao Kế toán trưởng nhóm của công ty (không có thì KTTH, rồi người lập); vào "Việc chờ tôi"; báo qua email, Zalo | `legal_duties` |
| Thông báo | Khi gửi, mỗi bước chuyển, khi trả lại và khi duyệt xong | Người duyệt bước tiếp theo; người lập | `_notify()` |
| Hồ sơ gửi phần mềm kế toán | Ngay khi duyệt; lỗi thì luồng nền gửi lại 5 phút một lần | Phần mềm kế toán tạo đối tượng vốn góp cho từng cổ đông, cập nhật người ký "Giám đốc" trên báo cáo tài chính | `push()` |
| Cảnh báo đối chiếu vốn | Trong "Kiểm tra số liệu" của phần mềm kế toán | Vốn góp trên sổ lệch số đã góp theo hồ sơ; góp chưa đủ quá hạn; số dư vốn góp của người không phải cổ đông; tổng vốn góp vượt vốn điều lệ; khoản đầu tư vào công ty trong group lệch hồ sơ hoặc sai tài khoản theo tỷ lệ sở hữu | `checks()` |
| Sơ đồ sở hữu, thống kê cổ đông sáng lập | Khi xem | Sơ đồ sở hữu theo phạm vi người xem; thống kê cổ đông sáng lập chỉ Chủ tịch xem | `ownership()` · `founders()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ kế toán viên, KTTH được giao công ty lập hồ sơ pháp lý của công ty đó.
- **R2** Mỗi công ty chỉ có một hồ sơ chưa duyệt xong tại một thời điểm.
- **R3** Thay đổi vốn, thay đổi khác và đăng ký thay đổi chỉ lập được khi công ty đã có hồ sơ được duyệt.
- **R4** Thiếu hồ sơ gốc bắt buộc thì không gửi duyệt được.
- **R5** Chỉ người lập được sửa, đính kèm, xóa tệp và hủy, khi hồ sơ đang Nháp hoặc Bị trả lại.
- **R6** Trả lại phải ghi lý do.
- **R7** Thông tin chỉ áp dụng vào hồ sơ hiện hành khi Chủ tịch duyệt.
- **R8** Tổng vốn góp của các cổ đông phải bằng vốn điều lệ.
- **R9** Bổ sung một lần đăng ký thay đổi cũ hơn lần hiện hành không làm lùi số lần, ngày và nội dung hiện hành.
- **R10** Nghĩa vụ chỉ được đánh dấu xong khi có tệp bằng chứng; "Không áp dụng" và mở lại phải ghi lý do ít nhất 5 ký tự.
- **R11** Chỉ Chủ tịch, CFO chỉnh danh mục hồ sơ bắt buộc và số ngày hạn nghĩa vụ.
- **R12** Phiếu "Nhận góp vốn" ở Thu Chi phải ghi người góp có trong danh sách cổ đông của hồ sơ đã duyệt.
- **R13** Tệp hồ sơ gốc chỉ người xem được hồ sơ pháp lý của công ty đó tải được.

**Edge case**

*Khi lập và gửi*

- **E1** Công ty đang có hồ sơ dở → phần mềm chặn lập mới, hướng dẫn mở hồ sơ đó để sửa hoặc gửi (R2).
- **E2** Thay đổi vốn mà vốn và cổ đông y hệt hiện tại → phần mềm chặn, báo không có thay đổi.
- **E3** Công ty cổ phần khai giá trị góp không chia hết cho mệnh giá → phần mềm chặn và chỉ ra dòng sai.
- **E4** Hai kế toán cùng lập hồ sơ cho một công ty cùng lúc → chỉ được một hồ sơ. ⚠ Hiện phần mềm kiểm tra rồi mới ghi, nên hai hồ sơ có thể cùng được tạo.
- **E5** Tệp bị đổi đuôi → phải bị từ chối dựa trên nội dung tệp. ⚠ Hiện phần mềm chỉ kiểm tra đuôi tệp.

*Khi duyệt*

- **E6** Công ty chưa có Kế toán trưởng nhóm hoặc Giám đốc khối được giao → hồ sơ đi thẳng tới bước kế tiếp.
- **E7** Hai người cùng bấm duyệt bước cuối một lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện phần mềm chưa chặn trường hợp này nên có thể sinh hai bộ nghĩa vụ hồ sơ.
- **E8** Đăng ký thay đổi được duyệt → các nghĩa vụ đăng ký với cơ quan đăng ký kinh doanh còn mở và có trước ngày thay đổi tự đóng.

*Đồng bộ và đối chiếu*

- **E9** Phần mềm kế toán không nhận được hồ sơ → ghi lỗi trên trang, luồng nền tự gửi lại; người dùng cũng bấm gửi lại được. ⚠ Hiện nút gửi lại không kiểm tra người bấm có được giao công ty đó không.
- **E10** Cổ đông là công ty trong group → phần mềm kế toán tạo đối tượng nội bộ ở sổ của bên góp vốn để theo dõi khoản đầu tư.
- **E11** Dòng chứng từ vốn góp trên sổ chưa gắn hoặc gắn sai cổ đông → KTTH đề nghị gắn lại ở phần mềm kế toán, Kế toán trưởng (người khác người đề nghị) duyệt; kỳ đã khóa sổ không gắn được.
- **E12** Cổ đông góp chưa đủ khi đã quá hạn góp → phần mềm kế toán cảnh báo phải điều chỉnh vốn điều lệ hoặc tỷ lệ sở hữu.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên, KTTH | Lập, sửa, gửi, hủy hồ sơ của công ty mình được giao; xem hồ sơ công ty mình; làm nghĩa vụ được giao | `staff` · `chief_accountant` |
| Kế toán trưởng nhóm | Duyệt, trả lại ở bước của mình với công ty được giao; là người phụ trách nghĩa vụ mặc định; đổi người phụ trách, mở lại nghĩa vụ | `group_chief` |
| CFO | Duyệt, trả lại ở bước CFO; xem mọi công ty; chỉnh danh mục hồ sơ, hạn nghĩa vụ; đổi người phụ trách, mở lại nghĩa vụ | `cfo` |
| Giám đốc khối | Duyệt, trả lại ở bước của mình với công ty được giao; xem công ty mình | `director` |
| Chủ tịch | Duyệt bước cuối; xem mọi công ty; xem thống kê cổ đông sáng lập; chỉnh danh mục; đổi người phụ trách, mở lại nghĩa vụ | `chairman` |
| KSNB | Xem mọi công ty | `auditor` |
| Kế toán trưởng ở phần mềm kế toán | Duyệt đề nghị gắn cổ đông cho dòng vốn góp (E11) | `ktt` (kế toán) |
| Quản trị hệ thống | Không xem, không tải tệp | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Hồ sơ hiện hành | Thông tin pháp lý đang có hiệu lực của công ty, sau lần duyệt gần nhất | `company_legal` |
| Hồ sơ gốc | Bản scan giấy tờ chứng minh thay đổi: giấy chứng nhận, nghị quyết, hợp đồng chuyển nhượng, chứng từ góp vốn… | `doc_files` |
| Nghĩa vụ hồ sơ | Việc phải làm sau một thay đổi pháp lý, có hạn và người phụ trách | `legal_duties` |
| Đăng ký kinh doanh | Giấy chứng nhận đăng ký doanh nghiệp do cơ quan đăng ký kinh doanh cấp | `dkkd` |
| Vốn góp trên sổ | Số dư tài khoản vốn góp của chủ sở hữu theo từng cổ đông ở phần mềm kế toán | TK 4111 |
| Cổ đông sáng lập | Cổ đông, thành viên được đánh dấu sáng lập trong hồ sơ | `founder` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Phần mềm kế toán | Nhận hồ sơ đã duyệt; tạo đối tượng vốn góp cho từng cổ đông; cập nhật người ký báo cáo tài chính; đối chiếu vốn góp và khoản đầu tư trong group |
| Chứng từ thu chi | Phiếu "Nhận góp vốn" chỉ chọn được cổ đông trong hồ sơ đã duyệt |
| Kiểm tra kế toán hằng tuần | Các cảnh báo đối chiếu vốn góp hiện trong lỗi, cảnh báo số liệu của công ty |
| Duyệt khai báo | Sửa tên, mã số thuế, địa chỉ công ty trong danh mục đi qua Duyệt khai báo; hồ sơ pháp lý giữ tên, địa chỉ theo đăng ký kinh doanh |
| Tài khoản & phân quyền | Cung cấp người được giao công ty để xác định người lập, người duyệt và người phụ trách nghĩa vụ |
| Thông báo email / Zalo | Gửi thông báo chờ duyệt, kết quả và nghĩa vụ mới |
