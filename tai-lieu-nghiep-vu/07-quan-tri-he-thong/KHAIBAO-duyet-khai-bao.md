# Duyệt khai báo `KHAIBAO`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** mã nguồn `Timori-Quan-tri-tai-chinh/app/services/masterreq.py`; `Timori-ke-toan-app/proposals.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Kế toán lập đề nghị khai báo ở phần mềm kế toán, nơi giữ thông tin gốc: công ty mới, tài khoản ngân hàng hoặc quỹ tiền mặt mới, đổi số tài khoản ngân hàng, sửa tên, mã số thuế, địa chỉ công ty, hoặc xóa công ty khai nhầm. TIMORI ONE lấy đề nghị về và cho các cấp duyệt theo tuyến. Khi Chủ tịch duyệt xong, công ty hoặc tài khoản được tạo, sửa ngay trên TIMORI ONE để dùng lập lệnh chi, thu; kết quả được báo về phần mềm kế toán. Đề nghị bị từ chối thì kế toán sửa và gửi lại thành đề nghị mới.

**Yêu cầu kỹ thuật:** TIMORI ONE lấy đề nghị về theo chu kỳ đồng bộ danh mục và mỗi khi phần mềm kế toán báo có thay đổi. Danh sách đề nghị hiện 500 đề nghị mới nhất ở mỗi phần mềm. Chưa có số liệu về khối lượng đề nghị.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph KT["Phần mềm kế toán"]
        A["Kế toán lập đề nghị"]
        G["Kế toán sửa, gửi lại"]
    end
    A --> B{"Duyệt theo tuyến"}
    B -- "Từ chối" --> G
    G --> B
    B -- "Chủ tịch duyệt" --> D(["Kết thúc: công ty, tài khoản dùng được ở cả hai phần mềm"])
    A -- "Rút lại" --> E(["Kết thúc: đã rút"])
```

Kế toán lập đề nghị ở phần mềm kế toán. Công ty mới hoặc tài khoản mới được ghi ngay ở phần mềm kế toán với trạng thái chờ duyệt. TIMORI ONE lấy đề nghị về và chuyển cho người duyệt bước đầu tiên trong tuyến. Mỗi bước duyệt xong, phần mềm kế toán được báo đề nghị đang ở bước nào. Khi Chủ tịch duyệt, TIMORI ONE tạo hoặc sửa công ty, tài khoản rồi báo kết quả về; phần mềm kế toán chuyển công ty, tài khoản sang đã duyệt. Bất kỳ người duyệt nào cũng có thể từ chối kèm lý do; khi đó đề nghị kết thúc, kế toán sửa và gửi lại thành một đề nghị mới. Khi đề nghị còn đang duyệt, người lập có thể rút lại.

**Tuyến duyệt**

Tuyến duyệt phụ thuộc vào loại đề nghị:

| Loại đề nghị | Các bước duyệt | Mã |
|---|---|---|
| Công ty mới, Tài khoản tiền mới, Đổi số tài khoản ngân hàng | KTTH → Kế toán trưởng nhóm → CFO → Giám đốc khối → Chủ tịch | `ktth → ktt → cfo → dir → chair` |
| Sửa thông tin công ty, Xóa công ty khai nhầm | Chủ tịch | `chair` |

- Bước Giám đốc khối bị bỏ qua khi: công ty mới là công ty độc lập hoặc chưa chọn nhóm; công ty độc lập chưa có Giám đốc phụ trách; hoặc nhóm, công ty chưa có Giám đốc khối nào. Nếu Chủ tịch chỉ định một Giám đốc duyệt thì luôn có bước này và chỉ người được chỉ định duyệt.
- Người duyệt bước KTTH, Kế toán trưởng nhóm, Giám đốc khối là người giữ vai trò đó và được giao công ty của đề nghị; với công ty mới là được giao một công ty cùng nhóm. Công ty mới chưa chọn nhóm thì ai giữ vai trò đó cũng duyệt được.
- Bước Chủ tịch chỉ Chủ tịch duyệt, không ai duyệt thay.

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ KTTH duyệt" as ktth
    state "Chờ Kế toán trưởng duyệt" as ktt
    state "Chờ CFO duyệt" as cfo
    state "Chờ Giám đốc khối duyệt" as dir
    state "Chờ Chủ tịch duyệt" as chair
    state "Đã duyệt" as approved
    state "Bị từ chối" as rejected
    state "Kế toán đã rút lại" as cancelled
    [*] --> ktth: Lấy về từ phần mềm kế toán
    ktth --> ktt: Duyệt
    ktt --> cfo: Duyệt
    cfo --> dir: Duyệt
    dir --> chair: Duyệt
    chair --> approved: Duyệt, tạo hoặc sửa công ty, tài khoản
    chair --> rejected: Từ chối
    ktth --> cancelled: Kế toán rút lại
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

Sơ đồ thể hiện tuyến dài nhất. Đề nghị sửa, xóa công ty vào thẳng bước Chủ tịch; khi bỏ bước Giám đốc khối, đề nghị đi thẳng từ CFO sang Chủ tịch. Ở mọi bước đang chờ, người duyệt bước đó hoặc Chủ tịch có thể từ chối, và kế toán có thể rút lại.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ KTTH duyệt | Đang chờ KTTH của công ty kiểm tra | `ktth` |
| Chờ Kế toán trưởng duyệt | Đang chờ Kế toán trưởng nhóm | `ktt` |
| Chờ CFO duyệt | Đang chờ CFO | `cfo` |
| Chờ Giám đốc khối duyệt | Đang chờ Giám đốc khối hoặc Giám đốc được Chủ tịch chỉ định | `dir` |
| Chờ Chủ tịch duyệt | Đang chờ Chủ tịch | `chair` |
| Đã duyệt | Chủ tịch đã duyệt; công ty, tài khoản đã được tạo hoặc sửa trên TIMORI ONE | `approved` |
| Bị từ chối | Một người duyệt đã từ chối; đề nghị kết thúc, kế toán gửi lại thành đề nghị mới | `rejected` |
| Kế toán đã rút lại | Người lập đã rút đề nghị ở phần mềm kế toán | `cancelled` |

Ở phần mềm kế toán, đề nghị chỉ có bốn trạng thái: Đang duyệt (kèm tên bước hiện tại), Đã duyệt, Bị từ chối, Đã rút lại.

## 3. Input & Output

**Input** – thông tin kế toán nhập ở phần mềm kế toán:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Mã công ty | Có, với công ty mới | 2–20 ký tự chữ in hoa, số, gạch ngang; không trùng; không đổi được sau này | `code` |
| Tên công ty | Có | Tối đa 300 ký tự | `name` |
| Mã số thuế | Không | 10 chữ số, chi nhánh 10 số-3 số; không trùng công ty khác | `tax_code` |
| Địa chỉ | Không | Tối đa 500 ký tự | `address` |
| Nhóm, vai trò công ty | Không | Công ty mẹ nhóm, Công ty thành viên, Công ty con hoặc Công ty độc lập; người duyệt sửa được | `group` · `role` |
| Loại tài khoản tiền | Có, với tài khoản mới | Ngân hàng hoặc Quỹ tiền mặt | `kind` |
| Tài khoản kế toán | Có | Tài khoản chi tiết có trong hệ thống tài khoản: quỹ tiền mặt gắn 111x, ngân hàng gắn 112x; mặc định 1111, 1121 | `gl_acc` |
| Mã ngân hàng, số tài khoản | Có, với tài khoản ngân hàng | Số tài khoản 6–20 chữ số; cùng ngân hàng không trùng số đã khai ở cả hai phần mềm | `bank_code` · `number` |
| Mã tài khoản tiền | Không | Bỏ trống thì phần mềm tự đặt theo ngân hàng (hoặc TM) và mã công ty | `code` |
| Chi nhánh, chủ tài khoản | Không | Tối đa 200 ký tự | `branch` · `holder` |
| Lý do | Với đổi số tài khoản; với sửa, xóa công ty đã duyệt | Sửa, xóa công ty: ít nhất 10 ký tự | `note` · `reason` |

**Theo loại** – điểm khác nhau giữa các loại đề nghị:

| | Công ty mới | Tài khoản tiền mới | Đổi số tài khoản ngân hàng | Sửa thông tin công ty | Xóa công ty khai nhầm |
|---|---|---|---|---|---|
| Mã loại | `company` | `account` | `account_change` | `company_change` | `company_delete` |
| Lập từ | Mục Đề nghị khai báo | Danh sách tài khoản tiền | Sửa số hoặc ngân hàng của tài khoản đã duyệt | Sửa tên, mã số thuế, địa chỉ của công ty đã duyệt | Nút xóa công ty đã duyệt |
| Kiểm tra khi lập | Mã, mã số thuế không trùng | Công ty đã được duyệt; số tài khoản không trùng | Không có đề nghị đổi số khác đang chờ | Không có đề nghị sửa khác đang chờ | Công ty chưa phát sinh dữ liệu ở phần mềm kế toán |
| Trong lúc chờ | Công ty có ở phần mềm kế toán, chờ duyệt, người lập được giao công ty | Tài khoản chờ duyệt, chưa dùng được | Tài khoản vẫn dùng số cũ | Công ty giữ thông tin cũ | Công ty vẫn hoạt động |
| Kiểm tra thêm ở bước Chủ tịch | Đã chọn nhóm hoặc vai trò "Công ty độc lập"; đã phân công ít nhất một kế toán | – | – | – | Công ty chưa có dữ liệu ở TIMORI ONE |
| Kết quả khi duyệt | Tạo công ty trên TIMORI ONE; người được phân công được giao công ty ở cả hai phần mềm | Tạo tài khoản tiền, số dư đầu 0 | Đổi số tài khoản, ngân hàng, chi nhánh | Đổi tên, mã số thuế, địa chỉ ở cả hai phần mềm | Xóa công ty khỏi TIMORI ONE; ở phần mềm kế toán công ty bị đánh dấu đã xóa |

Công ty, tài khoản chưa được duyệt hoặc đã bị từ chối thì kế toán sửa, xóa ngay ở phần mềm kế toán, không cần đề nghị.

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Đề nghị trên TIMORI ONE | Lần đồng bộ danh mục sau khi kế toán lập | Mục Duyệt khai báo, hộp "Chờ tôi duyệt" của người duyệt bước đầu | `master_requests` |
| Công ty, tài khoản tiền | Khi Chủ tịch duyệt | Danh mục công ty, tài khoản tiền của TIMORI ONE, đánh dấu đã khóa khai báo | `_apply()` |
| Phân công công ty mới | Khi Chủ tịch duyệt | Người được phân công được giao công ty ở cả hai phần mềm; ở phần mềm kế toán, danh sách người phụ trách được thay bằng danh sách này | `assign_ids` |
| Báo tiến độ, kết quả | Mỗi bước duyệt, từ chối | Phần mềm kế toán cập nhật tên bước, trạng thái và lý do | `push_pending()` |
| Lịch sử | Mỗi thao tác | Ai làm, bước nào, lúc nào, ghi chú | `master_request_events` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ kế toán (kế toán viên, KTTH, Kế toán trưởng) hoặc Quản trị phần mềm kế toán được lập đề nghị, và chỉ khi đã kết nối TIMORI ONE.
- **R2** Người lập không được duyệt đề nghị của mình.
- **R3** Mỗi người chỉ duyệt một bước của một đề nghị.
- **R4** Chỉ người duyệt của bước hiện tại được duyệt; Chủ tịch được từ chối ở bất kỳ bước nào.
- **R5** Từ chối phải ghi lý do.
- **R6** Đề nghị bị từ chối không mở lại được; kế toán sửa rồi gửi lại thành đề nghị mới.
- **R7** Chỉ Chủ tịch chỉ định Giám đốc duyệt, và chỉ trước bước Chủ tịch.
- **R8** Chỉ Chủ tịch phân công kế toán, người phụ trách cho công ty mới; chỉ phân công được kế toán viên, KTTH, Kế toán trưởng, Giám đốc, nhân viên HCNS đang hoạt động.
- **R9** Chỉ người đang duyệt bước hiện tại được đổi nhóm, vai trò của công ty mới.
- **R10** Mã công ty không đổi được, vì dùng để liên kết hai phần mềm, mã nhân viên và số chứng từ.
- **R11** Số tài khoản chỉ đổi qua đề nghị đã duyệt; số mới chỉ khác số cũ ở dấu cách, dấu chấm thì không phải đổi số.
- **R12** Mỗi tài khoản, mỗi công ty chỉ có một đề nghị đổi số, sửa hoặc xóa đang chờ tại một thời điểm.
- **R13** Công ty đã phát sinh dữ liệu ở bất kỳ phần mềm nào không xóa được.
- **R14** Mọi thao tác đều được ghi lịch sử.

**Edge case**

*Khi lập ở phần mềm kế toán*

- **E1** Chưa kết nối TIMORI ONE → không lập đề nghị được; Quản trị phần mềm kế toán tạo công ty trực tiếp như trước (R1).
- **E2** Khai tài khoản tiền cho công ty chưa được duyệt → phần mềm chặn, yêu cầu chờ Chủ tịch duyệt công ty.
- **E3** Số tài khoản đã khai ở một trong hai phần mềm → phần mềm chặn, báo mã tài khoản đã có.
- **E4** Đổi số tài khoản bị từ chối → không gửi lại được bằng nút Gửi lại; kế toán sửa lại ở danh sách tài khoản tiền để lập đề nghị mới.
- **E5** Xóa công ty đang chờ duyệt → đề nghị công ty được rút lại ngay và công ty bị đánh dấu đã xóa; không cần Chủ tịch duyệt.

*Khi duyệt ở TIMORI ONE*

- **E6** Bước hiện tại chưa có ai giữ vai trò được giao công ty → đề nghị hiện cảnh báo, hướng dẫn tạo tài khoản hoặc giao công ty; đề nghị đứng ở bước đó.
- **E7** Đề nghị xóa công ty mà công ty đã có dữ liệu ở TIMORI ONE → phần mềm tự từ chối ngay khi lấy về, ghi rõ dữ liệu đang có, không chuyển Chủ tịch (R13).
- **E8** Chủ tịch duyệt công ty mới khi chưa chọn nhóm hoặc chưa phân công kế toán → phần mềm chặn.
- **E9** Chủ tịch bỏ chỉ định Giám đốc khi đề nghị đang chờ Giám đốc mà công ty không còn Giám đốc khối → đề nghị chuyển thẳng sang Chủ tịch.
- **E10** Hai người cùng vai trò (ví dụ hai CFO) bấm duyệt cùng lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện phần mềm chưa khóa đề nghị khi duyệt, nên cả hai lần đều được ghi vào lịch sử; ở bước Chủ tịch, lần thứ hai báo lỗi mã đã có.
- **E11** KTTH, Kế toán trưởng, Giám đốc khối mở danh sách → chỉ nên thấy đề nghị của công ty mình. ⚠ Hiện họ thấy đề nghị của mọi công ty (chỉ Trưởng phòng HCNS bị giới hạn).
- **E12** Có hơn 500 đề nghị → danh sách vẫn phải hiện đủ đề nghị đang chờ. ⚠ Hiện cả hai phần mềm chỉ lấy 500 đề nghị mới nhất.

*Đồng bộ giữa hai phần mềm*

- **E13** Phần mềm kế toán không nhận được kết quả duyệt → TIMORI ONE gửi lại ở lần đồng bộ sau, không mất kết quả.
- **E14** Kế toán rút lại đúng lúc Chủ tịch vừa duyệt → hai phần mềm phải cùng một kết quả. ⚠ Hiện TIMORI ONE đã tạo công ty, tài khoản còn phần mềm kế toán giữ trạng thái đã rút, vì mỗi bên bỏ qua kết quả đến sau.
- **E15** Chưa bật đồng bộ danh mục từ phần mềm kế toán → TIMORI ONE không lấy đề nghị về, đề nghị đứng ở trạng thái Đang duyệt bên phần mềm kế toán.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên, KTTH, Kế toán trưởng ở phần mềm kế toán | Lập đề nghị cho công ty mình phụ trách; rút lại, gửi lại đề nghị của mình; xem đề nghị mình lập và của công ty mình | `ketoan` · `ktt` |
| Quản trị phần mềm kế toán | Lập, rút lại, gửi lại mọi đề nghị; xem tất cả; tạo công ty trực tiếp khi chưa kết nối | `admin` (kế toán) |
| KTTH, Kế toán trưởng nhóm, Giám đốc khối | Duyệt, từ chối ở bước của mình với công ty được giao; đổi nhóm, vai trò công ty mới khi đang ở bước mình | `chief_accountant` · `group_chief` · `director` |
| CFO | Duyệt, từ chối ở bước CFO | `cfo` |
| Chủ tịch | Duyệt bước cuối; từ chối ở mọi bước; chỉ định Giám đốc duyệt; phân công người phụ trách công ty mới | `chairman` |
| KSNB | Xem | `auditor` |
| Trưởng phòng HCNS | Chỉ thấy đề nghị về hồ sơ nhân viên (xem tài liệu Hồ sơ nhân sự) | `hr_head` |
| Quản trị hệ thống TIMORI ONE | Không xem | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Đề nghị khai báo | Đề nghị tạo hoặc sửa thông tin gốc (công ty, tài khoản tiền) phải được duyệt mới có hiệu lực | `proposals` · `master_requests` |
| Đồng bộ danh mục | Lần TIMORI ONE lấy danh mục và đề nghị khai báo từ phần mềm kế toán | `master_sync()` |
| Công ty độc lập | Công ty không thuộc nhóm nào; chỉ có bước Giám đốc khối khi Chủ tịch giao Giám đốc phụ trách | `Công ty độc lập` |
| Rút lại | Người lập hủy đề nghị đang chờ duyệt | `cancel` |
| Gửi lại | Lập đề nghị mới từ đề nghị bị từ chối sau khi sửa | `resubmit` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Phần mềm kế toán | Nơi lập đề nghị và giữ thông tin gốc; nhận kết quả duyệt để chuyển công ty, tài khoản sang đã duyệt |
| Hồ sơ nhân sự | Đề nghị nhân viên mới và thay đổi hồ sơ nhân viên đi qua cùng mục Duyệt khai báo nhưng theo tuyến riêng của nhân sự |
| Sửa thông tin đối tác | Sửa thông tin đối tác đã có cũng đi qua mục Duyệt khai báo, tuyến KTTH → Kế toán trưởng nhóm |
| Tài khoản & phân quyền | Cung cấp người giữ từng vai trò và công ty được giao để xác định người duyệt |
| Chứng từ thu chi | Chỉ dùng được công ty, tài khoản tiền đã duyệt để lập lệnh chi, thu |
| Đánh giá hiệu quả | Dùng lượt duyệt, từ chối để tính tốc độ và lỗi; dò đổi số tài khoản đối tác sát ngày chi |
