# <Tên nghiệp vụ> `<MÃ>`

> **Loại tài liệu:** <Đặc tả chức năng mới | Mô tả chức năng đang chạy> · **Căn cứ:** <văn bản quyết định; file code> · **Cập nhật:** <dd/mm/yyyy>
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** <nghiệp vụ làm gì, cho ai, kết quả là gì>

**Yêu cầu kỹ thuật:** <khối lượng, thời gian phản hồi, thời gian lưu…>

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["<Người> <làm gì>"] --> B{"<Người duyệt>"}
    B -- "Trả lại" --> A
    B -- "Đồng ý" --> D
    subgraph X["<Chức năng khác>"]
        D["<Người> <làm gì>"]
    end
    D --> E(["Kết thúc"])
```

<Diễn giải luồng bằng vài câu: ai làm gì, chuyển cho ai, kết thúc ra sao.>

**Tuyến duyệt**

<Tuyến duyệt phụ thuộc vào …:>

| Người lập | Bước duyệt | Mã |
|---|---|---|
| <điều kiện> | <bước → bước> | `<ma → ma>` |

- <ngoại lệ>

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "<Tên trạng thái>" as <ma>
    [*] --> draft: Tạo
    draft --> <ma>: <việc>
    <ma> --> [*]
```

<Diễn giải những chuyển trạng thái không vẽ trong sơ đồ.>

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Nháp | <…> | `draft` |
| <Tên> | <…> | `<ma>` |

## 3. Input & Output

**Input** – thông tin người dùng nhập vào:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| <tên> | <Có / Không / Khi …> | <…> | `<truong>` |

**Theo loại** – điểm khác nhau giữa các loại:

| | <Loại 1> | <Loại 2> |
|---|---|---|
| Mã loại | `<ma1>` | `<ma2>` |
| Thông tin bắt buộc thêm | <…> | <…> |
| Kiểm tra khi gửi | <…> | <…> |
| Kết quả sinh ra | <…> | <…> |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| <kết quả> | <…> | <…> | <…> |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** <Câu khẳng định đầy đủ, ví dụ: "Người lập không được tự duyệt đề nghị của mình.">

**Edge case**

- **E1** <Tình huống> → <phần mềm xử lý thế nào> (R1).
- **E2** <Tình huống> → <phần mềm cần xử lý thế nào>. ⚠ Hiện <phần mềm đang làm gì>.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| <vai trò> | <được làm gì, ở trạng thái nào; xem được gì> | `<role>` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| <từ> | <nghĩa> | <…> |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| <chức năng> | <cung cấp gì cho nghiệp vụ này, nhận gì từ nghiệp vụ này> |

---

<!-- ================= HƯỚNG DẪN VIẾT – XOÁ TỪ ĐÂY TRỞ XUỐNG KHI TẠO TÀI LIỆU ================= -->

## Hướng dẫn viết *(xoá phần này khi tạo tài liệu)*

**Phạm vi**

- Một tài liệu cho một nghiệp vụ: một đối tượng chính có một vòng trạng thái (VD Đề nghị tạm ứng / thanh toán, Quản lý công việc). Tạo, sửa, xoá, duyệt… của cùng đối tượng viết chung một tài liệu, không tách từng thao tác.
- Các loại đi chung một luồng thì gộp, ghi khác biệt ở bảng "Theo loại". Phần có luồng hoặc trạng thái riêng (VD đề nghị lùi hạn) thì viết tài liệu riêng và nêu ở mục Chức năng liên quan.
- `<MÃ>` viết hoa, trùng tên module trong code (VD `PAYREQ` ↔ `payreq.py`). Tên file: `<MÃ>-<ten-khong-dau>.md`, đặt trong `<app>/docs/nghiep-vu/`.

**Người đọc và văn phong**

- Người đọc gồm cả người không làm kỹ thuật (lãnh đạo, kế toán) và agent viết code. Viết tự nhiên, dễ hiểu như tài liệu mô tả chức năng: câu đầy đủ, có chủ ngữ rõ ràng, VD "Khi kế toán trả lại chứng từ, phần mềm hủy…".
- Dùng tên nghiệp vụ trong thân bài ("Bị trả lại", "Người nhận tiền"). Mã trong code chỉ đặt ở cột **Mã** bên phải các bảng; mục Chức năng liên quan không ghi mã.
- Không viết kiểu rút gọn bằng ký hiệu; hạn chế viết tắt, viết tắt nào dùng thì giải thích ở mục Thuật ngữ.
- Mỗi bảng có một câu dẫn ngắn nói bảng đó là gì. Điều bảng đã nói thì không lặp lại ở chỗ khác.

**Từng mục**

- **Mô tả:** một đoạn ngắn để người đọc nắm nhanh nghiệp vụ làm gì, cho ai, kết quả là gì. Không giải thích từng loại, từng bước.
- **Luồng hoạt động:** một sơ đồ duy nhất, nhìn từ phía người dùng: chỉ các bước người làm và bước duyệt, không vẽ bước phần mềm tự chạy. Nhiều tuyến duyệt thì gộp thành một nút "Duyệt theo tuyến" và ghi chi tiết ở bảng Tuyến duyệt. Dưới sơ đồ có vài câu diễn giải.
- **Sơ đồ trạng thái:** mỗi trạng thái là đúng một giá trị lưu trong phần mềm; trong sơ đồ hiện tên tiếng Việt (`state "Nháp" as draft`). Chỉ vẽ luồng chính (khoảng 12 mũi tên trở xuống), các chuyển trạng thái còn lại diễn giải bằng lời ngay dưới sơ đồ.
- **Sơ đồ nói chung:** Mermaid thuần, không tô màu. Chỉ dùng chữ nhật (một bước), thoi (bước duyệt), bo tròn (kết thúc) và khung (bước ở chức năng khác).
- **Input & Output:** ràng buộc của từng trường ghi ở bảng Input; Quy tắc không chép lại.
- **Quy tắc:** mỗi quy tắc là một câu khẳng định, chỉ một ý.
- **Edge case:** viết "tình huống → phần mềm xử lý thế nào", ghi kèm mã quy tắc liên quan. Chỗ phần mềm chưa làm đúng thêm "⚠ Hiện …" ngay trong dòng đó. Nhiều hơn khoảng 8 dòng thì chia nhóm.
- **Phân quyền:** mỗi vai trò ghi được làm gì, ở trạng thái nào, và xem được gì.
- **Thuật ngữ:** một bảng duy nhất `Thuật ngữ | Nghĩa | Mã`, nghĩa viết bằng lời thường.

**Đánh số**

- Quy tắc đánh R1, R2…; edge case đánh E1, E2…. Khi tài liệu đã được dùng (có test, commit hoặc tài liệu khác trỏ tới), số đã dùng không đánh lại cho việc khác. Tài liệu khác nhắc tới thì ghi `<MÃ>-R1`.

**Rà trước khi xong:** hai người cùng thao tác một lúc, trùng số · gọi thẳng vào phần mềm khi không có quyền hoặc sai trạng thái · dữ liệu liên quan bị ngừng dùng, bị xoá · phần mềm khác lỗi hoặc chưa kết nối · số lượng lớn · tệp giả đuôi, quá cỡ · từ chối / trả lại không ghi lý do.
