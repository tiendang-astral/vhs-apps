# Quản lý hợp đồng `HOPDONG`

> **Căn cứ:** Chỉ đạo của Chủ tịch ghi trong mã nguồn (23/11, 01/12, 10/12, 16/12, 17/12 và 18/12/2026); mã nguồn `Timori-Quan-tri-tai-chinh/app/services/contracts.py`, `contract_alloc.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Bộ phận Quản lý hợp đồng (QLHĐ) dùng chung cho mọi công ty trong TIMORI Group, mỗi người được giao một số công ty. QLHĐ cùng Người phụ trách hợp đồng (người thực hiện công việc: dự án, kỹ thuật, kinh doanh) quản lý trọn vòng đời một hợp đồng mua hoặc bán trên phần mềm: lập hồ sơ, lựa chọn đối tác theo giá trị gói, Pháp chế rà soát, trình duyệt ký, theo dõi thực hiện, nghiệm thu, nộp hồ sơ thanh toán, tạm dừng hoặc chấm dứt, tất toán và lưu trữ hồ sơ. Hợp đồng đã duyệt ký được chuyển sang phần mềm kế toán; khoản thanh toán của hợp đồng mua được chuyển thành chứng từ Thanh toán đối tác để kế toán duyệt chi.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người phụ trách / QLHĐ lập hồ sơ, lấy báo giá, chọn đối tác"] --> B{"Duyệt ký theo tuyến"}
    B -- "Trả lại / Không đạt / Rút lại" --> A
    B -- "Duyệt" --> C["QLHĐ lưu bản hợp đồng đã ký"]
    subgraph TD1["Tiến độ thực hiện hợp đồng"]
        D["Người phụ trách cập nhật tiến độ"]
    end
    C --> D
    D -. "Tạm dừng / Chấm dứt" .-> J
    D --> E["Người phụ trách lập và xác nhận nghiệm thu"]
    E --> F["Người phụ trách lập đề nghị thanh toán"]
    F --> G{"Giám đốc công ty"}
    G -- "Trả lại" --> F
    subgraph KT["Thanh toán đối tác"]
        H{"Tuyến duyệt chi của kế toán"}
    end
    G -- "Đồng ý" --> H
    H --> I["QLHĐ xác nhận đã thực hiện xong"]
    I --> J["QLHĐ tất toán hợp đồng"]
    J --> K(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| Giá trị gồm thuế trên 50 triệu và công ty có tài khoản Pháp chế | Thêm bước Pháp chế rà soát đầu tuyến | `legal` · `CT_LEGAL_MIN` |
| Người phụ trách trình | QLHĐ kiểm tra hồ sơ | `mgr` |
| QLHĐ (hoặc người khác) trình | Người phụ trách xác nhận hồ sơ | `exec` |
| Công ty có Giám đốc | Giám đốc phụ trách duyệt | `dir` |
| Giá trị trên N; Chủ tịch đàm phán; chỉ định; đối tác là bên liên quan; vượt dự toán gói thầu; hoặc công ty chưa có Giám đốc | Thêm bước Chủ tịch cuối tuyến | `chair` |

## 2. Sơ đồ trạng thái

### 2.1. Hợp đồng

```mermaid
stateDiagram-v2
    state "Soạn thảo" as draft
    state "Chờ Pháp chế rà soát" as legal
    state "Chờ Giám đốc duyệt" as dir
    state "Chờ Chủ tịch duyệt" as chair
    state "Đang thực hiện" as active
    state "Tạm dừng" as suspended
    state "Đã hủy / chấm dứt" as terminated
    state "Đã thực hiện xong" as completed
    state "Hoàn thành" as closed
    state "Hủy hồ sơ" as cancelled
    [*] --> draft: Lập
    draft --> legal: Trình duyệt ký
    legal --> dir: Đạt
    dir --> chair: Đồng ý
    chair --> active: Duyệt ký
    active --> suspended: Tạm dừng
    active --> terminated: Chấm dứt
    active --> completed: Xác nhận xong
    completed --> closed: Tất toán
    terminated --> closed: Tất toán
    draft --> cancelled: Hủy
    closed --> [*]
```

**Ghi chú**

- Sơ đồ vẽ tuyến dài nhất. Hồ sơ chuyển thẳng tới bước đầu tiên của tuyến; bước kiểm tra hồ sơ (Chờ người phụ trách xác nhận hoặc Chờ QLHĐ kiểm tra) nằm sau Pháp chế, trước Giám đốc.
- Duyệt ở bước cuối của tuyến → Đang thực hiện.
- Ở mọi bước chờ duyệt: người duyệt trả lại, Pháp chế kết luận Không đạt hoặc người trình rút lại → về Soạn thảo, các ý kiến duyệt trước bị xoá.
- Tạm dừng → Tiếp tục thực hiện (về Đang thực hiện) hoặc Chấm dứt.
- Đã thực hiện xong → Mở lại thực hiện (về Đang thực hiện).
- Hồ sơ Soạn thảo chưa từng trình thì xoá hẳn; đã từng trình thì chuyển Hủy hồ sơ để giữ lịch sử.
- Đề nghị thanh toán, phụ lục, nghiệm thu, bảo lãnh, đính chính, đề xuất điều chỉnh khối lượng, đề nghị xoá tệp và kỳ định kỳ có trạng thái riêng, không đổi trạng thái hợp đồng (xem 2.2–2.9).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Soạn thảo | Đang lập hồ sơ; được lưu nháp khi chưa nhập đủ | `draft` | `create` · `reject` (trả lại, rút lại) · `legal_review` (Không đạt) |
| Chờ Pháp chế rà soát | Pháp chế đang rà soát theo danh mục kiểm tra | `legal` | `submit` |
| Chờ người phụ trách xác nhận | QLHĐ đã trình, chờ người phụ trách xác nhận hồ sơ | `exec` | `submit` · `legal_review` (Đạt) |
| Chờ Quản lý hợp đồng kiểm tra | Người phụ trách đã trình, chờ QLHĐ kiểm tra | `mgr` | `submit` · `legal_review` (Đạt) |
| Chờ Giám đốc duyệt | Chờ Giám đốc phụ trách duyệt ký | `dir` | `submit` · `approve` |
| Chờ Chủ tịch duyệt | Chờ Chủ tịch duyệt ký | `chair` | `submit` · `approve` |
| Đang thực hiện | Đã duyệt ký, đang thực hiện; được lập phụ lục, nghiệm thu, thanh toán | `active` | `approve` (bước cuối) · `resume` · `reopen` |
| Tạm dừng | Tạm dừng giữa chừng, đã ghi lý do và cách xử lý quyền, nghĩa vụ | `suspended` | `suspend` |
| Đã hủy / chấm dứt | Chấm dứt giữa chừng, đã ghi lý do và cách xử lý | `terminated` | `terminate` |
| Đã thực hiện xong | Công việc xong, đã nghiệm thu; chờ tất toán | `completed` | `complete` |
| Hoàn thành | Đã tất toán: không còn thanh toán dở dang, việc tồn đọng; đã đánh giá đối tác | `closed` | `close` |
| Hủy hồ sơ | Hồ sơ đã từng trình nhưng bị hủy khi đang soạn thảo | `cancelled` | `delete` |

### 2.2. Đề nghị thanh toán (hợp đồng mua)

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ người phụ trách xác nhận" as exec
    state "Chờ Giám đốc công ty duyệt" as dir
    state "Đang duyệt ở kế toán" as acc
    state "Bị trả lại" as returned
    state "Đã chi" as paid
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> dir: Gửi
    draft --> exec: Gửi (kỳ định kỳ)
    exec --> acc: Xác nhận, đúng kỳ
    exec --> dir: Xác nhận, có lệch
    dir --> acc: Đồng ý
    dir --> returned: Trả lại
    acc --> returned: Kế toán trả lại
    acc --> paid: Kế toán chi
    returned --> dir: Gửi lại
    draft --> cancelled: Hủy
    paid --> [*]
```

**Ghi chú**

- Chờ người phụ trách xác nhận cũng trả lại được; người lập rút lại được ở bước chờ duyệt trước kế toán, đề nghị về Bị trả lại.
- Bị trả lại cũng hủy được.
- Đang duyệt ở kế toán và Đã chi tự cập nhật theo chứng từ Thanh toán đối tác.
- Đang duyệt ở kế toán thì không hủy được; phải đề nghị Quản trị hệ thống hủy chứng từ thanh toán.
- Không tự bị bỏ khi hợp đồng tạm dừng hoặc chấm dứt; còn đề nghị đang xử lý thì không tất toán được (R32).

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | Đang lập, hoặc phần mềm tự lập cho kỳ định kỳ | `draft` |
| Chờ người phụ trách xác nhận | Kỳ của hợp đồng định kỳ, chờ xác nhận đã nhận hàng / dịch vụ | `exec` |
| Chờ Giám đốc công ty duyệt | Chờ Giám đốc công ty (chưa có thì Chủ tịch) | `dir` |
| QLHĐ đang kiểm tra hồ sơ thanh toán | Chỉ còn ở đề nghị gửi trước 23/11/2026 | `mgr` |
| Đang duyệt ở kế toán | Đã thành chứng từ Thanh toán đối tác, đang duyệt chi | `acc` |
| Bị trả lại | Người duyệt hoặc kế toán trả lại kèm lý do; sửa và gửi lại | `returned` |
| Đã chi | Chứng từ đã chi, ghi sổ | `paid` |
| Đã hủy | Đề nghị bị hủy khi Nháp hoặc Bị trả lại | `cancelled` |

### 2.3. Phụ lục

```mermaid
stateDiagram-v2
    state "Soạn thảo" as draft
    state "Đang duyệt" as wait
    state "Đã duyệt – có hiệu lực" as approved
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> wait: Trình
    wait --> draft: Trả lại / Không đạt / Rút lại
    wait --> approved: Duyệt bước cuối
    draft --> cancelled: Hủy
    approved --> [*]
    cancelled --> [*]
```

**Ghi chú**

- Chỉ lập cho hợp đồng đang hiệu lực; mỗi lần một phụ lục chưa duyệt xong; phải thay đổi ít nhất một nội dung và đính kèm dự thảo khi trình.
- Đang duyệt gồm các bước như hợp đồng: Pháp chế, kiểm tra hồ sơ, Giám đốc, Chủ tịch.
- Chủ tịch duyệt khi: phần điều chỉnh trên N, hợp đồng sau điều chỉnh vượt N, tăng giá trị hợp đồng đã trên N, bên liên quan, hoặc công ty chưa có Giám đốc.
- Còn phụ lục chưa duyệt xong thì không tất toán được (R32).

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Soạn thảo | Đang lập hoặc bị trả lại | `draft` |
| Đang duyệt | Chờ Pháp chế, người phụ trách, QLHĐ, Giám đốc hoặc Chủ tịch | `legal` · `exec` · `mgr` · `dir` · `chair` |
| Đã duyệt – có hiệu lực | Phụ lục áp vào hợp đồng (R17) | `approved` |
| Đã hủy | Hủy khi đang soạn thảo | `cancelled` |

### 2.4. Nghiệm thu

```mermaid
stateDiagram-v2
    state "Chờ xác nhận" as draft
    state "Đã xác nhận" as confirmed
    state "Đã hủy" as cancelled
    [*] --> draft: Lập
    draft --> confirmed: Người phụ trách xác nhận
    draft --> cancelled: Hủy
    confirmed --> cancelled: QLHĐ hủy
    confirmed --> [*]
    cancelled --> [*]
```

**Ghi chú**

- Hủy phải ghi lý do. Người lập hủy được khi Chờ xác nhận; QLHĐ hủy được cả khi Đã xác nhận.
- Hủy nghiệm thu đã xác nhận mà các khoản thanh toán đã / đang duyệt dựa trên nó → bị chặn.
- Còn nghiệm thu Chờ xác nhận thì không xác nhận xong, không tất toán được (R31, R32).

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ xác nhận | Đã lập, chờ các thành phần nghiệm thu và người phụ trách | `draft` |
| Đã xác nhận | Người phụ trách (chưa gán thì QLHĐ) đã chốt | `confirmed` |
| Đã hủy | Bị hủy kèm lý do | `cancelled` |

### 2.5. Bảo lãnh

```mermaid
stateDiagram-v2
    state "Chờ Giám đốc duyệt" as pending
    state "Bị trả lại – bổ sung" as rejected
    state "Đang hiệu lực" as active
    state "Đã trả lại" as returned
    state "Đã yêu cầu ngân hàng thanh toán" as claimed
    state "Đã hết hạn" as expired
    [*] --> active: QLHĐ cập nhật sổ
    [*] --> pending: Người phụ trách nộp
    pending --> active: Đồng ý
    pending --> rejected: Trả lại
    rejected --> pending: Sửa, nộp lại
    active --> returned: Trả lại bảo lãnh
    active --> claimed: Yêu cầu thanh toán
    active --> expired: Hết hạn
```

**Ghi chú**

- Người phụ trách chỉ nộp bảo lãnh, đặt cọc của khách hàng mua điện; Giám đốc công ty duyệt, người nộp không tự duyệt.
- Trả lại bảo lãnh tạm ứng khi còn tạm ứng chưa thu hồi → bị chặn.
- Trả lại, yêu cầu thanh toán phải ghi nội dung (ngày, số văn bản).
- Hiện phần mềm chỉ tự chuyển Đã hết hạn với bảo lãnh dự thầu.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Giám đốc duyệt | Bảo lãnh của khách hàng do người phụ trách nộp | `pending` |
| Bị trả lại – bổ sung | Giám đốc trả lại kèm lý do | `rejected` |
| Đang hiệu lực | Bảo lãnh đang có giá trị | `active` |
| Đã trả lại | Đã trả bảo lãnh cho bên phát hành / đối tác | `returned` |
| Đã yêu cầu ngân hàng thanh toán | Đã đòi tiền theo bảo lãnh | `claimed` |
| Đã hết hạn | Quá ngày hết hạn | `expired` |

### 2.6. Đính chính thông tin về tiền

```mermaid
stateDiagram-v2
    state "Chờ QLHĐ kiểm tra" as mgr
    state "Chờ Giám đốc công ty" as dir
    state "Chờ Kế toán trưởng / CFO" as acc
    state "Đã duyệt" as approved
    state "Không duyệt" as rejected
    state "Đã hủy" as cancelled
    [*] --> mgr: Đề nghị
    [*] --> dir: QLHĐ đề nghị
    mgr --> dir: Đồng ý
    dir --> approved: Đồng ý
    dir --> acc: Đồng ý, đã có hoá đơn / thanh toán
    acc --> approved: Xác nhận
    mgr --> rejected: Không duyệt
    dir --> rejected: Không duyệt
    acc --> rejected: Không duyệt
    mgr --> cancelled: Hủy
```

**Ghi chú**

- Mỗi hợp đồng chỉ một đính chính đang chờ.
- Bước Kế toán trưởng nhóm / CFO (hoặc Chủ tịch) chỉ có khi hợp đồng đã có hoá đơn hoặc thanh toán.
- Người đề nghị không tự duyệt. Không duyệt phải ghi lý do.
- Người đề nghị hoặc QLHĐ hủy được ở mọi bước đang chờ.
- Đã duyệt thì số mới áp vào hợp đồng; không được thấp hơn số đã thanh toán, đã nghiệm thu (R16).

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ QLHĐ kiểm tra | Người phụ trách đề nghị, chờ QLHĐ | `pending` · bước `mgr` |
| Chờ Giám đốc công ty | Chờ Giám đốc công ty (hoặc Chủ tịch) | `pending` · bước `dir` |
| Chờ Kế toán trưởng / CFO | Hợp đồng đã có hoá đơn / thanh toán, chờ xác nhận | `pending` · bước `acc` |
| Đã duyệt | Số mới đã áp vào hợp đồng | `approved` |
| Không duyệt | Bị từ chối kèm lý do | `rejected` |
| Đã hủy | Người đề nghị hoặc QLHĐ hủy | `cancelled` |

### 2.7. Đề xuất điều chỉnh khối lượng × đơn giá

```mermaid
stateDiagram-v2
    state "Chờ Giám đốc duyệt" as pending
    state "Đã duyệt" as approved
    state "Không duyệt" as rejected
    state "Đã rút" as cancelled
    [*] --> pending: Đề xuất
    pending --> approved: Đồng ý
    pending --> rejected: Không duyệt
    pending --> cancelled: Rút
    approved --> [*]
    rejected --> [*]
    cancelled --> [*]
```

**Ghi chú**

- Dùng khi hợp đồng đã trình mà cần đổi bảng khối lượng × đơn giá; chưa trình thì sửa thẳng trong hồ sơ.
- Không đề xuất được khi hợp đồng đang trình duyệt; mỗi lúc chỉ một đề xuất đang chờ; phải ghi lý do. Người đề xuất hoặc QLHĐ rút được.
- Giám đốc công ty duyệt, chưa có thì Chủ tịch. Giám đốc / Chủ tịch tự đề xuất thì có hiệu lực ngay.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ Giám đốc duyệt | Đã gửi bảng mới và lý do | `pending` |
| Đã duyệt | Bảng mới áp vào hợp đồng | `approved` |
| Không duyệt | Giữ bảng cũ | `rejected` |
| Đã rút | Người đề xuất hoặc QLHĐ rút lại | `cancelled` |

### 2.8. Đề nghị xoá tệp

```mermaid
stateDiagram-v2
    state "Chờ duyệt xoá" as wait
    state "Đã xoá" as ok
    state "Không đồng ý" as no
    state "Đã rút" as drop
    [*] --> wait: Đề nghị xoá, ghi lý do
    wait --> ok: Đồng ý
    wait --> no: Không đồng ý
    wait --> drop: Rút
    ok --> [*]
    no --> [*]
    drop --> [*]
```

**Ghi chú**

- Tệp đã tải không xoá trực tiếp. Người tải lên, người phụ trách hoặc QLHĐ đề nghị; Giám đốc công ty hoặc Chủ tịch duyệt.
- Giám đốc / Chủ tịch tự đề nghị thì xoá ngay.
- Không đồng ý phải ghi lý do. Người đề nghị hoặc QLHĐ rút được.
- Tệp đã xoá vẫn lưu ở mục Tệp đã xoá.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ duyệt xoá | Tệp vẫn trong hồ sơ, chờ Giám đốc / Chủ tịch | `del_at` có giá trị |
| Đã xoá | Tệp rời hồ sơ, chuyển sang Tệp đã xoá | `contract_files_deleted` |
| Không đồng ý | Tệp ở lại, ghi lý do | `del_reject` |
| Đã rút | Đề nghị bị rút, tệp ở lại | `del_at` bị xóa |

### 2.9. Kỳ của hợp đồng định kỳ

```mermaid
stateDiagram-v2
    state "Chưa đến kỳ" as planned
    state "Đã lập đề nghị thanh toán" as requested
    state "Đã lập đề nghị xuất hoá đơn" as invoicing
    state "Đã thanh toán / đã thu" as paid
    state "Đã xử lý" as done
    [*] --> planned: Lập lịch kỳ
    planned --> requested: Lập đề nghị (hợp đồng mua)
    planned --> invoicing: Lập đề nghị (hợp đồng bán)
    requested --> paid: Đề nghị đã chi
    invoicing --> paid: Đã thu
    invoicing --> done: Việc giao kế toán xong
    requested --> planned: Đề nghị bị hủy
    invoicing --> planned: Đề nghị bị hủy
```

**Ghi chú**

- Hợp đồng định kỳ là hợp đồng thu / chi theo kỳ (thuê kho, dịch vụ, điện…); lịch kỳ và đề nghị của kỳ do phần mềm tự lập (xem Output).
- Đề nghị của kỳ bị hủy → kỳ về Chưa đến kỳ.
- Hiện chưa có thao tác nào đưa kỳ về Bỏ qua.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chưa đến kỳ | Kỳ chưa lập đề nghị | `planned` |
| Đã lập đề nghị thanh toán | Đã có đề nghị thanh toán cho kỳ | `requested` |
| Đã lập đề nghị xuất hoá đơn | Đã có đề nghị xuất hoá đơn hoặc việc giao kế toán | `invoicing` |
| Đã thanh toán / đã thu | Đề nghị của kỳ đã chi hoặc đã thu | `paid` |
| Đã xử lý | Việc giao kế toán của kỳ đã xong | `done` |
| Bỏ qua | Kỳ không tính khi phân bổ giá trị theo năm | `skipped` |

## 3. Input & Output

**Input** – thông tin chính của hồ sơ hợp đồng:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty ký | Có | Công ty người lập được giao, không đang tạm ngừng kinh doanh | `company_id` |
| Loại hợp đồng | Có | Một trong 27 loại; loại quyết định chiều mặc định (mua hoặc bán) | `ctype` |
| Chiều | Có | Mua / thuê / chi tiền, hoặc Bán / cung cấp / thu tiền | `direction` |
| Tên / nội dung | Có | Tối đa 300 ký tự | `title` |
| Số hợp đồng | Không | Tối đa 60 ký tự; không trùng trong cùng công ty | `code` |
| Đối tác | Khi trình | Phải có trong danh mục của phần mềm kế toán khi đã kết nối (R5) | `partner` |
| Giá trị trước thuế | Khi trình | Số không âm. Hợp đồng theo đơn giá tự tính từ bảng khối lượng × đơn giá; hợp đồng điện tự tính từ sản lượng × đơn giá | `value` |
| Thuế suất GTGT | Có | 0, 5, 8, 10% hoặc Không chịu thuế; mặc định 10% | `vat_rate` |
| Cách tính giá | Không | Trọn gói (mặc định) hoặc Theo đơn giá: bảng hạng mục, đơn giá, khối lượng dự kiến từng năm của thời hạn | `pricing` · `unit_lines` |
| Ngày ký, bắt đầu, kết thúc, hết bảo hành | Không | Ngày kết thúc không trước ngày bắt đầu | `sign_date` · `start_date` · `end_date` · `warranty_until` |
| Hình thức lựa chọn, thuyết minh | Có | Xem R4; thuyết minh tối đa 2.000 ký tự | `method` · `method_note` |
| Người phụ trách hợp đồng | Khi trình | Tài khoản đang hoạt động, không phải vai trò QLHĐ | `executor_id` |
| Giám đốc phụ trách | Không | Phải là tài khoản Giám đốc | `director_id` |
| QLHĐ theo dõi hồ sơ | Không | QLHĐ được giao công ty; bỏ trống thì phần mềm chọn | `manager_id` |
| Tỷ lệ tạm ứng, giữ lại bảo hành | Không | Tạm ứng 0–100%, nhưng hợp đồng mua tối đa 20% khi trình; giữ lại 0–20% | `advance_pct` · `retention_pct` |
| Đợt thanh toán | Không | Tối đa 40 đợt: tên, số tiền, hạn, điều kiện | `terms` |
| Gói thầu, giải trình vượt dự toán | Không | Gói thầu cùng công ty, chưa đóng | `package_id` · `budget_note` |
| Mẫu hợp đồng | Không | Mẫu đang dùng do Pháp chế ban hành | `template_id` |
| Hợp đồng định kỳ | Không | Khi chọn: chu kỳ (tháng / quý / năm), số tiền mỗi kỳ gồm thuế, ngày đến hạn kỳ đầu, ngày kết thúc, % điều chỉnh giá sau mỗi bao nhiêu tháng (0–50% / 1–120 tháng), số ngày lập trước (0–60, mặc định 7), người lập đề nghị kỳ | `recurring` · `cycle` · `period_amount` · `first_due` · `escalation_pct` · `auto_days` · `period_maker` |
| Ngày nhắc gia hạn | Không | 0–365 ngày trước ngày kết thúc; mặc định 60 (định kỳ) hoặc 30 | `renew_notice_days` |
| Tệp hồ sơ | Dự thảo khi trình | Mỗi tệp tối đa 8 MB. Tài liệu kèm theo và tệp loại Khác phải ghi diễn giải; chứng từ quan trọng phải ghi nội dung và ngày văn bản | `contract_files` |

**Theo loại** – điểm khác nhau giữa hợp đồng mua, hợp đồng bán và hợp đồng điện:

| | Hợp đồng mua | Hợp đồng bán | Hợp đồng điện (mua bán điện, điện áp mái) |
|---|---|---|---|
| Mã chiều / loại | `buy` | `sell` | `ppa` · `rooftop` (chiều bán) |
| Lựa chọn đối tác | Theo R4 | Đàm phán thương mại | Đàm phán thương mại |
| Đối tác khi trình | Đơn vị được chọn phải là nhà cung cấp chính thức trong danh mục kế toán; chưa có thì gửi đề nghị kế toán khai báo | Khách hàng phải có trong danh mục kế toán | Như hợp đồng bán |
| Thông tin bắt buộc thêm | – | – | Thẻ Thông số điện / Thông số điện áp mái đủ các ô bắt buộc, không có lỗi kiểm tra |
| Giá trị | Nhập | Nhập | Không bắt buộc; ước tính bằng tiền điện tháng × số tháng hiệu lực |
| Nghiệm thu bắt buộc | Mặc định bắt buộc, trừ nhóm Thuê – cho thuê, Năng lượng, Đầu tư và loại thuê dịch vụ, khoán, nguyên tắc, NDA, và hợp đồng định kỳ | Không | Không |
| Tiền đi / tiền về | Đề nghị thanh toán → Thanh toán đối tác | Đề nghị xuất hoá đơn → Xuất hoá đơn & thu tiền | Đề nghị xuất hoá đơn theo kỳ sản lượng (SANLUONG) |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Tuyến duyệt và ghi chú tuyến | Khi trình duyệt ký, trình phụ lục | Ghi trên hồ sơ; người duyệt bước đầu nhận thông báo | `route` · `route_note` |
| Thông báo chờ duyệt, bị trả lại, đã duyệt | Mỗi lần chuyển bước | Người duyệt bước tiếp; người trình, QLHĐ, người phụ trách | `notify_contract()` |
| Lịch các kỳ | Khi hợp đồng định kỳ được duyệt ký, khi phụ lục đổi ngày kết thúc / số tiền kỳ, khi đính chính số tiền kỳ | Bảng kỳ của hợp đồng | `gen_periods()` |
| Đề nghị thanh toán / xuất hoá đơn nháp của kỳ | Trước ngày đến hạn kỳ theo số ngày lập trước; phần mềm chạy mỗi sáng sau 6 giờ | Kế toán công ty hoặc người phụ trách hoàn thiện | `raise_period()` |
| Chứng từ Thanh toán đối tác | Khi Giám đốc công ty duyệt đề nghị thanh toán (hoặc kỳ đúng lịch đã được người phụ trách xác nhận) | Thanh toán đối tác, mang mã hợp đồng; người lập là người lập đề nghị | `_to_accounting()` |
| Hợp đồng ở phần mềm kế toán | Khi duyệt ký và mỗi lần thông tin đã đồng bộ thay đổi | Phân hệ Hợp đồng của phần mềm kế toán; lỗi thì giữ lại gửi lần sau | `push_pending()` |
| Đề nghị khai báo đối tác mới | Khi người phụ trách / QLHĐ đề nghị | Phần mềm kế toán | `partner_requests` |
| Các bước tiến độ ký | Khi lập hồ sơ: 6 bước (mời báo giá 5, đánh giá 2, thương thảo 4, Pháp chế 2, trình ký 2, ký và lưu bản ký 2 ngày làm việc) | Thẻ Tiến độ; nhắc hằng ngày khi quá hạn | `contract_stages` |
| Cảnh báo | Khi xem hợp đồng | Bảo lãnh sắp / đã hết hạn, tạm ứng chưa thu hồi thiếu bảo lãnh, đến hạn hoàn trả giữ lại bảo hành, sắp hết hạn hợp đồng | `guarantee_alerts()` · `renewal_alert()` |
| Giá trị theo năm | Khi xem hợp đồng và trên báo cáo | Thẻ Giá trị theo năm, Dashboard hợp đồng theo năm, thống kê đối tác | `contract_alloc.allocate()` |
| Bộ hồ sơ lưu trữ | Khi tải | Tệp nén chia theo nhóm (hợp đồng, chứng từ kèm theo, phụ lục, lựa chọn đối tác, hồ sơ điện, nghiệm thu, bảo lãnh, thanh toán, tạm dừng / thanh lý, khác) kèm mục lục | `archive_zip()` |
| Lịch sử | Mỗi thao tác | Thẻ Lịch sử: ai làm, lúc nào, ghi chú | `contract_events` |

## 4. Quy tắc & Edge case

**Quy tắc**

*Lập hồ sơ và trình ký*

- **R1** Người phụ trách tự lập hồ sơ thì chính mình là người phụ trách hợp đồng.
- **R2** Hồ sơ chỉ sửa trực tiếp khi đang Soạn thảo; báo giá, hồ sơ lựa chọn và dự thảo được chốt khi trình.
- **R3** Hồ sơ lưu nháp được khi chưa đủ thông tin; phần mềm liệt kê ô còn thiếu. Trình thì phải đủ: người phụ trách, đối tác, giá trị (trừ hợp đồng điện), dự thảo đính kèm, thông tin định kỳ (nếu có), hình thức lựa chọn đúng R4.
- **R4** Lựa chọn đối tác của hợp đồng mua theo giá trị gói gồm thuế (giá trị trước thuế cộng thuế GTGT). N là ngưỡng thẩm quyền của nhóm công ty, mặc định 200 triệu đồng.

  | Giá trị gói gồm thuế | Hình thức được phép | Mã |
  |---|---|---|
  | Dưới 50 triệu | Lấy ít nhất 1 báo giá; hoặc đàm phán trực tiếp; hoặc chỉ định | `quotes` · `CT_QUOTE_MIN` |
  | Từ 50 triệu đến dưới N | Lấy ít nhất 3 báo giá đạt kỹ thuật; hoặc Giám đốc / Chủ tịch đàm phán trực tiếp; hoặc chỉ định | `quotes` · `dir_nego` · `chair_nego` |
  | Từ N trở lên | Đấu thầu (ít nhất 3 hồ sơ dự thầu kèm hồ sơ năng lực và biên bản đánh giá); hoặc Giám đốc / Chủ tịch đàm phán trực tiếp; hoặc chỉ định. Chọn lấy báo giá thì bị chặn | `bidding` |
  | Chỉ định (mọi giá trị) | Ghi lý do chỉ định; Chủ tịch duyệt | `direct` |

  - Lấy báo giá hoặc đấu thầu: mỗi báo giá phải có tệp gốc; đơn vị được chọn phải đạt kỹ thuật, trùng đối tác của hợp đồng; không chọn giá thấp nhất thì ghi thuyết minh.
  - Đàm phán trực tiếp phải có biên bản đàm phán; Giám đốc đàm phán thì phải gán Giám đốc phụ trách.
  - Hợp đồng bán / cung cấp dùng Đàm phán thương mại, Giám đốc hoặc Chủ tịch đàm phán, hoặc chỉ định; không lấy báo giá hay đấu thầu.
- **R5** Đối tác phải có trong danh mục của phần mềm kế toán trước khi trình.
  - Khớp theo mã số thuế hoặc khác hoa thường thì tên đối tác được thay bằng đúng tên trong danh mục.
  - Đơn vị được chọn chưa có trong danh mục → chặn trình, hướng dẫn gửi đề nghị khai báo nhà cung cấp chính thức; đang chờ thì báo đang chờ kế toán.
- **R6** Hợp đồng gắn gói thầu: gói phải đã được phê duyệt, cùng công ty; vượt dự toán phải ghi giải trình và Chủ tịch duyệt.
- **R7** Tuyến duyệt được xác định lại mỗi lần trình (xem Các trường hợp).
  - Công ty chưa có tài khoản Pháp chế mà hợp đồng trên 50 triệu → bỏ bước Pháp chế, ghi chú trên tuyến.
  - Công ty chưa có QLHĐ nào khác ngoài người trình → bỏ bước kiểm tra hồ sơ, ghi chú trên tuyến.
  - Giám đốc phụ trách là Giám đốc được gán cho hợp đồng; chưa gán thì Giám đốc của công ty ký. Đối tác là bên liên quan khi đó là một công ty trong hệ thống TIMORI.
- **R8** Người trình không tự duyệt; mỗi người chỉ duyệt một bước trên cùng hợp đồng hoặc cùng phụ lục.
- **R9** Trả lại hoặc rút lại phải ghi lý do.
- **R10** Pháp chế kết luận bằng danh mục 10 mục kiểm tra. Còn mục "Có vấn đề" thì không kết luận Đạt được. Đạt có điều kiện và Không đạt phải ghi ý kiến.
- **R11** Nhà cung cấp trong danh sách hạn chế: Giám đốc hoặc Chủ tịch phải ghi ý kiến chấp thuận khi duyệt, không ghi thì bị chặn. Danh sách do Giám đốc / Chủ tịch đưa vào vì chất lượng kém; phần mềm gợi ý khi đánh giá dưới 2,5 sao, từng bị chấm dứt hoặc có từ 3 điểm chưa đạt.

*Sau khi ký*

- **R12** Chỉ lưu bản hợp đồng / phụ lục đã ký sau khi duyệt ký.
- **R13** Sửa thông tin hợp đồng đã ký chia bốn nhóm:
  - Tên, số, ngày, bảo hành, dự án, ghi chú, tên và hạn đợt thanh toán: sửa ngay, báo QLHĐ.
  - Thông tin về tiền (giá trị, thuế suất, đối tác, mã số thuế, số tiền các đợt, số tiền kỳ, đơn giá và sản lượng điện): phải lập đính chính (2.6).
  - Người phụ trách, công ty ký, loại, chiều: QLHĐ đổi kèm lý do.
  - Thay đổi thực chất đã thoả thuận với đối tác (giá trị, thời hạn, đợt thanh toán…): phải lập phụ lục (2.3).
- **R14** Đính chính chỉ để sửa sai sót nhập liệu về tiền cho khớp bản đã ký. Phải có lý do và bản scan hợp đồng đã ký; thiếu thì bị chặn.
- **R15** Không đổi công ty ký khi hợp đồng đã có hoá đơn hoặc thanh toán.
- **R16** Giá trị sau phụ lục hoặc đính chính không được thấp hơn số đã / đang thanh toán và giá trị đã nghiệm thu; vi phạm thì bị chặn khi áp dụng.
- **R17** Phụ lục có hiệu lực thì cập nhật giá trị, ngày kết thúc, hạn bảo hành, đợt thanh toán, số tiền kỳ. Phụ lục gia hạn tạo đề xuất dời các hạng mục tiến độ chưa xong; QLHĐ hoặc người phụ trách áp dụng hay bỏ qua ở thẻ Tiến độ.
- **R18** Hợp đồng ký từ 15/11/2026 chỉ lập ở chức năng này. Ở phần mềm kế toán, các trường gốc của hợp đồng bị khoá; kế toán theo dõi nghiệm thu, hoá đơn, thanh toán và trả số liệu thực hiện về thẻ Tổng quan.

*Nghiệm thu và thanh toán*

- **R19** Lũy kế nghiệm thu (trước thuế) không vượt giá trị hợp đồng.
- **R20** Nghiệm thu chỉ xác nhận được khi đã đính kèm biên bản đã ký và mọi thành phần mời phối hợp đã xác nhận. Thành phần chưa đồng ý phải ghi tồn tại; chưa chốt được cho đến khi người đó xác nhận.
- **R21** Đề nghị thanh toán chỉ lập cho hợp đồng mua đã duyệt ký, phải có chứng từ chứng minh và bản scan hợp đồng / phụ lục đã ký. Tổng đề nghị không vượt giá trị hợp đồng gồm thuế.
- **R22** Tạm ứng lũy kế không vượt tỷ lệ tạm ứng của hợp đồng và không quá 20%. Tạm ứng lũy kế từ 40 triệu phải có bảo lãnh tạm ứng còn hiệu lực bằng ít nhất số đó. Vi phạm thì bị chặn khi gửi và khi Giám đốc duyệt, nêu rõ số đang có.
- **R23** Hợp đồng bắt buộc nghiệm thu: số thanh toán không vượt "còn được thanh toán" = giá trị đã nghiệm thu gồm thuế, trừ phần giữ lại bảo hành (phần trăm giữ lại đến hết bảo hành), trừ tạm ứng và các khoản đã / đang thanh toán.
- **R24** Đợt thanh toán gắn hạng mục tiến độ chỉ đề nghị được khi hạng mục đã xong (và đã nghiệm thu nếu bắt buộc). Phạt chậm tiến độ còn lại phải được khấu trừ hoặc ghi lý do không khấu trừ (TIENDO).
- **R25** Quyết toán chỉ một lần, khi mọi hạng mục đã xong và đã có nghiệm thu (nếu bắt buộc).
- **R26** Hoàn trả giữ lại bảo hành không vượt số đang giữ, và chỉ khi đã hết hạn bảo hành hoặc có bảo lãnh bảo hành thay thế.
- **R27** Đề nghị thanh toán phải được Giám đốc công ty duyệt (chưa có thì Chủ tịch) trước khi sang kế toán; người lập không tự duyệt. Riêng kỳ của hợp đồng định kỳ: người phụ trách xác nhận đã nhận hàng / dịch vụ; đúng số tiền kỳ, loại Thanh toán, không khấu trừ thì đi thẳng kế toán, lệch thì qua Giám đốc.
- **R28** Hợp đồng bán: đề nghị xuất hoá đơn đi tuyến Giám đốc công ty → Kế toán viên → KTTH → Kế toán trưởng nhóm ở Xuất hoá đơn & thu tiền; tình trạng đã xuất, đã thu được trả về hợp đồng.
- **R29** Nhà cung cấp đang có hợp đồng mua còn hiệu lực thì không lập được đề nghị thanh toán ngoài hợp đồng (PAYREQ).

*Kết thúc và lưu trữ*

- **R30** Tạm dừng và chấm dứt phải ghi lý do và cách xử lý quyền, nghĩa vụ hai bên; có thể giao việc cho từng bộ phận.
- **R31** Xác nhận Đã thực hiện xong khi: đủ bản scan đã ký, mọi hạng mục tiến độ đã xong, không còn nghiệm thu chờ xác nhận, và (hợp đồng mua) có nghiệm thu đã xác nhận hoặc biên bản nghiệm thu đính kèm. ⚠ Hiện vẫn có cách xác nhận khi còn hạng mục chưa xong, không qua màn hình.
- **R32** Tất toán là đóng hợp đồng sau khi xong hoặc chấm dứt; màn hình ghi "Hoàn thành". Tất toán được khi:
  - Không còn đề nghị thanh toán đang xử lý, việc giao chưa xong, phụ lục chưa duyệt xong, nghiệm thu chưa xác nhận.
  - Hợp đồng mua đã có đánh giá đối tác.
  - Tạm ứng chưa thu hồi hoặc phần chưa thanh toán vượt phần giữ lại bảo hành thì phải ghi chú tất toán.
- **R33** Đánh giá đối tác chấm 1–5 sao theo 5 tiêu chí; có tiêu chí từ 3 sao trở xuống thì phải nêu điểm chưa đạt.
- **R34** Chứng từ quan trọng kèm theo (cam kết, chấp thuận, công văn, biên bản làm việc… không nằm trong hợp đồng) có thể đặt hạn theo dõi.

*Phân bổ giá trị theo năm*

- **R35** Tổng giá trị toàn thời hạn dùng cho duyệt ký, ngưỡng thẩm quyền, bảo lãnh, tạm ứng. Doanh số / chi phí từng năm dùng giá trị thuộc năm, phân bổ theo thứ tự ưu tiên:
  - Hợp đồng điện: theo tiền điện các kỳ đã nhập; chưa có kỳ nào thì ước tính sản lượng dự kiến × đơn giá × số tháng, chia đều theo ngày.
  - Hợp đồng theo đơn giá: theo bảng khối lượng từng năm × đơn giá.
  - Hợp đồng định kỳ: cộng số tiền các kỳ theo năm của kỳ (bỏ kỳ Bỏ qua); chưa lập lịch thì tính theo số tiền kỳ × chu kỳ từ ngày bắt đầu.
  - Nhóm Xây dựng, Thương mại: theo ngày dự kiến các hạng mục tiến độ, tỷ lệ theo giá trị hạng mục; không có thì theo tỷ trọng; không có nữa thì chia đều số hạng mục.
  - Thời hạn trên 12 tháng: chia đều theo số ngày thuộc từng năm, phần lẻ dồn năm cuối.
  - Còn lại: toàn bộ vào năm ký.
  - Số trước thuế bằng phần phân bổ chia cho (1 + thuế suất).

**Edge case**

- **E1** Hai người cùng có quyền ở một bước (ví dụ hai Giám đốc của công ty khi hợp đồng chưa gán Giám đốc) bấm duyệt cùng lúc → chỉ lần đầu có hiệu lực. ⚠ Hiện hai lần bấm có thể cùng được ghi nhận, lịch kỳ bị lập hai lần.
- **E2** Công ty đang tạm ngừng kinh doanh → không lập hồ sơ mới; chứng từ thanh toán của công ty cũng bị chặn khi lập.
- **E3** Xoá đợt thanh toán đã có đề nghị thanh toán → bị chặn.
- **E4** Người phụ trách vắng (chưa gán, nghỉ việc, đang nghỉ phép đã duyệt) đúng kỳ của hợp đồng định kỳ → QLHĐ xác nhận đã nhận dịch vụ thay.
- **E5** Tệp bị đổi đuôi hoặc là tệp chạy được → phải bị từ chối. ⚠ Hiện chỉ kiểm tra dung lượng, không kiểm tra loại tệp.
- **E6** Phần mềm kế toán chưa kết nối hoặc lỗi khi gửi hợp đồng → hợp đồng được giữ lại, gửi ở lần đồng bộ sau. ⚠ Hiện nếu hợp đồng được sửa đúng lúc đang gửi thì thay đổi đó không được gửi lại.
- **E7** Có hơn 1.000 hợp đồng → danh sách phải hiện đủ hợp đồng người dùng được xem. ⚠ Hiện chỉ hiện 1.000 hợp đồng cập nhật gần nhất; hợp đồng cũ hơn chỉ thấy khi tìm theo từ khóa.
- **E8** Hợp đồng mua bán điện đã chạy hơn 24 tháng → giá trị theo năm phải tính đủ mọi kỳ đã nhập. ⚠ Hiện chỉ lấy 24 kỳ gần nhất, các năm cũ hơn bị thiếu (R35).
- **E9** Tổng các kỳ định kỳ khác tổng giá trị hợp đồng → vẫn phân bổ theo kỳ, hiện cảnh báo chênh lệch (R35).

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Người phụ trách hợp đồng | Lập, sửa, trình hồ sơ mình phụ trách; quản lý báo giá; lập phụ lục, nghiệm thu, đề nghị thanh toán / xuất hoá đơn; xác nhận nghiệm thu và đã nhận dịch vụ; đề nghị đính chính, đề nghị đổi thông tin quản lý; đánh giá đối tác. Chỉ xem hợp đồng mình phụ trách hoặc tự lập | `executor` |
| Người quản lý hợp đồng | Như người phụ trách, cho mọi hợp đồng của công ty được giao; thêm: lưu bản đã ký, chuyển trạng thái thực hiện, giao việc, đổi người phụ trách / công ty / loại / chiều, cập nhật sổ bảo lãnh, lập kế hoạch gói thầu, điều chỉnh tiến độ ký | `contract_mgr` |
| Pháp chế | Kết luận rà soát hợp đồng / phụ lục ở bước Pháp chế; đính kèm ý kiến; ban hành mẫu hợp đồng. Xem hợp đồng công ty được giao | `legal` |
| Giám đốc | Duyệt ký ở bước Giám đốc; duyệt đề nghị thanh toán, đính chính, đề xuất khối lượng, xoá tệp, bảo lãnh của khách hàng, gói thầu đến N; quản lý danh sách hạn chế; xem thống kê đối tác, dashboard. Xem hợp đồng công ty được giao | `director` |
| Chủ tịch | Duyệt ký ở bước Chủ tịch (và bước Giám đốc khi công ty chưa có Giám đốc); được duyệt mọi việc của Giám đốc công ty (đề nghị thanh toán, đính chính, xoá tệp, bảo lãnh…); duyệt gói thầu trên N; xác nhận đính chính; ban hành mẫu; xem tất cả | `chairman` |
| Kế toán trưởng nhóm, CFO | Xác nhận đính chính khi hợp đồng đã có hoá đơn / thanh toán. CFO xem tất cả | `group_chief` · `cfo` |
| Kế toán viên, KTTH | Lập và gửi đề nghị kỳ của hợp đồng định kỳ (khi được chọn là người lập); làm việc giao cho Kế toán. Xem hợp đồng công ty được giao | `staff` · `chief_accountant` |
| Kiểm soát nội bộ | Xem tất cả | `auditor` |
| Thành viên nghiệm thu, người được giao bước / hạng mục | Xác nhận hoặc chưa đồng ý nghiệm thu; xem hợp đồng liên quan | – |
| Người duyệt chi ở Thanh toán đối tác | Xem chứng từ đính kèm của đề nghị thanh toán; trả lại chứng từ | – |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Hợp đồng** | |
| ├ Quản lý hợp đồng › tab Hợp đồng | Lập, mở, tìm hợp đồng |
| ├ Quản lý hợp đồng › tab Việc của tôi | Rà soát, kiểm tra hồ sơ, duyệt ký, nghiệm thu, đề nghị thanh toán, làm việc được giao |
| ├ Quản lý hợp đồng › mở hợp đồng | Trình, duyệt, trả lại, chọn đối tác, nghiệm thu, đề nghị thanh toán, lập phụ lục, cập nhật bảo lãnh, tạm dừng, tất toán, đánh giá đối tác, quản lý tệp. Tab Tổng quan & duyệt, Báo giá & lựa chọn, Nghiệm thu, Thanh toán, Phụ lục, Bảo lãnh & bảo hành, Xử lý & việc giao, Đánh giá đối tác, Tệp hồ sơ |
| ├ Quản lý hợp đồng › tab Dashboard, Tiến độ tổng hợp | Xem toàn bộ hợp đồng |
| ├ Quản lý hợp đồng › tab Nhà thầu – NCC | Xem đánh giá đối tác; quản lý danh sách hạn chế |
| ├ Quản lý hợp đồng › tab Kế hoạch lựa chọn NT | Lập, phê duyệt kế hoạch gói thầu |
| └ Quản lý hợp đồng › tab Mẫu hợp đồng | Ban hành mẫu hợp đồng |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người phụ trách hợp đồng: lập, trình, nghiệm thu, đề nghị thanh toán | Phụ trách hợp đồng | Được giao công ty VHS; được chọn làm người phụ trách của hợp đồng | test.phutrachhd |
| Người quản lý hợp đồng: kiểm tra hồ sơ, lưu bản đã ký, tất toán | Quản lý hợp đồng | Được giao công ty VHS | test.qlhd |
| Pháp chế rà soát | Pháp chế | Được giao công ty VHS; chỉ có bước này khi giá trị gồm thuế trên 50 triệu | test.phapche |
| Giám đốc phụ trách: duyệt ký, duyệt đề nghị thanh toán | Giám đốc | Là Giám đốc của VHS hoặc được gán cho hợp đồng | test.giamdoc |
| Chủ tịch duyệt ký | Chủ tịch | Chỉ có bước này khi giá trị trên N, chỉ định, đối tác là công ty trong hệ thống, vượt dự toán gói thầu | test.chutich |
| Kế toán viên tiếp nhận chứng từ thanh toán | Kế toán viên | Được giao VHS; có quyền lập Thanh toán đối tác | test.ketoan |
| Các bước duyệt chi ở Thanh toán đối tác (khoản đến N) | KTTH, Kế toán trưởng nhóm, CFO, Giám đốc, Ngân quỹ | Theo tuyến của chứng từ thu chi | test.ktth → test.kttruong → test.cfo → test.giamdoc → test.nganquy |
| Xác nhận đính chính khi hợp đồng đã có hoá đơn hoặc thanh toán | Kế toán trưởng nhóm hoặc CFO | – | test.kttruong, test.cfo |
| Người chỉ xem | Kiểm soát nội bộ | – | test.ksnb |

**Kịch bản thử nhanh:**

1. Chuẩn bị: chọn một nhà cung cấp đã có trong danh mục của VHS (phần mềm Kế toán › Danh mục › Khách hàng, NCC, NV).
2. Đăng nhập test.phutrachhd → Hợp đồng › Quản lý hợp đồng › tab Hợp đồng → lập hợp đồng mua của VHS với nhà cung cấp đó, giá trị gồm thuế khoảng 100 triệu, hình thức chỉ định có ghi lý do, QLHĐ theo dõi là test.qlhd, đính kèm dự thảo → Trình duyệt ký. Mong đợi: hồ sơ ở Chờ Pháp chế rà soát.
3. test.phapche mở hồ sơ từ tab Việc của tôi, kết luận Đạt; tiếp theo test.qlhd kiểm tra hồ sơ và đồng ý. Mong đợi: hồ sơ chuyển Chờ Giám đốc duyệt; Tổng quan › Theo dõi luồng duyệt hiện đúng người đang giữ.
4. test.giamdoc rồi test.chutich duyệt ở Đề nghị › Việc chờ tôi duyệt. Mong đợi: hợp đồng Đang thực hiện; test.qlhd tải bản đã ký ở tab Tệp hồ sơ.
5. test.phutrachhd lập và xác nhận nghiệm thu ở tab Nghiệm thu, rồi lập đề nghị thanh toán ở tab Thanh toán, đính kèm chứng từ, gửi. test.giamdoc duyệt ở Việc chờ tôi duyệt. Mong đợi: có chứng từ mới ở Nghiệp vụ › Thanh toán đối tác; test.ketoan tiếp nhận, rồi test.ktth, test.kttruong, test.cfo, test.giamdoc duyệt và test.nganquy chi; đề nghị thanh toán chuyển Đã chi.
6. test.qlhd đánh giá đối tác ở tab Đánh giá đối tác, xác nhận Đã thực hiện xong rồi tất toán. Mong đợi: hợp đồng Hoàn thành. Muốn thử trả lại: ở bước 3 hoặc 4 người duyệt trả lại, hồ sơ về Soạn thảo và các ý kiến duyệt trước bị xoá.
