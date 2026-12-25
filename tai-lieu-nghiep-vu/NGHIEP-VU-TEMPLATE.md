<!-- Khung tài liệu nghiệp vụ. Hướng dẫn viết: skill nghiep-vu-doc (.claude/skills/nghiep-vu-doc/SKILL.md). Xoá dòng này khi tạo tài liệu. -->

# Tên nghiệp vụ `MÃ`

> **Căn cứ:** [văn bản quyết định; file code] · **Cập nhật:** [dd/mm/yyyy]

**Mô tả:** [nghiệp vụ làm gì, cho ai, kết quả là gì]

---

## 1. Luồng hoạt động

![Luồng hoạt động](so-do/MÃ.png)

<details><summary>Mã nguồn sơ đồ</summary>

```plantuml
@startuml MÃ
skinparam defaultFontName Arial
skinparam swimlaneTitleFontStyle bold
skinparam swimlaneWidth 320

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
@enduml
```

</details>

**Các trường hợp**

| Trường hợp | Các bước duyệt |
|---|---|
| [điều kiện] | [bước → bước] |

## 2. Sơ đồ trạng thái

### 2.1. [Biểu mẫu chính]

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
| Nháp | `draft` | [...] |
| Chờ duyệt | `pending` | [...] |
| Đã duyệt | `approved` | [...] |

### 2.2. [Biểu mẫu kèm theo, ví dụ Đề nghị gia hạn]

[cùng một sơ đồ và một bảng như trên]

## 3. Quy tắc nghiệp vụ

- **R1** [Một câu ngắn, khẳng định.]
- **R2** [Quy tắc có nhiều nhánh thì gom một R, tách gạch con:]
  - [nhánh 1]
  - [nhánh 2]

## 4. Edge case

- **E1** [Tình huống] → [kết quả].
- **E2** [Tình huống] → [kết quả cần có]. ⚠ Hiện [phần mềm đang làm gì].

## 5. Input & Output

### 5.1. [Biểu mẫu chính]

**Input**

| Trường | Mô tả | Ràng buộc | Ví dụ |
|---|---|---|---|
| [tên] | [dùng để làm gì] | [bắt buộc hay không; độ dài, định dạng, giới hạn] | [giá trị mẫu] |

**Output**

| Kết quả | Khi nào | Ai nhận / ở đâu |
|---|---|---|
| [kết quả xử lý, dữ liệu mới, thông báo, thay đổi ở phần mềm khác] | [...] | [...] |

### 5.2. [Biểu mẫu kèm theo]

[cùng hai bảng như trên]

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **[Nhóm menu]** | |
| ├ [Trang] | [Động từ ngắn: Tạo, Gửi duyệt, Duyệt, Trả lại...] |
| └ [Trang] | [...] |
