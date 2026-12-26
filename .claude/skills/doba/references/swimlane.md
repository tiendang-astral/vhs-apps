# Swimlane (mục 1)

Vẽ bằng PlantUML activity diagram (chuẩn UML). Mã nguồn đặt trong file md (khối `plantuml` ở mục 1), không nhúng ảnh vào md. Ảnh render ra `diagrams/CODE.png` bằng `scripts/render-diagrams.sh`, nằm trong thư mục nghiệp vụ. Cần `plantuml` (`brew install plantuml`); xem trong VSCode bằng extension `jebbs.plantuml`.

## Quy ước

- Mỗi vai trò một làn: `|Người lập|`. Làn xếp theo thứ tự xuất hiện trong luồng.
- Phần mềm khác tham gia luồng (phần mềm Kế toán, EasyInvoice...) là một làn riêng.
- Bước làm việc viết động từ trước: `:Lập đề nghị;`.
- Điểm quyết định ghi câu hỏi ngắn; mỗi nhánh ghi đúng tên thao tác: `then (Đồng ý)`, `else (Từ chối)`.
- Kết thúc không thành công: một bước tên kết quả rồi `stop`: `:Đề nghị bị từ chối;` `stop`.
- Nhãn dài xuống dòng bằng `\n`.
- `@startuml CODE` phải đặt tên bằng CODE để ảnh ra đúng `CODE.png`.

## Khối trong tài liệu

````markdown
```plantuml
@startuml CODE
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
...
@enduml
```
````

## Mẫu: duyệt có Trả lại, Từ chối

```plantuml
|Người lập|
start
repeat
  :Lập hoặc sửa đề nghị;
  |Người duyệt|
  :Xem xét;
  if (Quyết định) then (Từ chối)
    :Đề nghị bị từ chối;
    stop
  endif
repeat while (Quyết định) is (Trả lại) not (Đồng ý)
|Người thực hiện|
:Thực hiện;
stop
```

## Mẫu: có phần mềm khác tham gia

```plantuml
|Người dùng|
start
:Làm việc theo vai trò;
if (Dùng phần mềm Kế toán?) then (Có)
  |Phần mềm Kế toán|
  :Đăng nhập bằng cùng tài khoản;
  |TIMORI ONE|
  if (Đủ điều kiện?) then (Không)
    |Phần mềm Kế toán|
    :Bị từ chối;
    stop
  else (Có)
    |Phần mềm Kế toán|
    :Làm việc theo quyền kế toán;
  endif
else (Không)
endif
|Người dùng|
:Đăng xuất;
stop
```

## Mẫu: nhiều hơn hai lựa chọn

```plantuml
switch (Loại đề nghị?)
case (Tạm ứng)
  :...;
case (Thanh toán)
  :...;
endswitch
```

Tuyến duyệt khác nhau theo điều kiện (số tiền, công ty...): mỗi tuyến một nhánh `switch`/`if`, nhãn nhánh ghi điều kiện (`case (Từ 50 triệu)`). Ngưỡng chi tiết ghi ở quy tắc mục 3.

## Lỗi hay gặp

- Đường nối nằm sát vạch chia làn: độ rộng làn tự co theo nội dung, `swimlaneWidth` và `<style> swimlane { width } </style>` không có tác dụng (PlantUML 1.2026). Sửa bằng bố cục: đặt điểm rẽ và bước quay lại vào làn của người ra quyết định, đổi nhánh `then`/`else` cho đường vòng đi phía trong, thêm làn TIMORI ONE cho bước kiểm tra, hoặc rút ngắn nhãn nhánh.
- Quên chuyển làn: bước nằm nhầm làn người trước. Ghi `|Làn|` ngay trước bước khi đổi người.
- `if` không có `else` hiện nhánh trống không nhãn: thêm `else (Không)`.
- Dấu `;` cuối mỗi bước là bắt buộc. Trong nhãn không dùng `;`.
