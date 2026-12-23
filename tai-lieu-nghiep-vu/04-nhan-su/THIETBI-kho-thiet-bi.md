# Kho thiết bị `THIETBI`

> **Căn cứ:** Quy định Chủ tịch ngày 14/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/equipment.py` (phần kế toán phân loại: `Timori-ke-toan-app/equipclass.mjs`) · **Cập nhật:** 22/12/2026

**Mô tả:** Phòng HCNS quản lý hiện vật thiết bị, công cụ dụng cụ của các công ty: cái nào, số serial, đang ở kho hay ai giữ, tình trạng và lịch sử. Nhân viên lập phiếu đề xuất cấp phát, mượn hoặc thuê; phiếu được duyệt theo tuyến rồi HCNS cấp, người nhận xác nhận đã nhận; khi nghỉ việc hoặc hết hạn, HCNS thu hồi. Phiếu thuê đồng thời là đề nghị thanh toán tiền thuê. Giá trị sổ sách (nguyên giá, phân bổ, khấu hao) do kế toán quản lý: ở phần mềm kế toán, kế toán quyết định ghi nhận từng thiết bị là tài sản cố định, công cụ dụng cụ hay chi phí một lần, rồi báo mã thẻ về Kho thiết bị.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên lập phiếu cấp phát / mượn"] --> B{"Duyệt theo tuyến"}
    H["HCNS lập phiếu bổ sung cho nhân viên"] --> B
    B -- "Không duyệt" --> Z(["Kết thúc"])
    B -- "Duyệt" --> C["HCNS cấp thiết bị"]
    N["HCNS khai nhân viên mới kèm bộ gợi ý"] --> C
    C --> D["Người nhận xác nhận đã nhận"]
    D --> E["HCNS thu hồi về kho"]
    E --> Z
    E -- "Hỏng / mất" --> X["HCNS đề xuất thanh lý / báo mất"]
    X --> Y{"Giám đốc khối / Chủ tịch"}
    Y -- "Không duyệt" --> Z
    T["Nhân viên lập phiếu thuê kèm báo giá"] --> P
    subgraph PR["Đề nghị tạm ứng / thanh toán"]
        P{"Duyệt đề nghị thanh toán"}
    end
    P -- "Duyệt" --> R["Nhân viên nhận thiết bị thuê"]
    R --> S["Nhân viên trả bên cho thuê"]
    S --> Z
    I["HCNS nhập kho"] --> K
    subgraph KT["Phần mềm kế toán"]
        K["Kế toán viên chọn cách ghi nhận"] --> L{"Kế toán trưởng, khi từ 30 triệu"}
        L -- "Không duyệt" --> K
        G["Kế toán ghi giảm thẻ"]
    end
    L -- "Duyệt" --> Z
    Y -- "Duyệt" --> G
    G --> Z
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Nhân viên tự đề xuất | Trưởng bộ phận → Giám đốc khối → Trưởng phòng HCNS | `head → dir → hrh` |
| Nhân viên tự đề xuất, cấp trên trực tiếp là Giám đốc khối hoặc Chủ tịch (hoặc chưa có cấp trên) | Giám đốc khối → Trưởng phòng HCNS | `dir → hrh` |
| Giám đốc khối tự đề xuất | Chủ tịch → Trưởng phòng HCNS | `chair → hrh` |
| Nhân viên HCNS lập phiếu bổ sung cho nhân viên | Trưởng phòng HCNS | `hrh` |
| Trưởng phòng HCNS lập phiếu bổ sung cho nhân viên | Giám đốc khối của công ty | `dir` |
| Phiếu kèm hồ sơ nhân viên mới; phiếu do Chủ tịch lập | Không cần duyệt thêm | – |
| Phiếu thuê | Theo tuyến của đề nghị thanh toán (xem PAYREQ) | `pay` |

## 2. Sơ đồ trạng thái

### 2.1. Phiếu đề xuất

```mermaid
stateDiagram-v2
    state "Chờ Trưởng bộ phận" as head
    state "Chờ Giám đốc khối" as dir
    state "Chờ HCNS duyệt và cấp" as hrh
    state "Theo đề nghị thanh toán" as pay
    state "Đã duyệt – chờ cấp" as approved
    state "Đã cấp đủ" as done
    state "Không duyệt" as rejected
    state "Đã rút lại" as cancelled
    [*] --> head: Lập phiếu
    head --> dir: Duyệt
    dir --> hrh: Duyệt
    hrh --> approved: Duyệt
    approved --> done: HCNS cấp đủ
    [*] --> pay: Lập phiếu thuê
    pay --> approved: Đề nghị thanh toán duyệt xong
    hrh --> rejected: Không duyệt
    head --> cancelled: Rút lại
    done --> [*]
```

**Ghi chú**

- Sơ đồ vẽ tuyến dài nhất. Tuyến khác bắt đầu ở bước đầu tiên của tuyến đó; phiếu không cần duyệt vào thẳng Đã duyệt – chờ cấp.
- Có thêm bước Chờ Chủ tịch khi Giám đốc khối tự đề xuất hoặc công ty chưa có Giám đốc khối.
- Ở mọi bước đang chờ, người duyệt không duyệt được và người lập rút lại được.
- Phiếu thuê: thành Đã rút lại khi đề nghị thanh toán bị hủy; thành Đã cấp đủ khi nhân viên bấm Đã nhận thiết bị thuê.
- Gia hạn ngày trả thiết bị mượn là một phiếu mượn mới, đi lại tuyến; duyệt xong thì thành Đã cấp đủ ngay và hạn trả được đổi.
- HCNS đóng phiếu khi chưa cấp đủ → Đã cấp đủ.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ Trưởng bộ phận | Đang chờ cấp trên trực tiếp của người lập | `head` | `create_request()` |
| Chờ Giám đốc khối | Đang chờ Giám đốc khối của công ty | `dir` | `create_request()` · `approve` |
| Chờ Chủ tịch | Đang chờ Chủ tịch | `chair` | `create_request()` · `approve` |
| Chờ HCNS duyệt và cấp | Đang chờ Trưởng phòng HCNS duyệt | `hrh` | `create_request()` · `approve` |
| Theo đề nghị thanh toán | Phiếu thuê đang đi theo đề nghị thanh toán; trạng thái hiện theo đề nghị đó | `pay` | `create_request()` (phiếu thuê) |
| Đã duyệt – chờ cấp | Đã duyệt xong; HCNS cấp (hoặc nhân viên nhận thiết bị thuê) | `approved` | `approve` · `create_request()` (không cần duyệt) · `_sync_pay()` (đề nghị thanh toán duyệt xong) |
| Đã cấp đủ | Đã cấp hết các dòng, hoặc HCNS đã đóng phiếu, hoặc đã gia hạn xong | `done` | `fulfil` · `receive` (phiếu thuê) · `approve` (phiếu gia hạn) |
| Không duyệt | Người duyệt không đồng ý, có ghi lý do | `rejected` | `reject` |
| Đã rút lại | Người lập rút phiếu, hoặc đề nghị thanh toán của phiếu thuê bị hủy | `cancelled` | `cancel` · `_sync_pay()` (đề nghị thanh toán bị hủy) |

### 2.2. Thiết bị

```mermaid
stateDiagram-v2
    state "Trong kho" as stock
    state "Dùng chung tại phòng" as shared
    state "Đang cấp phát" as assigned
    state "Đang sửa / bảo hành" as repair
    state "Hỏng chờ thanh lý" as broken
    state "Chờ duyệt thanh lý" as dispose_wait
    state "Chờ kế toán ghi giảm" as dispose_acc
    state "Đã thanh lý" as disposed
    [*] --> stock: Nhập kho
    stock --> assigned: Cấp
    assigned --> stock: Thu hồi, dùng tốt
    assigned --> broken: Thu hồi, hỏng
    stock --> shared: Gán cho phòng
    stock --> repair: Gửi sửa
    repair --> stock: Sửa xong
    broken --> dispose_wait: Đề xuất thanh lý
    dispose_wait --> dispose_acc: Duyệt, có thẻ kế toán
    dispose_wait --> disposed: Duyệt, chưa có thẻ
    dispose_acc --> disposed: Kế toán ghi giảm
    disposed --> [*]
```

**Ghi chú**

- Sơ đồ vẽ thiết bị theo từng chiếc. Thiết bị theo số lượng (chuột, ghế…) luôn ở Trong kho; cấp, thu hồi chỉ làm giảm, tăng số lượng tồn.
- Thu hồi mà mất → Mất; HCNS báo mất rồi chờ duyệt như thanh lý.
- Gửi sửa được cả khi đang dùng chung, đang cấp hoặc đã hỏng; sửa xong quay về trạng thái trước đó.
- Không duyệt thanh lý → về trạng thái trước khi đề xuất.
- Thiết bị thuê khi trả → Đã trả bên cho thuê.
- Dòng đồng bộ từ thẻ kế toán mà không phải hiện vật → HCNS đánh dấu Không phải thiết bị (E10).
- Ngoài trạng thái hiện vật, mỗi thiết bị có một tình trạng ghi sổ: Chờ kế toán phân loại, Đã có thẻ (kèm mã thẻ), Chi phí một lần. Thiết bị thuê không ghi sổ.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Trong kho | Chưa cấp cho ai; với thiết bị theo số lượng là còn tồn trong kho | `stock` | `save_item()` · `import` · `adopt` · `return` (dùng tốt) · `repair_done` · `dispose_no` · `unvoid` |
| Dùng chung tại phòng | Gán cho một phòng ban (máy in, máy chiếu phòng họp), không cấp cho cá nhân | `shared` | `save_item()` (chọn phòng) · `repair_done` |
| Đang cấp phát | Một người đang giữ (cấp phát, mượn hoặc thuê) | `assigned` | `fulfil` · `give` (Chủ tịch) · `transfer` · `receive` (thiết bị thuê) · `repair_done` |
| Đang sửa / bảo hành | Đã gửi sửa | `repair` | `repair` |
| Hỏng chờ thanh lý | Thu hồi về trong tình trạng hỏng | `broken` | `return` (hỏng) |
| Mất | Thu hồi ghi nhận mất | `lost` | `return` (mất) |
| Chờ duyệt thanh lý | HCNS đã đề xuất thanh lý hoặc báo mất, chờ Chủ tịch / Giám đốc khối duyệt | `dispose_wait` | `dispose` · `lost` |
| Chờ kế toán ghi giảm | Đã duyệt thanh lý; thiết bị có thẻ kế toán, chờ kế toán ghi giảm thẻ | `dispose_acc` | `dispose_ok` |
| Đã thanh lý | Xong thanh lý | `disposed` | `dispose_ok` (chưa có thẻ) · `acc_disposed()` |
| Đã trả bên cho thuê | Thiết bị thuê đã trả | `returned_vendor` | `return` (thiết bị thuê) |
| Không phải thiết bị | Dòng đồng bộ từ thẻ kế toán nhưng không phải hiện vật (bảo hiểm, tiền thuê trả trước…); chỉ hiện khi lọc riêng | `void` | `void` |

## 3. Input & Output

**Input** – thông tin thiết bị HCNS khai:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tên thiết bị | Có | Tối đa 200 ký tự | `name` |
| Công ty sở hữu | Có | Công ty có trong danh mục | `company_id` |
| Loại | Không | Một trong: Máy tính, Màn hình, Máy in / scan, Điện thoại / máy tính bảng, Thiết bị mạng, Thiết bị phòng họp, Bàn ghế tủ, Phụ kiện, Công cụ dụng cụ, Bảo hộ lao động, Khác (mặc định) | `category` |
| Cách theo dõi | Không | Theo từng chiếc (mặc định) hoặc theo số lượng. Không đổi được sau khi nhập, trừ dòng đồng bộ từ kế toán chưa rà và chưa cấp cho ai | `track` |
| Số lượng | Khi theo số lượng | Lớn hơn 0 khi nhập kho; sửa số lượng tồn được ghi vào lịch sử kèm lý do | `qty` |
| Số serial | Không | Không trùng với thiết bị khác (không phân biệt hoa thường) | `serial` |
| Mã thiết bị | Không | Bỏ trống thì phần mềm cấp theo dạng TB-[mã công ty]-[số thứ tự 4 chữ số]; không trùng | `code` |
| Cấu hình, vị trí, ghi chú | Không | Tối đa 500 / 200 / 500 ký tự | `spec` · `location` · `note` |
| Ngày mua, ngày hết bảo hành | Không | Ngày hợp lệ | `buy_date` · `warranty_end` |
| Giá mua | Không | Chỉ người được xem giá mới thấy (xem Phân quyền); kế toán cần giá mua để mở thẻ | `cost` |
| Phòng dùng chung | Không | Chỉ thiết bị theo từng chiếc; đổi phòng phải thu hồi về kho trước | `dept_id` |
| Mã thẻ kế toán | Không | Chỉ nhận khi là thẻ đang dùng bên phần mềm kế toán của đúng công ty; thông thường để trống | `acc_code` |

**Input** – thông tin trên phiếu đề xuất:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Loại phiếu | Có | Cấp phát, Mượn hoặc Thuê (xem bảng Theo loại) | `kind` |
| Người nhận | Khi HCNS lập cho người khác | Người đang làm việc; phiếu tự đề xuất thì là chính người lập | `user_id` |
| Các món | Có, ít nhất 1 dòng | Mỗi dòng gồm tên, loại, số lượng (tối thiểu 1) | `lines` |
| Lý do / mục đích | Có | Tối đa 1.000 ký tự; phiếu kèm hồ sơ nhân viên mới tự ghi "Trang bị cho nhân viên mới" | `reason` |
| Công ty | Không | Mặc định là công ty ký hợp đồng lao động của người nhận | `company_id` |
| Ngày cần | Không | Ngày hợp lệ | `need_date` |
| Ngày trả | Với Mượn và Thuê | Không ở quá khứ | `due_date` |

**Theo loại** – điểm khác nhau giữa ba loại phiếu:

| | Cấp phát | Mượn | Thuê |
|---|---|---|---|
| Mã loại | `assign` | `borrow` | `rent` |
| Số phiếu bắt đầu bằng | CP | MU | TH |
| Thông tin bắt buộc thêm | – | Ngày trả | Ngày trả, đơn vị cho thuê, số tiền thuê, báo giá đính kèm. Tài khoản nhận tiền và hình thức chi không bắt buộc |
| Ai lập được | Nhân viên cho mình; HCNS cho người khác | Nhân viên cho mình; HCNS cho người khác | Chỉ chính nhân viên sử dụng |
| Tuyến duyệt | Bảng Các trường hợp | Bảng Các trường hợp | Tuyến của đề nghị thanh toán |
| Kết quả | HCNS cấp thiết bị trong kho | HCNS cấp thiết bị trong kho, kèm ngày trả | Đề nghị thanh toán trả bên cho thuê; thiết bị thuê ghi vào kho khi nhân viên nhận |
| Gia hạn | Không cần | Phiếu gia hạn đi lại tuyến duyệt | Lập phiếu thuê mới kèm báo giá |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Số phiếu | Khi lập | Dạng [CP / MU / TH]-[năm tháng]-[số thứ tự 4 chữ số] | `no` |
| Đề nghị thanh toán tiền thuê | Khi lập phiếu thuê | Đề nghị Thanh toán đứng tên nhân viên, người nhận tiền là bên cho thuê, kèm báo giá; gửi duyệt ngay | `payreq.create()` |
| Lượt cấp phát | Khi HCNS cấp, khi nhân viên nhận thiết bị thuê | Ghi người giữ, số lượng, hình thức, ngày trả; chờ người nhận bấm "Đã nhận" (thiết bị thuê tự ghi đã nhận) | `equip_assigns` |
| Thông báo | Khi phiếu chờ duyệt, duyệt xong, không duyệt; khi được cấp; khi thu hồi hỏng / mất; khi chờ duyệt thanh lý | Người duyệt bước tiếp theo; người lập và người nhận; HCNS; Trưởng phòng HCNS, Chủ tịch, Giám đốc khối, Kế toán trưởng | `_notify()` |
| Nhắc trong bản tin | Hằng ngày | Người giữ: thiết bị chưa bấm đã nhận, sắp đến hạn trả (3 ngày) hoặc quá hạn. HCNS: phiếu chờ cấp, thiết bị quá hạn trả, thiết bị hết bảo hành trong 30 ngày | `digest_lines()` |
| Tổng quan kho | Khi mở | Số thiết bị theo trạng thái và loại; sắp hết bảo hành (60 ngày); chưa bấm đã nhận; quá hạn, sắp đến hạn trả (7 ngày); người nghỉ việc chưa thu hồi đủ; phiếu chờ cấp; chờ duyệt thanh lý; chờ kế toán phân loại, chờ ghi giảm | `overview()` |
| Danh sách nghỉ việc chưa thu hồi đủ | Liên tục | Người đã nghỉ, đã được khai ngày nghỉ, hoặc đang làm thủ tục nghỉ việc theo đơn mà còn giữ thiết bị | `leavers()` |
| Chặn chốt bảng lương | Khi chốt bảng lương | Bảng lương có người đã nghỉ (hoặc đã được khai ngày nghỉ) còn giữ thiết bị thì báo lỗi và không chốt được | `leaver_block()` |
| Đối chiếu với kế toán | Khi mở tab Đối chiếu kế toán | Thẻ bên kế toán chưa có hiện vật trong kho (gợi ý thẻ thuộc nhóm dụng cụ quản lý hoặc có tên giống thiết bị văn phòng); hiện vật gắn mã thẻ không còn hoặc đã ghi giảm bên kế toán | `accounting_gap()` |
| Hàng chờ cho phần mềm kế toán | Khi phần mềm kế toán hỏi | Thiết bị chờ phân loại (kèm giá mua, ngày mua, số lượng, người giữ) và thiết bị chờ ghi giảm thẻ | `acc_pending()` |
| Thẻ tài sản / công cụ dụng cụ | Khi phân loại xong, *ở phần mềm kế toán* | Thẻ mới bên phần mềm kế toán, ghi chú mã thiết bị; mã thẻ báo về Kho thiết bị. Phân loại không sinh bút toán: nguyên giá hạch toán bằng chứng từ mua | `equip_class` · `assets.create()` |
| Vị trí thẻ cho kế toán | Khi phần mềm kế toán hỏi | Mỗi thẻ đang ở đâu, trạng thái, ai giữ (không gửi giá trị) | `export_for_accounting()` |
| Biên bản kiểm kê | Khi HCNS lưu kiểm kê | Danh sách thiết bị có / không thấy theo công ty; ghi vào lịch sử từng thiết bị | `equip_counts` |
| Lịch sử | Mỗi thao tác | Lịch sử thiết bị và lịch sử phiếu | `equip_events` |

## 4. Quy tắc & Edge case

**Quy tắc**

*Phiếu và cấp phát*

- **R1** HCNS chỉ cấp thiết bị theo phiếu đã duyệt. Thiết bị nhân viên đã giữ từ trước cũng phải lập phiếu "Bổ sung cho nhân viên". Chỉ Chủ tịch được cấp không qua phiếu.
  - HCNS chọn thiết bị trong kho cho từng dòng của phiếu. Cấp từng phần được; dòng chưa có hàng đánh dấu "chờ mua".
  - HCNS đóng được phiếu khi chưa cấp đủ; lý do ghi vào lịch sử.
- **R2** Tuyến duyệt phiếu cấp phát / mượn:
  - Trưởng bộ phận là cấp trên trực tiếp của người lập (TOCHUC-R2), xác định lúc lập phiếu.
  - Công ty chưa có Giám đốc khối thì Chủ tịch duyệt thay ở bước Giám đốc khối.
  - Bỏ bước Trưởng phòng HCNS khi người lập là HCNS hoặc không có Trưởng phòng HCNS nào khác.
  - Người lập không duyệt phiếu của mình. Chỉ người giữ bước hiện tại hoặc Chủ tịch duyệt hoặc không duyệt; Chủ tịch duyệt ở bất kỳ bước nào, phiếu vẫn đi tiếp các bước còn lại.
  - Không duyệt phải ghi lý do.
- **R3** Khi HCNS khai nhân viên mới, HCNS chọn bộ gợi ý theo vị trí (danh sách món mặc định cho Nhân viên văn phòng, Kế toán, Kỹ sư / hiện trường, Quản lý; HCNS sửa được), thêm bớt món được. Hồ sơ nhân viên được duyệt thì phiếu cấp phát sẵn sàng để cấp.
- **R4** Thuê:
  - Phiếu thuê chỉ do chính nhân viên sử dụng lập. HCNS lập cho người khác thì bị chặn.
  - Lập phiếu thuê thì phần mềm lập ngay đề nghị thanh toán và gửi duyệt.
  - Đề nghị thanh toán duyệt xong, thiết bị thuê được ghi vào kho do chính nhân viên giữ tới ngày trả. Trách nhiệm gắn với nhân viên đó cho tới khi trả bên cho thuê.
  - Người thuê hoặc HCNS xác nhận đã nhận thiết bị thuê và đã trả bên cho thuê.
- **R5** Với thiết bị HCNS cấp, chỉ người nhận mới bấm được "Đã nhận".
- **R6** Điều kiện cấp:
  - Một chiếc chỉ cấp được khi đang Trong kho; thiết bị dùng chung phải bỏ gán phòng trước.
  - Thiết bị theo số lượng chỉ cấp được khi còn đủ tồn; không đủ thì bị chặn và cho biết số còn trong kho.
  - Không cấp cho người đã nghỉ hoặc bị khóa tài khoản.
  - Thiết bị đang chờ kế toán phân loại vẫn cấp được.

*Kho và thanh lý*

- **R7** Thu hồi trong tình trạng hỏng hoặc mất phải ghi rõ tình trạng. Thiết bị theo số lượng thu hồi hỏng / mất thì số tồn không tăng lại, chỉ ghi vào lịch sử.
- **R8** Thiết bị phải được thu hồi về kho trước khi đề xuất thanh lý hoặc báo mất; đề xuất phải ghi lý do.
- **R9** Chỉ thiết bị theo từng chiếc mới điều chuyển trực tiếp sang người khác; thiết bị theo số lượng phải thu hồi rồi cấp lại. Điều chuyển cho người công ty khác công ty sở hữu vẫn được; phần mềm báo KTTH (kế toán phụ trách) công ty sở hữu và Chủ tịch rằng nếu chuyển hẳn tài sản thì cần hóa đơn / biên bản điều chuyển tài sản.

*Ghi sổ kế toán*

- **R10** Kế toán quyết định ghi nhận là tài sản cố định (tài khoản 211), công cụ dụng cụ (tài khoản 242) hay chi phí một lần (ghi thẳng chi phí, không mở thẻ). HCNS chỉ khai hiện vật và giá mua; không chọn loại, không sửa mã thẻ. Thẻ kế toán nối với hiện vật bằng mã thẻ.
- **R11** *Ở phần mềm kế toán:* thiết bị có giá một chiếc từ ngưỡng trở lên (hiện là 30 triệu đồng, đặt ở phần mềm kế toán; lô theo số lượng thì lấy giá mua chia số lượng) phải được Kế toán trưởng duyệt cách ghi nhận.
  - Dưới ngưỡng, hoặc Kế toán trưởng tự phân loại: thực hiện ngay.
  - Mỗi thiết bị chỉ một đề xuất đang chờ duyệt; đề xuất thứ hai bị chặn.
  - Kế toán trưởng không duyệt phải ghi lý do; thiết bị vẫn ở hàng chờ để phân loại lại.
- **R12** *Ở phần mềm kế toán:* ghi nhận tài sản cố định hoặc công cụ dụng cụ cần thiết bị đã có giá mua; ghi nhận chi phí một lần phải ghi lý do.
- **R13** Phần mềm không tự đưa thẻ kế toán vào kho; HCNS chọn những thẻ mình quản lý. Đồng bộ tự động chỉ cập nhật giá mua của thiết bị đã gắn thẻ theo nguyên giá bên kế toán, tối đa 10 phút một lần khi mở Tổng quan kho.

*Nghỉ việc*

- **R14** Người đã nghỉ việc hoặc đã được khai ngày nghỉ mà còn giữ thiết bị thì bảng lương có người đó không chốt được, cho tới khi HCNS ghi nhận thu hồi đủ (kể cả hỏng / mất). Người đang làm thủ tục nghỉ việc theo đơn chỉ hiện ở danh sách chưa thu hồi, không chặn chốt lương; HCNS chỉ xác nhận hồ sơ nghỉ việc khi đã thu hồi hết (xem NGHIVIEC).

**Edge case**

*Khi lập và duyệt phiếu*

- **E1** Lập phiếu thuê mà bên cho thuê chưa có trong danh mục phần mềm kế toán, hoặc đang có hợp đồng mua còn hiệu lực → đề nghị thanh toán không gửi được, phần mềm báo ngay và không lưu phiếu dở dang (xem PAYREQ).
- **E2** Đề nghị thanh toán của phiếu thuê bị trả lại → phiếu thuê vẫn ở Theo đề nghị thanh toán; nhân viên sửa đề nghị thanh toán rồi gửi lại.
- **E3** Trưởng bộ phận ghi trên phiếu nghỉ việc hoặc bị khóa sau khi phiếu được lập → chỉ Chủ tịch duyệt thay được. ⚠ Hiện không báo cho ai biết phiếu đang bị kẹt.
- **E4** Công ty ghi trên phiếu cấp phát / mượn → phải là công ty của người nhận và đang hoạt động. ⚠ Hiện chưa kiểm tra, nên tuyến Giám đốc khối có thể đi theo công ty khác.
- **E5** Hai phiếu cùng loại lập cùng lúc trong một tháng → phải có số khác nhau. ⚠ Hiện vẫn có thể trùng số.
- **E6** Có hơn 500 phiếu → mục "Chờ tôi duyệt" và danh sách phiếu vẫn phải hiện đủ. ⚠ Hiện chỉ lấy 500 phiếu mới nhất rồi mới lọc, trong khi số đếm trên menu đếm đủ, nên số đếm và danh sách có thể lệch.

*Khi cấp, thu hồi*

- **E7** Hai nhân viên HCNS cùng cấp một chiếc thiết bị một lúc cho hai phiếu → chỉ một lần cấp có hiệu lực. ⚠ Hiện một chiếc có thể có hai lượt cấp đang mở.
- **E8** Thu hồi hỏng / mất của người đang nghỉ việc → thông báo ghi rõ còn bao nhiêu món chưa thu hồi.

*Nối với phần mềm kế toán*

- **E9** HCNS tự nhập một thiết bị, kế toán cũng đã có thẻ và HCNS đưa thẻ đó vào kho → có hai dòng cho một hiện vật. HCNS gộp: thiết bị HCNS nhập nhận mã thẻ, dòng đưa từ thẻ (chưa cấp cho ai) bị xoá.
- **E10** Thẻ kế toán không phải hiện vật (bảo hiểm, tiền thuê trả trước) đã vào kho → HCNS đánh dấu Không phải thiết bị. Chỉ đánh dấu được dòng đưa từ thẻ, đang trong kho và chưa cấp cho ai.
- **E11** *Ở phần mềm kế toán:* đã mở thẻ nhưng không báo được mã thẻ về Kho thiết bị (lỗi mạng) → lần mở hàng chờ sau gửi lại. ⚠ Hiện nếu gửi lại vẫn lỗi, kế toán có thể phân loại lần nữa và mở thẻ thứ hai cho cùng một hiện vật.
- **E12** Kế toán ghi giảm một thẻ mà hiện vật vẫn đang được quản lý (chưa duyệt thanh lý) → phần mềm báo HCNS kiểm tra hiện vật; đã thanh lý thật thì HCNS đề xuất thanh lý ở Kho thiết bị.
- **E13** Phần mềm kế toán chưa kết nối hoặc đang lỗi → tab Đối chiếu kế toán báo chưa lấy được danh sách thẻ; kho vẫn dùng bình thường, thiết bị mới vẫn ở Chờ kế toán phân loại.
- **E14** Tệp Excel nạp thiết bị (theo mẫu) có dòng lỗi (thiếu tên, sai mã công ty, trùng serial…) → các dòng đúng vẫn được nạp; phần mềm liệt kê các dòng lỗi (tối đa 50 dòng).

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Mọi nhân viên | Xem thiết bị mình đang giữ và phiếu của mình; lập phiếu cấp phát, mượn, thuê cho mình; rút phiếu đang chờ; bấm "Đã nhận"; đề xuất gia hạn thiết bị mượn; với thiết bị thuê: xác nhận đã nhận và đã trả bên cho thuê | – |
| Trưởng bộ phận | Duyệt hoặc không duyệt ở bước Trưởng bộ phận; xem thiết bị cấp dưới đang giữ và phiếu của cấp dưới | `head_id` |
| Giám đốc khối | Duyệt phiếu ở bước Giám đốc khối; duyệt thanh lý / báo mất của công ty mình; xem kho các công ty mình phụ trách, có giá mua | `director` |
| Nhân viên HCNS | Nhập, sửa, nạp Excel thiết bị; cấp theo phiếu đã duyệt; thu hồi; điều chuyển; gửi sửa; đề xuất thanh lý / báo mất; kiểm kê; sửa bộ gợi ý theo vị trí; lập phiếu bổ sung cho nhân viên; chọn thẻ kế toán đưa vào kho, gộp dòng trùng, đánh dấu không phải thiết bị, chạy đồng bộ; xem tất cả, có giá mua | `hr` |
| Trưởng phòng HCNS | Như nhân viên HCNS; duyệt ở bước HCNS | `hr_head` |
| Chủ tịch | Mọi quyền của HCNS; cấp không qua phiếu; duyệt ở bất kỳ bước nào; duyệt thanh lý / báo mất | `chairman` |
| KTTH, Kế toán trưởng nhóm, Kế toán viên | Xem kho, có giá mua; xem đối chiếu kế toán; chạy đồng bộ | `chief_accountant` · `group_chief` · `accountant` |
| CFO, Kiểm soát nội bộ | Xem kho, có giá mua; xem đối chiếu kế toán | `cfo` · `auditor` |
| Quản trị hệ thống (IT) | Xem kho, không thấy giá mua, không xem đối chiếu kế toán | `admin` |
| Kế toán viên *(phần mềm kế toán)* | Chọn cách ghi nhận cho thiết bị chờ phân loại của công ty mình; dưới ngưỡng thực hiện ngay, từ ngưỡng lưu thành đề xuất | `ketoan` |
| Kế toán trưởng, Admin *(phần mềm kế toán)* | Duyệt hoặc không duyệt đề xuất phân loại từ ngưỡng; tự phân loại thì thực hiện ngay | `ktt` · `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Công việc & Nghỉ phép** | |
| └ Công cụ dụng cụ › tab Của tôi, Chờ tôi duyệt | Lập phiếu cấp phát, mượn, thuê; rút phiếu; Đã nhận; gia hạn; duyệt, không duyệt phiếu của cấp dưới |
| **Nhân sự** | |
| ├ Kho thiết bị › tab Tổng quan kho, Thiết bị, Phiếu đề xuất | Nhập kho, nạp Excel, cấp theo phiếu, thu hồi, điều chuyển, gửi sửa, đề xuất thanh lý / báo mất; xem kho có giá mua |
| ├ Kho thiết bị › tab Của tôi, Chờ tôi duyệt | Duyệt, không duyệt phiếu; duyệt thanh lý / báo mất |
| └ Kho thiết bị › tab Nghỉ việc chưa thu hồi, Kiểm kê, Đối chiếu kế toán, Bộ gợi ý theo vị trí | Thu hồi của người nghỉ việc, kiểm kê, đối chiếu thẻ kế toán, gộp dòng trùng, sửa bộ gợi ý |
| **TSCĐ & Tiền lương** *(phần mềm Kế toán)* | |
| └ Tài sản cố định, CCDC | Phân loại, duyệt phân loại; ghi giảm thẻ đã duyệt thanh lý |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập phiếu, người nhận thiết bị | Nhân viên | Có cấp trên trực tiếp là trưởng phòng | test.nhanvien |
| Duyệt bước Trưởng bộ phận | Nhân viên (là trưởng phòng) | Cấp trên trực tiếp của người lập | test.truongbp |
| Duyệt bước Giám đốc khối; duyệt thanh lý / báo mất | Giám đốc khối | Được giao công ty sở hữu thiết bị (VHS) | test.giamdoc |
| Duyệt bước Trưởng phòng HCNS | Trưởng phòng HCNS | Không phải người lập | test.truonghcns |
| Nhập kho, cấp, thu hồi, đề xuất thanh lý | Nhân viên HCNS | Được giao công ty (VHS) | test.hcns |
| Duyệt phiếu của Giám đốc khối; duyệt ở mọi bước | Chủ tịch | – | test.chutich |
| Phân loại thiết bị ở phần mềm Kế toán | Kế toán viên | Quyền "Kế toán viên" ở phần mềm Kế toán, công ty VHS | test.ketoan |
| Duyệt phân loại từ 30 triệu ở phần mềm Kế toán | KTTH hoặc Kế toán trưởng nhóm | Quyền "Kế toán trưởng" ở phần mềm Kế toán | test.ktth |
| Xem kho không có giá mua | Quản trị hệ thống | – | test.it |

**Kịch bản thử nhanh:**

1. Chuẩn bị: đăng nhập test.hcns → Nhân sự › Kho thiết bị › tab Thiết bị → thêm một máy tính xách tay của VHS, có serial và giá mua 35 triệu đồng (kho local chưa có thiết bị nào).
2. Đăng nhập test.nhanvien → Công việc & Nghỉ phép › Công cụ dụng cụ → Đề xuất cấp phát / mượn / thuê → chọn cấp phát một máy tính xách tay → gửi.
3. Đăng nhập lần lượt test.truongbp (Công cụ dụng cụ › tab Chờ tôi duyệt), test.giamdoc rồi test.truonghcns (Kho thiết bị › tab Chờ tôi duyệt) → Duyệt.
4. Đăng nhập test.hcns → Kho thiết bị › tab Phiếu đề xuất → cấp máy vừa nhập cho phiếu. Đăng nhập test.nhanvien → Công cụ dụng cụ › tab Của tôi → Đã nhận.
5. Đăng nhập phần mềm Kế toán bằng test.ketoan → TSCĐ & Tiền lương › Tài sản cố định, CCDC → chọn ghi nhận máy là tài sản cố định → lưu thành đề xuất (vì từ 30 triệu). Đăng nhập test.ktth ở phần mềm Kế toán → duyệt. Kết quả: thiết bị bên Kho thiết bị có mã thẻ kế toán.
6. Đăng nhập test.hcns → thu hồi máy về kho, ghi tình trạng "Dùng tốt". Kết quả: thiết bị trở về "Trong kho", test.nhanvien không còn giữ thiết bị.
