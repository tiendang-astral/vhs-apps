# Duyệt khai báo `KHAIBAO`

> **Căn cứ:** mã nguồn `Timori-Quan-tri-tai-chinh/app/services/masterreq.py`; `Timori-ke-toan-app/proposals.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Kế toán lập đề nghị khai báo ở phần mềm kế toán, nơi giữ thông tin gốc: công ty mới, tài khoản ngân hàng hoặc quỹ tiền mặt mới, đổi số tài khoản ngân hàng, sửa tên, mã số thuế, địa chỉ công ty, hoặc xóa công ty khai nhầm. TIMORI ONE lấy đề nghị về và cho các cấp duyệt theo tuyến. Khi Chủ tịch duyệt xong, công ty hoặc tài khoản được tạo, sửa ngay trên TIMORI ONE để dùng lập lệnh chi, thu; kết quả được báo về phần mềm kế toán. Đề nghị bị từ chối thì kế toán sửa và gửi lại thành đề nghị mới.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph KT["Phần mềm kế toán"]
        A["Kế toán lập đề nghị"]
        G["Kế toán sửa, gửi lại thành đề nghị mới"]
    end
    A --> B{"Các cấp duyệt theo tuyến"}
    A -. "Rút lại" .-> R(["Đã rút lại"])
    B -- "Từ chối" --> G
    G --> B
    B -- "Duyệt" --> C{"Chủ tịch duyệt"}
    C -- "Từ chối" --> G
    C -- "Duyệt" --> D(["Công ty, tài khoản dùng được ở cả hai phần mềm"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Công ty mới, Tài khoản tiền mới, Đổi số tài khoản ngân hàng | KTTH → Kế toán trưởng nhóm → CFO → Giám đốc khối → Chủ tịch | `ktth → ktt → cfo → dir → chair` |
| Sửa thông tin công ty, Xóa công ty khai nhầm | Chủ tịch | `chair` |
| Sửa thông tin đối tác đã có | KTTH → Kế toán trưởng nhóm | `ktth → ktt` |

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

**Ghi chú**

- Sơ đồ là tuyến dài nhất. Đề nghị sửa, xóa công ty vào thẳng Chờ Chủ tịch duyệt. Bỏ bước Giám đốc khối thì đi thẳng từ CFO sang Chủ tịch (R3).
- Ở mọi bước đang chờ: người duyệt bước đó hoặc Chủ tịch từ chối được; kế toán rút lại được.
- Đề nghị xóa công ty đã có dữ liệu ở TIMORI ONE → Bị từ chối ngay khi lấy về (R6).
- Ở phần mềm kế toán, đề nghị chỉ có bốn trạng thái: Đang duyệt (kèm tên bước hiện tại), Đã duyệt, Bị từ chối, Đã rút lại.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ KTTH duyệt | Đang chờ KTTH của công ty kiểm tra | `ktth` | lấy đề nghị về (`ingest()`) |
| Chờ Kế toán trưởng duyệt | Đang chờ Kế toán trưởng nhóm | `ktt` | `approve` |
| Chờ CFO duyệt | Đang chờ CFO | `cfo` | `approve` |
| Chờ Giám đốc khối duyệt | Đang chờ Giám đốc khối hoặc Giám đốc được Chủ tịch chỉ định | `dir` | `approve` |
| Chờ Chủ tịch duyệt | Đang chờ Chủ tịch | `chair` | `approve` · lấy đề nghị sửa, xóa công ty về (`ingest()`) · bỏ chỉ định Giám đốc (`set_info`) |
| Đã duyệt | Chủ tịch đã duyệt; công ty, tài khoản đã được tạo hoặc sửa trên TIMORI ONE | `approved` | `approve` |
| Bị từ chối | Một người duyệt đã từ chối; đề nghị kết thúc, kế toán gửi lại thành đề nghị mới | `rejected` | `reject` · tự từ chối khi lấy về (`ingest()`) |
| Kế toán đã rút lại | Người lập đã rút đề nghị ở phần mềm kế toán | `cancelled` | kế toán rút lại (`cancel`), nhận khi lấy về (`ingest()`) |

## 3. Input & Output

**Input** – thông tin kế toán nhập ở phần mềm kế toán:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Mã công ty | Có, với công ty mới | 2–20 ký tự chữ in hoa, số, gạch ngang; không trùng; không đổi được sau này, vì dùng để liên kết hai phần mềm, mã nhân viên và số chứng từ | `code` |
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
| Đề nghị trên TIMORI ONE | Lần đồng bộ danh mục sau khi kế toán lập: theo chu kỳ và mỗi khi phần mềm kế toán báo có thay đổi | Mục Duyệt khai báo, hộp "Chờ tôi duyệt" của người duyệt bước đầu | `master_requests` · `master_sync()` |
| Công ty, tài khoản tiền | Khi Chủ tịch duyệt | Danh mục công ty, tài khoản tiền của TIMORI ONE, đánh dấu đã khóa khai báo | `_apply()` |
| Phân công công ty mới | Khi Chủ tịch duyệt | Người được phân công được giao công ty ở cả hai phần mềm; ở phần mềm kế toán, danh sách người phụ trách được thay bằng danh sách này | `assign_ids` |
| Báo tiến độ, kết quả | Mỗi bước duyệt, từ chối | Phần mềm kế toán cập nhật tên bước, trạng thái và lý do | `push_pending()` |
| Lịch sử | Mỗi thao tác | Ai làm, bước nào, lúc nào, ghi chú; lượt duyệt, từ chối được dùng để đánh giá tốc độ và lỗi (xem HIEUQUA) | `master_request_events` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Chỉ lập được đề nghị khi phần mềm kế toán đã kết nối TIMORI ONE. Chưa kết nối thì Quản trị phần mềm kế toán tạo công ty trực tiếp như trước.
- **R2** Người duyệt (KTTH là kế toán phụ trách công ty):
  - Người lập không duyệt đề nghị của mình.
  - Mỗi người chỉ duyệt một bước của một đề nghị.
  - Chỉ người duyệt của bước hiện tại được duyệt.
  - Bước KTTH, Kế toán trưởng nhóm, Giám đốc khối: người giữ vai trò đó và được giao công ty của đề nghị; với công ty mới là được giao một công ty cùng nhóm. Công ty mới chưa chọn nhóm thì ai giữ vai trò đó cũng duyệt được.
  - Bước Chủ tịch chỉ Chủ tịch duyệt, không ai duyệt thay.
- **R3** Bước Giám đốc khối:
  - Bị bỏ qua khi công ty mới là công ty độc lập (không thuộc nhóm nào) hoặc chưa chọn nhóm; công ty độc lập chưa có Giám đốc phụ trách; hoặc nhóm, công ty chưa có Giám đốc khối nào.
  - Chủ tịch chỉ định một Giám đốc duyệt thì luôn có bước này và chỉ người được chỉ định duyệt. Chỉ định được trước bước Chủ tịch.
- **R4** Từ chối phải ghi lý do. Đề nghị bị từ chối không mở lại được; kế toán sửa rồi gửi lại thành đề nghị mới. Riêng đổi số tài khoản bị từ chối thì không dùng nút Gửi lại, mà sửa lại ở danh sách tài khoản tiền.
- **R5** Công ty mới chỉ phân công được kế toán viên, KTTH, Kế toán trưởng, Giám đốc, nhân viên HCNS đang hoạt động.
- **R6** Thay đổi công ty, tài khoản đã duyệt:
  - Số tài khoản chỉ đổi qua đề nghị đã duyệt. Số mới chỉ khác số cũ ở dấu cách, dấu chấm thì không tính là đổi số.
  - Mỗi tài khoản, mỗi công ty chỉ có một đề nghị đổi số, sửa hoặc xóa đang chờ.
  - Công ty đã phát sinh dữ liệu ở bất kỳ phần mềm nào không xóa được. Đề nghị xóa công ty đã có dữ liệu ở TIMORI ONE bị từ chối ngay khi lấy về, ghi rõ dữ liệu đang có, không chuyển Chủ tịch.
- **R7** Chỉ công ty, tài khoản tiền đã duyệt mới dùng được để lập lệnh chi, thu.
- **R8** Mục Duyệt khai báo cũng nhận đề nghị nhân viên mới và thay đổi hồ sơ nhân viên, theo tuyến riêng của nhân sự (xem HOSONS).

**Edge case**

*Khi lập ở phần mềm kế toán*

- **E1** Xóa công ty đang chờ duyệt → đề nghị công ty được rút lại ngay và công ty bị đánh dấu đã xóa; không cần Chủ tịch duyệt.

*Khi duyệt ở TIMORI ONE*

- **E2** Bước hiện tại chưa có ai giữ vai trò được giao công ty → đề nghị hiện cảnh báo, hướng dẫn tạo tài khoản hoặc giao công ty; đề nghị đứng ở bước đó.
- **E3** Chủ tịch bỏ chỉ định Giám đốc khi đề nghị đang chờ Giám đốc mà công ty không còn Giám đốc khối → đề nghị chuyển thẳng sang Chủ tịch.
- **E4** Hai người cùng vai trò (ví dụ hai CFO) bấm duyệt cùng lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện cả hai lần đều được ghi vào lịch sử; ở bước Chủ tịch, lần thứ hai báo lỗi mã đã có.
- **E5** KTTH, Kế toán trưởng, Giám đốc khối mở danh sách → chỉ nên thấy đề nghị của công ty mình. ⚠ Hiện họ thấy đề nghị của mọi công ty (chỉ Trưởng phòng HCNS bị giới hạn).
- **E6** Có hơn 500 đề nghị → danh sách vẫn phải hiện đủ đề nghị đang chờ. ⚠ Hiện cả hai phần mềm chỉ lấy 500 đề nghị mới nhất.

*Đồng bộ giữa hai phần mềm*

- **E7** Phần mềm kế toán không nhận được kết quả duyệt → TIMORI ONE gửi lại ở lần đồng bộ sau, không mất kết quả.
- **E8** Kế toán rút lại đúng lúc Chủ tịch vừa duyệt → hai phần mềm phải cùng một kết quả. ⚠ Hiện TIMORI ONE đã tạo công ty, tài khoản còn phần mềm kế toán giữ trạng thái đã rút.
- **E9** Chưa bật đồng bộ danh mục từ phần mềm kế toán → TIMORI ONE không lấy đề nghị về, đề nghị đứng ở Đang duyệt bên phần mềm kế toán.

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

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Hệ thống (phần mềm Kế toán)** | |
| └ Đề nghị khai báo mới | Lập đề nghị công ty mới, tài khoản tiền mới, sửa, xóa công ty; rút lại, gửi lại |
| **Danh mục (phần mềm Kế toán)** | |
| └ Tài khoản ngân hàng, quỹ | Đề nghị đổi số tài khoản; xem tài khoản chờ duyệt |
| **Hệ thống (TIMORI ONE)** | |
| ├ Duyệt khai báo › tab Chờ tôi duyệt | Duyệt, từ chối; đổi nhóm, vai trò; chỉ định Giám đốc; phân công |
| └ Duyệt khai báo › tab Đang duyệt, Đã xong | Xem |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập đề nghị | Kế toán viên (phần mềm Kế toán) | Quyền Kế toán viên trở lên ở phần mềm Kế toán; được giao VHS | test.ketoan |
| KTTH duyệt | KTTH | Được giao VHS | test.ktth |
| Kế toán trưởng nhóm duyệt | Kế toán trưởng nhóm | Được giao VHS | test.kttruong |
| CFO duyệt | Giám đốc tài chính (CFO) | – | test.cfo |
| Giám đốc khối duyệt | Giám đốc | Được giao VHS; VHS thuộc nhóm có Giám đốc khối | test.giamdoc |
| Chủ tịch duyệt bước cuối | Chủ tịch | Không ai duyệt thay | test.chutich |
| Người chỉ xem | Kiểm soát nội bộ | – | test.ksnb |

**Kịch bản thử nhanh:**

1. Đăng nhập test.ketoan ở phần mềm Kế toán (http://localhost:10086), chọn công ty VHS → Hệ thống › Đề nghị khai báo mới → "+ Đề nghị tài khoản tiền mới" → Quỹ tiền mặt, mã ví dụ TEST-QUY → gửi. Mong đợi: quỹ được ghi ở trạng thái chờ duyệt.
2. Chờ TIMORI ONE lấy đề nghị về (lần đồng bộ danh mục kế tiếp). Đăng nhập test.ktth ở TIMORI ONE → Hệ thống › Duyệt khai báo › tab Chờ tôi duyệt → duyệt. Mong đợi: đề nghị chuyển Chờ Kế toán trưởng duyệt; phần mềm Kế toán hiện đúng bước.
3. Lần lượt test.kttruong, test.cfo, test.giamdoc duyệt. test.ksnb mở Tổng quan › Theo dõi luồng duyệt thấy đề nghị đang ở bước nào.
4. test.chutich duyệt. Mong đợi: đề nghị ở tab Đã xong; quỹ TEST-QUY chọn được khi lập chứng từ của VHS; phần mềm Kế toán chuyển quỹ sang đã duyệt.
5. Thử từ chối: test.ketoan lập một đề nghị khác, test.ktth từ chối kèm lý do. Mong đợi: phần mềm Kế toán hiện Bị từ chối; test.ketoan sửa và gửi lại thành đề nghị mới.
