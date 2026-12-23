# Tên nghiệp vụ `MÃ`

> **Căn cứ:** [văn bản quyết định; file code] · **Cập nhật:** [dd/mm/yyyy]

**Mô tả:** [nghiệp vụ làm gì, cho ai, kết quả là gì]

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Người lập lập đề nghị"] --> B{"Người duyệt"}
    B -- "Trả lại" --> A
    B -- "Từ chối" --> X(["Đã từ chối"])
    B -- "Đồng ý" --> D
    subgraph K["Chức năng khác"]
        D["Người thực hiện làm tiếp"]
    end
    D --> E(["Kết thúc"])
```

**Các trường hợp**

| Trường hợp | Các bước duyệt | Mã |
|---|---|---|
| [điều kiện] | [bước → bước] | `ma → ma` |

## 2. Sơ đồ trạng thái

### 2.1. [Đối tượng chính]

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Chờ duyệt" as pending
    state "Đã duyệt" as approved
    [*] --> draft: Tạo
    draft --> pending: Gửi duyệt
    pending --> draft: Trả lại
    pending --> approved: Duyệt
    approved --> [*]
```

**Ghi chú**

- [chuyển trạng thái không vẽ trong sơ đồ, mỗi ý một dòng]

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | [...] | `draft` | `create` · `return` |

### 2.2. [Đơn con, ví dụ Đề nghị gia hạn]

```mermaid
stateDiagram-v2
    state "Chờ trả lời" as wait
    state "Đồng ý" as ok
    state "Từ chối" as no
    state "Bị bỏ" as drop
    [*] --> wait: Gửi đề nghị
    wait --> ok: Đồng ý
    wait --> no: Từ chối
    wait --> drop: Đối tượng chính thay đổi trước khi trả lời
    ok --> [*]
    no --> [*]
    drop --> [*]
```

**Ghi chú**

- [khi nào được gửi; khi nào bị bỏ]

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ trả lời | [...] | `...` |

## 3. Input & Output

**Input** – thông tin người dùng nhập vào:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| [tên] | [Có / Không / Khi ...] | [độ dài, định dạng, giới hạn số lượng, dung lượng...] | `truong` |

**Theo loại** – điểm khác nhau giữa các loại:

| | [Loại 1] | [Loại 2] |
|---|---|---|
| Mã loại | `ma1` | `ma2` |
| [điểm khác] | [...] | [...] |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| [kết quả] | [...] | [...] | `...` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** [Một câu ngắn, khẳng định. Ví dụ: "Người lập không tự duyệt đề nghị của mình."]
- **R2** [Quy tắc có nhiều nhánh thì gom một R, tách gạch con:]
  - [nhánh 1]
  - [nhánh 2]

**Edge case**

- **E1** [Tình huống] → [kết quả].
- **E2** [Tình huống] → [kết quả cần có]. ⚠ Hiện [phần mềm đang làm gì].

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| [vai trò] | [được làm gì, ở trạng thái nào; xem được gì] | `role` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **[Nhóm menu]** | |
| ├ [Trang] | [Động từ ngắn: Tạo, Gửi duyệt, Duyệt, Trả lại...] |
| └ [Trang] | [...] |

---

<!-- ================= HƯỚNG DẪN VIẾT – XOÁ TỪ ĐÂY TRỞ XUỐNG KHI TẠO TÀI LIỆU ================= -->

## Hướng dẫn viết *(xoá phần này khi tạo tài liệu)*

Tài liệu mẫu đã duyệt: [GIAOVIEC-giao-viec.md](05-cong-viec-nghi-phep/GIAOVIEC-giao-viec.md).

**Phạm vi**

- Một tài liệu cho một nghiệp vụ: một đối tượng chính và vòng trạng thái của nó. Tạo, sửa, xoá, duyệt của cùng đối tượng viết chung một tài liệu.
- Các loại đi chung một luồng thì gộp, khác biệt ghi ở bảng "Theo loại".
- Đơn con gắn vào đối tượng chính (xin gia hạn, đề nghị dừng...) viết ở mục 2, mỗi đơn một mục con. Nghiệp vụ có luồng riêng hẳn thì viết tài liệu riêng.
- `MÃ` viết hoa, trùng tên module trong code (VD `PAYREQ` ↔ `payreq.py`). Tên file `MÃ-ten-khong-dau.md`, đặt trong `tai-lieu-nghiep-vu/NN-nhom/`.

**Văn phong**

- Người đọc gồm người không làm kỹ thuật (lãnh đạo, kế toán, nhân sự) và agent viết code.
- Thuần nghiệp vụ: nói việc gì xảy ra, không giải thích cơ chế phần mềm (cấu hình, bảng dữ liệu, khóa, kiểm tra theo nội dung...).
- Câu ngắn, cô đọng, mỗi câu một ý. Không viết đoạn văn dài.
- Mã trong code chỉ đặt ở cột **Mã** của các bảng, không đặt trong thân bài.
- Điều đã nói ở một chỗ thì không nhắc lại ở chỗ khác.
- Tiêu đề mục, tiêu đề bảng đặt tên tổng quát ("Các trường hợp", "Ghi chú"), không đặt tên kiểu câu dài.

**Từng mục**

- **Đầu tài liệu:** chỉ Căn cứ và ngày cập nhật. Không ghi loại tài liệu, ký hiệu sơ đồ.
- **Mô tả:** một đoạn ngắn: làm gì, cho ai, kết quả là gì.
- **Không có mục Yêu cầu kỹ thuật:** giới hạn (dung lượng, số lượng, độ dài) ghi ở cột Ràng buộc của bảng Input hoặc thành một quy tắc.
- **1. Luồng hoạt động:**
  - Một sơ đồ, nhìn từ phía người dùng. Không vẽ bước phần mềm tự chạy.
  - Mỗi mũi tên rời bước duyệt ghi đúng tên thao tác: Đồng ý, Trả lại, Từ chối, Không đồng ý... Thao tác nào có thật thì vẽ, kể cả đơn con (xin gia hạn, đề nghị dừng) nếu người dùng thường gặp.
  - Không viết diễn giải dưới sơ đồ, không nhắc lại R, E.
  - Bảng **Các trường hợp** chỉ có khi tuyến duyệt khác nhau theo điều kiện (theo số tiền, người lập, công ty...). Mỗi dòng một trường hợp. Không có thì bỏ bảng.
- **2. Sơ đồ trạng thái:**
  - 2.1 cho đối tượng chính; 2.2, 2.3... cho từng đơn con. Không có đơn con thì không cần đánh số con.
  - Mỗi trạng thái là một giá trị lưu trong phần mềm; sơ đồ hiện tên tiếng Việt (`state "Nháp" as draft`). Chỉ vẽ luồng chính, khoảng 12 mũi tên trở xuống.
  - **Ghi chú** dưới sơ đồ: gạch đầu dòng ngắn cho chuyển trạng thái không vẽ được. Không viết đoạn văn.
  - Bảng trạng thái của đối tượng chính có thêm cột **Mã thao tác dẫn tới**.
- **3. Input & Output:** ràng buộc của từng trường ghi ở bảng Input; Quy tắc không chép lại.
- **4. Quy tắc & Edge case:**
  - Không có dòng chú thích dưới tiêu đề mục.
  - **Quy tắc:** câu ngắn, khẳng định. Các ý cùng một chủ đề gom thành một R, tách gạch con. Quy tắc phạm vi theo vai trò thì dùng bảng nhỏ.
  - **Edge case:** "tình huống → kết quả", một hai câu. Tình huống kéo theo nhiều hệ quả thì tách gạch con. Hơn khoảng 8 dòng thì chia nhóm bằng tiêu đề nghiêng (*Khi tạo*, *Khi duyệt*...).
  - Chỗ phần mềm chưa làm đúng: thêm "⚠ Hiện ..." ngay trong dòng đó.
  - Không lặp ý đã có ở Input (giới hạn trường), Output (thông báo, lịch sử), Phân quyền (ai làm gì) hoặc Sơ đồ trạng thái.
- **5. Phân quyền:** mỗi vai trò ghi được làm gì, ở trạng thái nào, xem được gì.
- **6. Trang chức năng:**
  - Chỉ các trang thuộc chức năng này. Không liệt kê trang của chức năng khác hay trang gom chung (Việc chờ tôi duyệt, Dashboard).
  - Nhóm menu in đậm, trang con dùng `├` `└`, không lặp tên nhóm.
  - Cột Chức năng: động từ ngắn (Tạo, Giao việc, Duyệt, Trả lại, Xem...).
- **Không có mục Thuật ngữ và Chức năng liên quan.** Từ cần giải thích thì giải thích ngắn ngay trong quy tắc dùng nó.
- **Tài khoản kiểm thử** không thuộc template. Tài liệu nào cần thì thêm thành mục cuối, sau mục 6.

**Đánh số**

- Quy tắc R1, R2...; edge case E1, E2.... Tài liệu khác nhắc tới thì ghi `MÃ-R1`.
- Khi tài liệu đã được dùng (có test, commit hoặc tài liệu khác trỏ tới), số đã dùng không đánh lại cho việc khác.

**Rà trước khi xong:** hai người cùng thao tác một lúc · thao tác khi không có quyền hoặc sai trạng thái · dữ liệu liên quan bị ngừng dùng, bị xoá · phần mềm khác lỗi hoặc chưa kết nối · số lượng lớn · tệp giả dạng, quá cỡ · từ chối, trả lại không ghi lý do.
