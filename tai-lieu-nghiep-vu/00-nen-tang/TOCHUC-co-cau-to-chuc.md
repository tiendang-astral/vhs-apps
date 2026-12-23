# Cơ cấu tổ chức `TOCHUC`

> **Căn cứ:** Quy định Chủ tịch ngày 15/11/2026, 16/11/2026, 19/11/2026, 20/11/2026, 11/12/2026 và 18/12/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/work.py` (phần tổ chức), `hrmaster.py`, `users.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Khai báo tập đoàn gồm những nhóm, công ty nào; mỗi công ty có phòng ban nào, ai làm trưởng phòng; mỗi người thuộc phòng ban, công ty nào và báo cáo cho ai. Từ đó phần mềm xác định cấp trên trực tiếp, cấp trên các cấp và Giám đốc của từng người. Mọi nghiệp vụ có bước duyệt (nghỉ phép, nhiệm vụ tháng, giao việc, đề nghị, thiết bị, nghỉ việc…) dùng chung các định nghĩa ở tài liệu này.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Chủ tịch hoặc Giám đốc thêm phòng ban"] --> B["Chủ tịch chỉ định trưởng phòng"]
    B --> C["Chủ tịch xếp người vào phòng ban, chỉ định cấp trên riêng khi cần"]
    H["HCNS khai nhân viên mới, đề xuất phòng ban"] -. "Khai báo được duyệt" .-> C
    C --> D(["Có hiệu lực ngay"])
    subgraph K["Chức năng khác"]
        E["Nghỉ phép, nhiệm vụ tháng, giao việc, đề nghị... lấy cấp trên và Giám đốc theo cơ cấu mới"]
    end
    D --> E
```

## 2. Sơ đồ trạng thái

**Ghi chú**

- Phòng ban, trưởng phòng, cấp trên không có trạng thái chờ duyệt: Chủ tịch, Giám đốc lưu là có hiệu lực ngay.
- Nhân viên mới do HCNS khai đi theo luồng khai báo HCNS (xem HOSONS). Phòng ban HCNS đề xuất chỉ có hiệu lực khi khai báo được duyệt.

## 3. Input & Output

**Input** – phòng ban:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Tên phòng ban | Có | Tối đa 120 ký tự; không trùng tên phòng khác cùng công ty | `name` |
| Công ty | Có | Một công ty, hoặc "Dùng chung – toàn tập đoàn". Không đổi được sau khi tạo | `company_id` |
| Trực thuộc phòng / ban | Không | Phòng cùng công ty, hoặc phòng ban dùng chung. Không được là chính phòng này hoặc phòng con của nó | `parent_id` |
| Trưởng phòng / người phụ trách | Không | Người đang làm việc. Chỉ Chủ tịch chọn. Người được chọn chưa thuộc phòng nào thì tự được xếp vào phòng này | `head_id` |

**Input** – người:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Phòng ban | Không | Bỏ trống là chưa xếp phòng | `dept_id` |
| Cấp trên trực tiếp (chỉ định riêng) | Không | Bỏ trống là theo trưởng phòng. Không được là chính mình hoặc người đang dưới quyền mình | `manager_id` |
| Công ty phân về (ký HĐLĐ, trả lương) | Không | Một công ty. Mã nhân viên cấp theo công ty này (VD VHS-0012) | `home_company_id` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Cây phòng ban và danh sách người | Mỗi khi xem | Trang Phòng ban & cấp trên: phòng ban, trưởng phòng, số người; mỗi người có công ty, phòng ban, chức danh, cấp trên trực tiếp. Người chưa xếp phòng đứng đầu | `org_view()` |
| Bảng cơ cấu tổ chức và tuyến báo cáo | Khi bấm tải | Tệp Word để ra thông báo toàn thể nhân viên: phòng ban, trưởng phòng, mỗi người một dòng với người báo cáo trực tiếp. Phạm vi như màn hình; không có lương, bảo hiểm | `org_chart_docx()` |
| Mã nhân viên mới | Khi đổi công ty phân về | Hồ sơ nhân sự; lịch sử ghi mã cũ và mã mới | `assign_code()` |
| Lịch sử | Mỗi lần tạo, sửa phòng ban, xếp phòng ban, chỉ định cấp trên | Ai làm, lúc nào, nội dung | `log()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Tập đoàn gồm các nhóm (Group). Mỗi công ty thuộc một nhóm. Hiện có 3 nhóm, 12 công ty:

  | Nhóm | Công ty |
  |---|---|
  | GROUP VHS | VHS, DP, MPN, VHS-LS |
  | GROUP TPE | TPE, APOLLO, VNEB, THA, KHA, ZEUS |
  | GROUP ASTRAL-X | ASTRAL-X, ASTRAL-SUB |

  Công ty mới, sửa, xóa công ty đi theo đề nghị khai báo (xem KHAIBAO).
- **R2** Cấp trên trực tiếp của một người lấy theo thứ tự sau:
  - Người được Chủ tịch chỉ định riêng.
  - Không có thì là trưởng phòng của phòng mình (trừ khi chính mình là trưởng phòng).
  - Phòng mình chưa có trưởng phòng thì lần lượt lấy trưởng phòng của phòng cấp trên.
  - Không có ai, kể cả người chưa xếp phòng, thì là Chủ tịch. Chủ tịch không có cấp trên.
  - Người đã nghỉ việc, bị khóa hoặc đã tắt Công việc & Nghỉ phép thì bỏ qua, lấy người kế tiếp. Bàn giao vị trí quản lý khi nghỉ việc: xem NGHIVIEC-R9.
- **R3** Cấp trên các cấp là cấp trên trực tiếp, cấp trên của cấp trên, lần lượt tới Chủ tịch. Người thuộc quyền (cấp dưới các cấp) là người nhận mình làm cấp trên các cấp.
- **R4** Công ty của một người:
  - Công ty phân về (ký HĐLĐ, trả lương): công ty khai riêng; không khai thì công ty của phòng ban; không có thì công ty được giao trên tài khoản, lấy công ty có trong hệ thống sớm nhất.
  - Người thuộc về công ty của phòng ban mình và mọi công ty được giao trên tài khoản. Giám đốc, HCNS của mọi công ty này đều xem được người đó, kể cả việc, nhiệm vụ.
- **R5** Phòng ban dùng chung là phòng cấp tập đoàn (kế toán dùng chung, HCNS, hợp đồng – pháp chế, KSNB…), không thuộc riêng công ty nào.
  - Người trong phòng dùng chung thuộc công ty được giao trên tài khoản và công ty phân về của họ.
  - Họ không thuộc phạm vi Giám đốc nào: Giám đốc không xem việc, nhiệm vụ của họ, nhưng giao việc được cho họ (xem GIAOVIEC-R1).
  - Phòng dùng chung không trực thuộc phòng của công ty.
- **R6** Giám đốc (Giám đốc khối, màn hình phân quyền ghi "Giám đốc nhóm") phụ trách các công ty được giao trên tài khoản; mọi công ty này phải cùng một nhóm. Giám đốc của một người:
  - Là Giám đốc được giao công ty phân về của người đó.
  - Nhiều Giám đốc cùng được giao thì lấy người phụ trách ít công ty nhất. Bằng nhau thì cả hai cùng là Giám đốc, ai cũng duyệt được.
  - Công ty chưa có Giám đốc thì lấy các Giám đốc phụ trách công ty khác cùng nhóm.
  - Người đó là Giám đốc, thuộc phòng ban dùng chung, hoặc không tìm được Giám đốc → Chủ tịch.
  - Nhiệm vụ tháng dùng cách chọn riêng (xem NVTHANG).
- **R7** Mỗi công ty chỉ một KTTH và một Kế toán trưởng nhóm đang hoạt động. Vai trò toàn tập đoàn (Chủ tịch, CFO, KSNB, Ngân quỹ, Quản trị hệ thống, Trưởng phòng HCNS, Kế toán ngân sách) không giao công ty. Cách giao vai trò, công ty: xem TAIKHOAN.
- **R8** Xếp người vào phòng ban của công ty khác:
  - Người đó được phân về công ty mới và cấp mã nhân viên mới.
  - Công ty cũ phải bỏ khỏi người đó. ⚠ Hiện công ty cũ vẫn còn trên tài khoản: Giám đốc, HCNS công ty cũ vẫn xem được người này tới khi bỏ công ty ở Tài khoản người dùng.
  - Điều chuyển công ty chính thức (hợp đồng, lương, bảo hiểm) đi theo DIEUCHUYEN.
- **R9** Chỉ xóa được phòng ban không còn phòng con và không còn nhân viên. Chuyển hết đi trước rồi mới xóa.

**Edge case**

- **E1** Đổi trưởng phòng hoặc cấp trên trong lúc có đơn đang chờ:
  - Đơn nghỉ phép, bản nhiệm vụ tháng: người duyệt là cấp trên tại lúc bấm duyệt. Đơn chuyển sang cấp trên mới; cấp trên cũ không duyệt được nữa. ⚠ Hiện cấp trên mới không được báo; đơn nghỉ phép vẫn ghi chờ cấp trên cũ duyệt.
  - Đề nghị tạm ứng / thanh toán, phiếu thiết bị: giữ trưởng bộ phận đã xác định lúc gửi (xem PAYREQ-R3, THIETBI-R2).
  - Việc đã giao giữ nguyên người giao. Cấp trên mới xem được việc của người thuộc quyền.
- **E2** Trưởng phòng cấp trên được xếp vào phòng con → phải bị chặn. ⚠ Hiện không bị chặn: hai trưởng phòng thành cấp trên trực tiếp của nhau, duyệt đơn cho nhau.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Chủ tịch | Thêm, sửa, xóa mọi phòng ban, kể cả phòng dùng chung; chỉ định trưởng phòng; xếp người vào phòng ban, chỉ định cấp trên riêng; đổi công ty phân về; chọn công ty ký HĐLĐ khi khai nhân viên mới. Xem mọi phòng ban, mọi người; thấy thêm danh sách tài khoản đã tắt Công việc & Nghỉ phép; tải bảng cơ cấu | `chairman` |
| Giám đốc | Thêm, sửa tên và phòng trực thuộc, xóa phòng ban công ty mình phụ trách; không đổi trưởng phòng, không sửa phòng dùng chung. Xem phòng ban các công ty đó và phòng dùng chung, người phân về các công ty đó; tải bảng cơ cấu | `director` |
| Trưởng phòng HCNS, nhân viên HCNS | Xem phòng ban và người trong phạm vi HCNS (xem HOSONS-R9); khai nhân viên mới kèm công ty ký HĐLĐ (công ty mình được giao) và phòng ban đề xuất; tải bảng cơ cấu. Không xếp phòng ban, không chỉ định cấp trên | `hr_head` · `hr` |
| Quản trị hệ thống | Xem phòng ban, mọi người; tải bảng cơ cấu. Không sửa | `admin` |
| Người khác | Không vào trang này | – |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nhân sự** | |
| └ Phòng ban & cấp trên | Thêm phòng ban, sửa, xóa phòng ban; xếp phòng ban, chỉ định cấp trên; tải bảng cơ cấu (Word); xem |

## 7. Tài khoản kiểm thử

Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Ba phòng ban test (Kinh doanh, Tài chính – Kế toán, Hành chính nhân sự) đều thuộc VHS; ba trưởng phòng được chỉ định riêng cấp trên là test.giamdoc.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người khai cơ cấu | Chủ tịch | – | test.chutich |
| Giám đốc sửa phòng ban | Giám đốc khối | Được giao công ty VHS | test.giamdoc |
| Trưởng phòng | Bất kỳ | Trưởng Phòng Kinh doanh (TEST) | test.truongbp |
| Nhân viên trong phòng | Nhân viên | Phòng Kinh doanh (TEST), không có cấp trên riêng | test.nhanvien |
| Người thay làm cấp trên | Bất kỳ | Trưởng phòng khác | test.kttruong |
| Người chưa có cấp trên | Nhân viên | VHS, không thuộc phòng ban nào | test.khongcaptren |
| Người ở công ty chưa có Giám đốc | Kế toán viên | MPN, không thuộc phòng ban nào | test.ketoan.mpn |

Chưa có tài khoản thuộc phòng ban dùng chung. Muốn thử R5 thì Chủ tịch tạo một phòng dùng chung và xếp một người vào.

**Kịch bản thử nhanh:**

1. Đăng nhập test.chutich → Nhân sự › Phòng ban & cấp trên. Mong đợi: cấp trên của test.nhanvien là test.truongbp; của test.truongbp là test.giamdoc; của test.khongcaptren là Chủ tịch (R2).
2. Đăng nhập test.giamdoc → Thêm phòng ban thuộc VHS, trực thuộc Phòng Kinh doanh (TEST). Mong đợi: lưu được; không chọn được công ty MPN, không đổi được trưởng phòng (mục 5). Xóa phòng vừa tạo. Mong đợi: xóa được (R9).
3. test.nhanvien xin nghỉ phép 3 ngày. Mong đợi: chờ test.truongbp xác nhận, rồi tới test.giamdoc là Giám đốc công ty VHS (R6).
4. test.nhanvien gửi thêm một đơn 1 ngày. test.chutich chỉ định cấp trên riêng của test.nhanvien là test.kttruong. Mong đợi: test.kttruong thấy và duyệt được đơn; test.truongbp không còn duyệt được (E1). Xong thì bỏ chỉ định riêng.
5. Đăng nhập test.ketoan.mpn → Công việc & Nghỉ phép › Nghỉ phép. Mong đợi: người duyệt là Chủ tịch vì chưa có cấp trên (R2).
