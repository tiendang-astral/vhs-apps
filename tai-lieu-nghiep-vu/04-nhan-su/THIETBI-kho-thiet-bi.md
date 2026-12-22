# Kho thiết bị `THIETBI`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 14/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/equipment.py` (phần kế toán phân loại: `Timori-ke-toan-app/equipclass.mjs`) · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Phòng HCNS quản lý hiện vật thiết bị, công cụ dụng cụ của các công ty: cái nào, số serial, đang ở kho hay ai giữ, tình trạng và lịch sử. Nhân viên lập phiếu đề xuất cấp phát, mượn hoặc thuê; phiếu được duyệt theo tuyến rồi HCNS cấp, người nhận xác nhận đã nhận; khi nghỉ việc hoặc hết hạn, HCNS thu hồi. Phiếu thuê đồng thời là đề nghị thanh toán tiền thuê. Giá trị sổ sách (nguyên giá, phân bổ, khấu hao) do kế toán quản lý: ở phần mềm kế toán, kế toán quyết định ghi nhận từng thiết bị là tài sản cố định, công cụ dụng cụ hay chi phí một lần, rồi báo mã thẻ về Kho thiết bị.

**Yêu cầu kỹ thuật:** Nạp danh sách thiết bị ban đầu bằng tệp Excel theo mẫu. Đồng bộ giá mua với phần mềm kế toán tối đa 10 phút một lần khi mở Tổng quan kho. Ngưỡng cần Kế toán trưởng duyệt phân loại là 30 triệu đồng một thiết bị (đổi được bằng cấu hình bên phần mềm kế toán). Chưa có số liệu về khối lượng thiết bị và phiếu.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Nhân viên lập phiếu cấp phát / mượn"] --> B{"Duyệt theo tuyến"}
    H["HCNS lập phiếu bổ sung cho nhân viên"] --> B
    B -- "Không duyệt" --> Z(["Kết thúc"])
    B -- "Duyệt xong" --> C["HCNS cấp thiết bị"]
    N["HCNS khai nhân viên mới kèm bộ gợi ý"] --> C
    C --> D["Người nhận xác nhận đã nhận"]
    D --> E["HCNS thu hồi về kho"]
    E --> Z
    E -- "Hỏng / mất" --> X["HCNS đề xuất thanh lý / báo mất"]
    X --> Y{"Giám đốc khối / Chủ tịch duyệt"}
    T["Nhân viên lập phiếu thuê kèm báo giá"] --> P
    subgraph PR["Đề nghị tạm ứng / thanh toán"]
        P{"Duyệt đề nghị thanh toán"}
    end
    P -- "Duyệt xong" --> R["Nhân viên nhận thiết bị thuê"]
    R --> S["Nhân viên trả bên cho thuê"]
    S --> Z
    I["HCNS nhập kho"] --> K
    subgraph KT["Phần mềm kế toán"]
        K["Kế toán viên chọn cách ghi nhận"] --> L{"Kế toán trưởng duyệt khi từ 30 triệu"}
        G["Kế toán ghi giảm thẻ"]
    end
    Y -- "Duyệt" --> G
    G --> Z
```

**Nhập kho.** HCNS khai thiết bị ban đầu (từng cái hoặc nạp Excel), hoặc chọn các thẻ tài sản, công cụ dụng cụ đang có bên phần mềm kế toán để đưa vào kho. HCNS chỉ khai hiện vật và giá mua, không chọn loại ghi sổ và không tự gõ mã thẻ. Thiết bị chưa có thẻ nằm ở hàng chờ phân loại; bên phần mềm kế toán, kế toán viên chọn ghi nhận là tài sản cố định, công cụ dụng cụ hay chi phí một lần. Thiết bị từ 30 triệu trở lên cần Kế toán trưởng duyệt. Phân loại xong, phần mềm kế toán mở thẻ và báo mã thẻ về Kho thiết bị. Thiết bị đang chờ phân loại vẫn cấp phát được.

**Cấp phát và mượn.** Nhân viên lập phiếu cho chính mình; phiếu đi qua tuyến duyệt (bảng dưới). Duyệt xong, HCNS chọn thiết bị trong kho cho từng dòng của phiếu (cấp từng phần được, dòng chưa có hàng đánh dấu "chờ mua"). Người nhận vào kiểm tra và bấm "Đã nhận". Thiết bị nhân viên đã giữ từ trước, HCNS lập phiếu "Bổ sung cho nhân viên" chứ không cấp tắt. Khi HCNS khai nhân viên mới, HCNS chọn bộ gợi ý theo vị trí (thêm, bớt món được); hồ sơ nhân viên được duyệt thì phiếu cấp phát sẵn sàng để cấp, không cần duyệt thêm.

**Thuê.** Nhân viên lập phiếu thuê kèm đơn vị cho thuê, số tiền và báo giá. Phần mềm lập ngay một đề nghị thanh toán đứng tên nhân viên, trả cho bên cho thuê, và gửi đề nghị đó đi duyệt theo tuyến của đề nghị thanh toán. Đề nghị thanh toán duyệt xong, nhân viên nhận thiết bị từ bên cho thuê và bấm "Đã nhận thiết bị thuê"; thiết bị được ghi vào kho là thiết bị thuê do chính nhân viên giữ tới ngày trả. Khi trả, nhân viên (hoặc HCNS) xác nhận đã trả bên cho thuê.

**Thu hồi, điều chuyển, thanh lý.** HCNS thu hồi và ghi tình trạng (dùng tốt, hỏng, mất). HCNS điều chuyển được thiết bị đang cấp từ người này sang người khác. Thiết bị hỏng hoặc mất: HCNS đề xuất thanh lý hoặc báo mất; Chủ tịch hoặc Giám đốc khối của công ty sở hữu duyệt. Thiết bị có thẻ kế toán chuyển sang chờ kế toán ghi giảm; kế toán ghi giảm thẻ bên phần mềm kế toán thì thiết bị thành Đã thanh lý.

**Tuyến duyệt phiếu cấp phát / mượn**

Tuyến duyệt phụ thuộc vào ai lập phiếu:

| Người lập | Các bước duyệt | Mã |
|---|---|---|
| Nhân viên tự đề xuất | Trưởng bộ phận → Giám đốc khối → Trưởng phòng HCNS | `head → dir → hrh` |
| Nhân viên tự đề xuất, có cấp trên trực tiếp là Giám đốc khối hoặc Chủ tịch (hoặc chưa có cấp trên) | Giám đốc khối → Trưởng phòng HCNS | `dir → hrh` |
| Giám đốc khối tự đề xuất | Chủ tịch → Trưởng phòng HCNS | `chair → hrh` |
| Nhân viên HCNS lập phiếu bổ sung cho nhân viên | Trưởng phòng HCNS | `hrh` |
| Trưởng phòng HCNS lập phiếu bổ sung cho nhân viên | Giám đốc khối của công ty | `dir` |
| Phiếu kèm hồ sơ nhân viên mới; phiếu do Chủ tịch lập | Không cần duyệt thêm | – |
| Phiếu thuê | Theo tuyến của đề nghị thanh toán (xem tài liệu Đề nghị tạm ứng / thanh toán) | `pay` |

- Công ty chưa có Giám đốc khối thì Chủ tịch duyệt thay ở bước Giám đốc khối.
- Bước Trưởng phòng HCNS được bỏ qua khi người lập là HCNS hoặc không có Trưởng phòng HCNS nào khác.
- Trưởng bộ phận là cấp trên trực tiếp của người lập, được xác định khi lập phiếu.
- Chủ tịch được duyệt ở bất kỳ bước nào; sau khi Chủ tịch duyệt, phiếu vẫn đi tiếp các bước còn lại.
- Đề xuất gia hạn ngày trả thiết bị mượn đi lại tuyến như một phiếu mượn mới.

## 2. Sơ đồ trạng thái

**Phiếu đề xuất**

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

Sơ đồ thể hiện tuyến dài nhất; các tuyến khác bắt đầu ở bước đầu tiên của tuyến đó, phiếu không cần duyệt thì vào thẳng Đã duyệt – chờ cấp. Ngoài ra có bước Chờ Chủ tịch (khi Giám đốc khối tự đề xuất hoặc công ty chưa có Giám đốc khối). Ở mọi bước đang chờ, người duyệt có thể không duyệt (phải ghi lý do) và người lập có thể rút lại. Phiếu thuê thành Đã duyệt – chờ cấp khi đề nghị thanh toán đã duyệt; thành Đã rút lại khi đề nghị thanh toán bị hủy; thành Đã cấp đủ khi nhân viên bấm đã nhận thiết bị thuê. Phiếu gia hạn thành Đã cấp đủ ngay khi duyệt xong. HCNS có thể đóng phiếu khi chưa cấp đủ (ghi lý do vào lịch sử).

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Trưởng bộ phận | Đang chờ cấp trên trực tiếp của người lập | `head` |
| Chờ Giám đốc khối | Đang chờ Giám đốc khối của công ty | `dir` |
| Chờ Chủ tịch | Đang chờ Chủ tịch | `chair` |
| Chờ HCNS duyệt và cấp | Đang chờ Trưởng phòng HCNS duyệt | `hrh` |
| Theo đề nghị thanh toán | Phiếu thuê đang đi theo đề nghị thanh toán; trạng thái hiện theo đề nghị đó | `pay` |
| Đã duyệt – chờ cấp | Đã duyệt xong; HCNS cấp (hoặc nhân viên nhận thiết bị thuê) | `approved` |
| Đã cấp đủ | Đã cấp hết các dòng, hoặc HCNS đã đóng phiếu, hoặc đã gia hạn xong | `done` |
| Không duyệt | Người duyệt không đồng ý, có ghi lý do | `rejected` |
| Đã rút lại | Người lập rút phiếu, hoặc đề nghị thanh toán của phiếu thuê bị hủy | `cancelled` |

**Thiết bị**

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

Sơ đồ thể hiện thiết bị theo từng chiếc. Thiết bị theo số lượng (chuột, ghế…) luôn ở Trong kho; cấp và thu hồi chỉ làm giảm, tăng số lượng tồn. Các chuyển trạng thái khác: thu hồi mà mất thì thành Mất, rồi HCNS báo mất để chờ duyệt như thanh lý; gửi sửa được cả khi thiết bị đang dùng chung, đang cấp hoặc đã hỏng, sửa xong thiết bị quay về trạng thái trước đó; không duyệt thanh lý thì thiết bị quay về trạng thái trước khi đề xuất; thiết bị thuê khi trả thành Đã trả bên cho thuê; dòng đồng bộ từ thẻ kế toán mà không phải hiện vật thì HCNS đánh dấu Không phải thiết bị.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Trong kho | Chưa cấp cho ai; với thiết bị theo số lượng là còn tồn trong kho | `stock` |
| Dùng chung tại phòng | Gán cho một phòng ban (máy in, máy chiếu phòng họp), không cấp cho cá nhân | `shared` |
| Đang cấp phát | Một người đang giữ (cấp phát, mượn hoặc thuê) | `assigned` |
| Đang sửa / bảo hành | Đã gửi sửa | `repair` |
| Hỏng chờ thanh lý | Thu hồi về trong tình trạng hỏng | `broken` |
| Mất | Thu hồi ghi nhận mất | `lost` |
| Chờ duyệt thanh lý | HCNS đã đề xuất thanh lý hoặc báo mất, chờ Chủ tịch / Giám đốc khối duyệt | `dispose_wait` |
| Chờ kế toán ghi giảm | Đã duyệt thanh lý; thiết bị có thẻ kế toán, chờ kế toán ghi giảm thẻ | `dispose_acc` |
| Đã thanh lý | Xong thanh lý | `disposed` |
| Đã trả bên cho thuê | Thiết bị thuê đã trả | `returned_vendor` |
| Không phải thiết bị | Dòng đồng bộ từ thẻ kế toán nhưng không phải hiện vật (bảo hiểm, tiền thuê trả trước…); chỉ hiện khi lọc riêng | `void` |

Ngoài trạng thái hiện vật, mỗi thiết bị có một trong các tình trạng ghi sổ: Chờ kế toán phân loại, Đã có thẻ (tài sản cố định hoặc công cụ dụng cụ, kèm mã thẻ), Chi phí một lần (không mở thẻ). Thiết bị thuê không ghi sổ.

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
| Tuyến duyệt | Bảng Tuyến duyệt | Bảng Tuyến duyệt | Tuyến của đề nghị thanh toán |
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

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

*Phiếu và cấp phát*

- **R1** HCNS chỉ cấp thiết bị theo phiếu đã duyệt. Chỉ Chủ tịch được cấp không qua phiếu.
- **R2** Người lập không được duyệt phiếu của mình; chỉ người giữ bước hiện tại hoặc Chủ tịch mới được duyệt hoặc không duyệt.
- **R3** Mượn và thuê phải có ngày trả; ngày trả không ở quá khứ.
- **R4** Phiếu thuê chỉ do chính nhân viên sử dụng lập; trách nhiệm với thiết bị thuê gắn với nhân viên đó cho tới khi trả bên cho thuê.
- **R5** Chỉ người nhận mới bấm được "Đã nhận".
- **R6** Một chiếc thiết bị chỉ cấp được khi đang Trong kho; thiết bị dùng chung phải bỏ gán phòng trước. Thiết bị theo số lượng chỉ cấp được khi còn đủ số lượng tồn.
- **R7** Không cấp thiết bị cho người đã nghỉ hoặc bị khóa tài khoản.

*Kho và thanh lý*

- **R8** Chỉ HCNS và Chủ tịch nhập, sửa, thu hồi, điều chuyển, gửi sửa thiết bị và đề xuất thanh lý. Riêng thiết bị thuê, người thuê tự xác nhận đã trả bên cho thuê (R4).
- **R9** Thu hồi trong tình trạng hỏng hoặc mất phải ghi rõ tình trạng.
- **R10** Thiết bị phải được thu hồi về kho trước khi đề xuất thanh lý hoặc báo mất; đề xuất phải ghi lý do.
- **R11** Chỉ Chủ tịch hoặc Giám đốc khối của công ty sở hữu duyệt thanh lý / báo mất.
- **R12** Thiết bị có thẻ kế toán chỉ thành Đã thanh lý sau khi kế toán ghi giảm thẻ.
- **R13** Chỉ thiết bị theo từng chiếc mới điều chuyển trực tiếp sang người khác; thiết bị theo số lượng phải thu hồi rồi cấp lại.

*Ghi sổ kế toán*

- **R14** Kế toán quyết định ghi nhận tài sản cố định, công cụ dụng cụ hay chi phí một lần; HCNS không chọn loại và không sửa mã thẻ.
- **R15** *Ở phần mềm kế toán:* thiết bị có giá một chiếc từ 30 triệu đồng trở lên (lô theo số lượng thì lấy giá mua chia số lượng) phải được Kế toán trưởng duyệt cách ghi nhận; dưới ngưỡng, kế toán viên thực hiện ngay. Kế toán trưởng tự phân loại thì thực hiện ngay.
- **R16** *Ở phần mềm kế toán:* ghi nhận tài sản cố định hoặc công cụ dụng cụ cần thiết bị đã có giá mua; ghi nhận chi phí một lần phải ghi lý do.
- **R17** Phần mềm không tự đưa thẻ kế toán vào kho; HCNS chọn những thẻ mình quản lý. Việc đồng bộ tự động chỉ cập nhật giá mua của thiết bị đã gắn thẻ theo nguyên giá bên kế toán.
- **R18** Người không được xem giá (Quản trị hệ thống, nhân viên) không thấy giá mua.

*Nghỉ việc*

- **R19** Người đã nghỉ việc hoặc đã được khai ngày nghỉ mà còn giữ thiết bị thì bảng lương có người đó không chốt được, cho tới khi HCNS ghi nhận thu hồi đủ (kể cả ghi nhận hỏng / mất). Người đang làm thủ tục nghỉ việc theo đơn chỉ hiện ở danh sách chưa thu hồi, không chặn chốt lương.
- **R20** Mọi thao tác trên thiết bị và phiếu đều được ghi vào lịch sử.

**Edge case**

*Khi lập và duyệt phiếu*

- **E1** HCNS lập phiếu thuê cho người khác → phần mềm chặn, hướng dẫn để chính nhân viên lập (R4).
- **E2** Lập phiếu thuê mà bên cho thuê chưa có trong danh mục phần mềm kế toán, hoặc đang có hợp đồng mua còn hiệu lực → đề nghị thanh toán không gửi được, phần mềm báo ngay và không lưu phiếu dở dang (xem tài liệu Đề nghị tạm ứng / thanh toán).
- **E3** Đề nghị thanh toán của phiếu thuê bị trả lại → phiếu thuê vẫn ở Theo đề nghị thanh toán; nhân viên sửa đề nghị thanh toán rồi gửi lại. Đề nghị bị hủy → phiếu thuê thành Đã rút lại.
- **E4** Không duyệt mà không ghi lý do → phần mềm chặn.
- **E5** Trưởng bộ phận ghi trên phiếu nghỉ việc hoặc bị khóa sau khi phiếu được lập → không còn ai duyệt bước đó, chỉ Chủ tịch duyệt thay được. ⚠ Hiện phần mềm không báo cho ai biết phiếu đang bị kẹt.
- **E6** Công ty ghi trên phiếu cấp phát / mượn → phải là công ty của người nhận và đang hoạt động. ⚠ Hiện phần mềm không kiểm tra công ty được gửi lên khi gọi thẳng vào phần mềm, nên tuyến duyệt Giám đốc khối có thể đi theo công ty khác.
- **E7** Hai phiếu cùng loại được lập cùng lúc trong một tháng → phải có số khác nhau. ⚠ Hiện số phiếu được cấp bằng cách đếm rồi cộng 1 và không kiểm tra trùng, nên vẫn có thể trùng số.
- **E8** Có hơn 500 phiếu → mục "Chờ tôi duyệt" và danh sách phiếu vẫn phải hiện đủ. ⚠ Hiện phần mềm chỉ lấy 500 phiếu mới nhất rồi mới lọc, trong khi số đếm trên menu đếm đủ, nên số đếm và danh sách có thể lệch.

*Khi cấp, thu hồi, điều chuyển*

- **E9** HCNS cấp một chiếc đang dùng chung tại phòng → phần mềm chặn, hướng dẫn bỏ gán phòng trước (R6).
- **E10** Kho không đủ số lượng → phần mềm chặn và cho biết số còn trong kho. HCNS có thể cấp phần đang có và đánh dấu phần còn lại "chờ mua".
- **E11** Hai nhân viên HCNS cùng cấp một chiếc thiết bị một lúc cho hai phiếu → chỉ một lần cấp có hiệu lực. ⚠ Hiện phần mềm chưa chặn trường hợp này, nên một chiếc có thể có hai lượt cấp đang mở.
- **E12** Điều chuyển thiết bị cho người thuộc công ty khác công ty sở hữu → vẫn điều chuyển được; phần mềm báo KTTH công ty sở hữu và Chủ tịch rằng nếu chuyển hẳn tài sản thì cần hóa đơn / biên bản điều chuyển tài sản.
- **E13** Thu hồi hỏng hoặc mất → phần mềm báo Trưởng phòng HCNS, Chủ tịch, Giám đốc khối và Kế toán trưởng của công ty nhân viên và công ty sở hữu; nếu người giữ đang nghỉ việc, thông báo ghi rõ còn bao nhiêu món chưa thu hồi.
- **E14** Thiết bị theo số lượng thu hồi về trong tình trạng hỏng / mất → số lượng tồn không tăng lại; chỉ ghi vào lịch sử.
- **E15** Không duyệt đề xuất thanh lý → thiết bị quay về trạng thái trước khi đề xuất.

*Nối với phần mềm kế toán*

- **E16** HCNS tự nhập một thiết bị, kế toán cũng đã có thẻ và HCNS đưa thẻ đó vào kho → có hai dòng cho một hiện vật. HCNS gộp: thiết bị HCNS nhập nhận mã thẻ, dòng đưa từ thẻ (chưa cấp cho ai) bị xoá.
- **E17** Thẻ kế toán không phải hiện vật (bảo hiểm, tiền thuê trả trước) đã vào kho → HCNS đánh dấu Không phải thiết bị; chỉ đánh dấu được dòng đưa từ thẻ, đang trong kho và chưa cấp cho ai.
- **E18** *Ở phần mềm kế toán:* thiết bị đã có đề xuất phân loại đang chờ Kế toán trưởng duyệt → phần mềm chặn đề xuất thứ hai. Kế toán trưởng không duyệt (phải ghi lý do) → thiết bị vẫn ở hàng chờ để phân loại lại.
- **E19** *Ở phần mềm kế toán:* đã mở thẻ nhưng không báo được mã thẻ về Kho thiết bị (lỗi mạng) → lần mở hàng chờ sau phần mềm kế toán gửi lại. ⚠ Hiện nếu gửi lại vẫn lỗi, thiết bị vẫn hiện trong hàng chờ và kế toán có thể phân loại lần nữa, mở ra thẻ thứ hai cho cùng một hiện vật.
- **E20** Kế toán ghi giảm một thẻ mà hiện vật vẫn đang được quản lý (chưa duyệt thanh lý) → phần mềm báo HCNS kiểm tra hiện vật; nếu đã thanh lý thật thì HCNS đề xuất thanh lý ở Kho thiết bị.
- **E21** Phần mềm kế toán chưa kết nối hoặc đang lỗi → tab Đối chiếu kế toán báo chưa lấy được danh sách thẻ; kho vẫn dùng bình thường, thiết bị mới vẫn ở Chờ kế toán phân loại.
- **E22** Tệp Excel nạp thiết bị có dòng lỗi (thiếu tên, sai mã công ty, trùng serial…) → các dòng đúng vẫn được nạp; phần mềm liệt kê các dòng lỗi (tối đa 50 dòng).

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

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Hiện vật | Thiết bị cụ thể đang tồn tại: cái nào, ở đâu, ai giữ | `equip_items` |
| Theo từng chiếc / theo số lượng | Hai cách theo dõi: máy tính, máy in theo từng chiếc có serial; chuột, ghế theo tổng số lượng | `track` = `unit` / `qty` |
| Lượt cấp phát | Một lần giao thiết bị cho một người, từ lúc cấp đến lúc thu hồi | `equip_assigns` |
| Bộ gợi ý theo vị trí | Danh sách món mặc định cho từng vị trí (Nhân viên văn phòng, Kế toán, Kỹ sư / hiện trường, Quản lý), HCNS sửa được | `equip_kits` |
| Thẻ kế toán | Thẻ tài sản cố định hoặc công cụ dụng cụ bên phần mềm kế toán; nối với hiện vật bằng mã thẻ | `acc_code` |
| TSCĐ | Tài sản cố định (tài khoản 211) | `HH` |
| CCDC | Công cụ dụng cụ (tài khoản 242) | `CC` |
| Chi phí một lần | Ghi thẳng vào chi phí, không mở thẻ | `EXP` |
| Ghi giảm thẻ | Kế toán đóng thẻ tài sản khi thanh lý | `acc_disposed()` |
| Kiểm kê | HCNS đối chiếu thực tế từng thiết bị có / không thấy | `equip_counts` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Đề nghị tạm ứng / thanh toán | Nhận đề nghị thanh toán tiền thuê do phiếu thuê tự lập; trạng thái đề nghị quyết định phiếu thuê được duyệt hay bị hủy |
| Nghỉ việc & bàn giao | Lấy danh sách thiết bị người xin nghỉ đang giữ; HCNS chỉ xác nhận hồ sơ nghỉ việc khi đã thu hồi hết |
| Bảng lương | Không chốt được bảng lương có người đã nghỉ còn giữ thiết bị |
| Hồ sơ nhân sự | Khai nhân viên mới kèm bộ gợi ý; hồ sơ được duyệt thì phiếu cấp phát sẵn sàng. Cung cấp cấp trên trực tiếp, công ty của nhân viên |
| Phần mềm kế toán | Phân loại và mở thẻ tài sản cố định / công cụ dụng cụ, báo mã thẻ về kho; ghi giảm thẻ khi thanh lý; cung cấp danh sách thẻ để đối chiếu và nguyên giá. Ngược lại, nhận hàng chờ phân loại, hàng chờ ghi giảm và vị trí, người giữ của từng thẻ |
| Việc chờ tôi duyệt, bản tin hằng ngày | Hiện phiếu chờ duyệt, thiết bị chờ bấm đã nhận, sắp đến hạn hoặc quá hạn trả |
