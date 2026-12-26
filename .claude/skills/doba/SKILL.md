---
name: doba
description: Trích xuất và chuẩn hoá nghiệp vụ, đồng thời đề xuất bổ sung để nghiệp vụ chặt chẽ hơn. Đọc code, văn bản quy định hoặc tài liệu có sẵn, viết ra tài liệu nghiệp vụ chuẩn gồm swimlane (PlantUML), sơ đồ trạng thái (Mermaid), business rules, edge case, input/output. Dùng khi người dùng muốn viết, rà soát, chuẩn hoá tài liệu nghiệp vụ, mô tả luồng, vẽ swimlane, sơ đồ trạng thái, liệt kê business rules hoặc edge case của một chức năng.
---

# doba — Tài liệu nghiệp vụ

Khung tài liệu: [assets/template.md](assets/template.md).

Đọc thêm khi làm tới mục tương ứng:

- Mục 1 → [references/swimlane.md](references/swimlane.md)
- Mục 2 → [references/state-diagram.md](references/state-diagram.md)
- Mục 3, 4 và phần Đề xuất → [references/rules-edge-cases.md](references/rules-edge-cases.md)

## Người đọc

BA, software engineer, chủ tịch, giám đốc và agent viết code. Tài liệu phải:

- Lãnh đạo đọc hiểu được: nói bằng ngôn ngữ nghiệp vụ, không giải thích cơ chế phần mềm.
- Engineer và agent dựa vào đó viết code, viết test được: quy tắc đủ chính xác để kiểm chứng (ngưỡng, điều kiện, ai, khi nào).

## Cách làm

**Trích xuất** (từ code, văn bản quy định):

1. Đọc văn bản căn cứ và module tương ứng trong code để biết luồng, trạng thái, quyền, giới hạn thật.
2. Chép khung vào `<thư-mục-nhóm>/<CODE>-<ten-tieng-anh>.md` (xem Đặt tên), xoá mục không dùng.
3. Viết lần lượt mục 1 → 6.
4. Render sơ đồ: `bash .claude/skills/doba/scripts/render-diagrams.sh <file.md>`, mở ảnh kiểm tra.
5. Viết phần Đề xuất, rồi rà theo danh sách cuối file này.

**Chuẩn hoá** (tài liệu có sẵn): đưa nội dung vào khung, giữ nguyên số R/E đã dùng, đối chiếu lại với code. Chỗ tài liệu cũ và code khác nhau: ghi điều đúng nghiệp vụ, khác biệt đưa vào Đề xuất.

Không tự sửa code. Mọi chỗ phần mềm làm chưa đúng chỉ ghi ở Đề xuất.

## Đề xuất

Mục 3, 4, 5 mỗi mục có thể có phần **Đề xuất** ở cuối mục, gồm hai loại:

- **Chưa đúng:** phần mềm hiện làm khác quy tắc. Ghi hiện làm gì, cần làm gì.
- **Bổ sung:** quy tắc, edge case còn thiếu để nghiệp vụ chặt chẽ hơn. Ghi lý do (rủi ro nếu thiếu).

Đánh số D1, D2... liên tục trong cả tài liệu. Chi tiết ở reference.

## Đặt tên

| Thành phần | Quy ước | Ví dụ |
|---|---|---|
| Thư mục gốc | `business/` (ở root repo) | |
| Thư mục nhóm | `NN-kebab-case` tiếng Anh, `NN` là số thứ tự 2 chữ số | `05-tasks-leave` |
| `CODE` | Viết hoa, không dấu, trùng tên module trong code | `PAYREQ` ↔ `payreq.py` |
| File tài liệu | `CODE-kebab-case-tieng-anh.md` | `PAYREQ-advance-payment-request.md` |
| Ảnh swimlane | `<thư-mục-nhóm>/diagrams/CODE.png` | `05-tasks-leave/diagrams/GIAOVIEC.png` |
| Tiêu đề trong tài liệu | Tiếng Việt, kèm `CODE` | `# Giao việc GIAOVIEC` |

Tên tiếng Anh dùng thuật ngữ nghiệp vụ thông dụng, 2–4 từ, danh từ: `leave-request`, `bank-reconciliation`, `fixed-assets`. Không dùng từ viết tắt tự đặt.

## Phạm vi

- Một tài liệu cho một nghiệp vụ. Tạo, sửa, xoá, duyệt của cùng một việc viết chung.
- Biểu mẫu kèm theo (xin gia hạn, đề nghị dừng...) viết chung tài liệu, mỗi biểu mẫu một mục con ở mục 2 và mục 5. Nghiệp vụ có luồng riêng hẳn thì viết tài liệu riêng.
- Mỗi nghiệp vụ gồm 1 file md và 1 ảnh swimlane trong `diagrams/`. Mã nguồn sơ đồ nằm trong file md; ảnh là bản render, không nhúng vào md.

## Văn phong

- Ưu tiên viết ngắn gọn, cô đọng nhưng đầy đủ.
- Thuần nghiệp vụ: nói việc gì xảy ra, không mô tả cơ chế phần mềm (bảng dữ liệu, API, khóa, cấu hình...).
- Mã trong code chỉ xuất hiện ở mục 2: trong ngoặc sau tên trạng thái và cột Mã của bảng trạng thái.

## Từng mục

- **Đầu tài liệu:** Căn cứ và ngày cập nhật. **Mô tả:** một đoạn ngắn: làm gì, cho ai, kết quả là gì.
- **1. Luồng hoạt động:** một swimlane cho luồng chính, đủ các nhánh rẽ.
- **2. Sơ đồ trạng thái:** chỉ khi có biểu mẫu đi qua nhiều trạng thái. Mỗi biểu mẫu một sơ đồ và một bảng trạng thái.
- **3. Quy tắc nghiệp vụ** và **4. Edge case:** theo các nhóm ý trong reference. Không lặp luồng mục 1, trạng thái mục 2.
- **5. Input & Output:** mỗi biểu mẫu một mục con.
  - **Input:** Trường, Mô tả, Ràng buộc, Ví dụ. Bắt buộc hay không ghi ở cột Ràng buộc.
  - **Output:** kết quả xử lý; dữ liệu mới tạo ra; thông báo, phản hồi cho các bên; thay đổi tới phần mềm khác nếu có.
- **6. Trang chức năng:** chỉ trang thuộc chức năng này, không liệt kê trang gom chung (Việc chờ tôi duyệt, Dashboard). Nhóm menu in đậm, trang con dùng `├` `└`. Cột Chức năng là động từ ngắn.
- Mục riêng của từng tài liệu (tài khoản kiểm thử...) thêm sau mục 6.

## Đánh số

- Quy tắc R1, R2...; edge case E1, E2...; đề xuất D1, D2.... Tài liệu khác nhắc tới thì ghi `CODE-R1`.
- Tài liệu đã được dùng (có test, commit hoặc tài liệu khác trỏ tới) thì số đã dùng không đánh lại cho việc khác. Đề xuất đã làm xong thì xoá, không dùng lại số.

## Rà trước khi xong

- [ ] Ảnh `diagrams/CODE.png` đã render lại sau lần sửa sơ đồ cuối, mở ra xem: bước nằm đúng làn, đường nối không nằm sát vạch chia làn.
- [ ] Swimlane đủ nhánh: mọi điểm quyết định ghi tên thao tác trên từng nhánh.
- [ ] Mỗi trạng thái trong code có trong bảng trạng thái, và ngược lại.
- [ ] Mỗi quy tắc kiểm chứng được: có ngưỡng, điều kiện, đối tượng rõ ràng.
- [ ] Đã rà đủ các nhóm edge case trong reference; nhóm nào thiếu mà có rủi ro thì có Đề xuất.
- [ ] Không có mã code, tên bảng, API trong thân bài.
- [ ] Tên file, thư mục đúng quy ước Đặt tên.
- [ ] Đã xoá mục không dùng và các chỗ `[...]` của khung.
