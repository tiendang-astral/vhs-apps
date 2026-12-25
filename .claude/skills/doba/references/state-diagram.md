# Sơ đồ trạng thái (mục 2)

Vẽ bằng Mermaid `stateDiagram-v2` (theo UML State Machine), nhúng thẳng trong file md.

## Khi nào có

- Chỉ khi nghiệp vụ có biểu mẫu đi qua nhiều trạng thái. Biểu mẫu nhập xong là lưu thì không vẽ.
- Mỗi biểu mẫu một mục con: 2.1 biểu mẫu chính; 2.2, 2.3... biểu mẫu kèm theo. Chỉ một biểu mẫu thì không đánh số con.

## Quy ước

- Mỗi trạng thái là một giá trị lưu trong phần mềm. Tên tiếng Việt kèm mã trong ngoặc: `state "Nháp (draft)" as draft`.
- Nhãn mũi tên là tên thao tác người dùng thấy: Gửi duyệt, Trả lại, Duyệt.
- Chỉ vẽ luồng chính, khoảng 12 mũi tên trở xuống. Chuyển trạng thái hiếm gặp ghi ở mục 3 hoặc 4.
- Dưới sơ đồ là bảng trạng thái: Trạng thái | Mã | Ý nghĩa.

## Mẫu

```mermaid
stateDiagram-v2
    state "Nháp (draft)" as draft
    state "Chờ duyệt (pending)" as pending
    state "Đã duyệt (approved)" as approved
    [*] --> draft: Tạo
    draft --> pending: Gửi duyệt
    pending --> draft: Trả lại
    pending --> approved: Duyệt
    approved --> [*]
```

| Trạng thái | Mã | Ý nghĩa |
|---|---|---|
| Nháp | `draft` | Người lập đang soạn, chưa ai khác thấy |

## Lỗi hay gặp

- Nhiều sơ đồ quá rộng: thêm `direction LR` hoặc tách trạng thái hiếm ra mục 3, 4.
- Trong nhãn không dùng dấu `:` thừa và ký tự `;`.
