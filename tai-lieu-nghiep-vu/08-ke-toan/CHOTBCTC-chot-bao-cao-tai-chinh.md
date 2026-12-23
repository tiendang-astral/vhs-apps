# Chốt báo cáo tài chính kỳ `CHOTBCTC`

> **Căn cứ:** Quyết định Chủ tịch ngày 25/11/2026; Thông tư 99/2025/TT-BTC (Điều 16, 17, Phụ lục IV); mã nguồn `Timori-ke-toan-app/fsclose.mjs`, `statements.mjs`, `bctcmeta.mjs`, `reports.mjs`, phần kết chuyển và người ký báo cáo trong `server.mjs`; `test-bctc.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Cuối mỗi quý, 6 tháng và năm, kế toán của từng công ty lập bộ báo cáo tài chính (BCTC) gồm Báo cáo tình hình tài chính (B01), Báo cáo kết quả hoạt động kinh doanh (B02), Báo cáo lưu chuyển tiền tệ (B03) và Bản thuyết minh (B09). Số liệu lấy tự động từ sổ sách đã ghi sổ; phần chữ của thuyết minh và việc phân loại ngắn hạn, dài hạn do Kế toán trưởng khai. Sau khi kết chuyển và khóa sổ đến hết kỳ, KTTH (kế toán tổng hợp, phụ trách công ty) lập và trình; Kế toán trưởng (người khác) duyệt hoặc trả lại. Báo cáo đã chốt ghi rõ người lập, người duyệt để Kiểm tra kế toán ở TIMORI ONE nêu tên người chịu trách nhiệm khi phát hiện sai sót trong kỳ đã chốt.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph CT["Chứng từ kế toán, Giá thành"]
        A["Kế toán ghi sổ đủ chứng từ, tính giá thành"]
    end
    A --> B["Kế toán trưởng kết chuyển cuối kỳ"]
    B --> C["Kế toán trưởng khóa sổ đến hết kỳ"]
    C --> D["Kế toán trưởng khai phân loại ngắn hạn, dài hạn, thuyết minh, người ký"]
    D --> E["KTTH lập và trình báo cáo kỳ"]
    E --> F{"Kế toán trưởng duyệt"}
    F -- "Trả lại" --> E
    F -- "Đồng ý" --> G(["Kết thúc"])
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chưa chốt" as none
    state "Chờ Kế toán trưởng duyệt" as submitted
    state "Đã duyệt" as approved
    state "Bị trả lại" as returned
    [*] --> none
    none --> submitted: Lập và trình
    submitted --> approved: Duyệt
    submitted --> returned: Trả lại
    returned --> submitted: Lập lại và trình
    approved --> [*]
```

**Ghi chú**

- Mỗi công ty có một hồ sơ chốt cho mỗi kỳ (R3).
- Đã duyệt là trạng thái cuối, không có thao tác hủy hay mở lại (E7).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chưa chốt | Chưa có hồ sơ chốt cho kỳ này | – | – |
| Chờ Kế toán trưởng duyệt | Đã trình, đang chờ duyệt. Từ đây kỳ coi như đã chốt (R6) | `submitted` | lập và trình (`POST /api/fs-close`) |
| Đã duyệt | Kế toán trưởng đã duyệt báo cáo kỳ | `approved` | `approve` |
| Bị trả lại | Kế toán trưởng trả lại kèm lý do; người lập sửa và trình lại | `returned` | `return` |

## 3. Input & Output

**Input** – thông tin kế toán nhập:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Kỳ báo cáo | Có | Quý 1–4, 6 tháng đầu năm hoặc năm; công ty phải khóa sổ đến hết ngày cuối kỳ (R1) | `period` (`2026-Q3`, `2026-H1`, `2026-Y`) |
| Ghi chú khi trình | Không | Tối đa 500 ký tự | `note` |
| Lý do trả lại | Khi trả lại | Không để trống; tối đa 500 ký tự | `note` |
| Kỳ kết chuyển | Có, khi kết chuyển | Từ ngày – đến ngày hợp lệ; ngày cuối không thuộc kỳ đã khóa (R5) | `from` · `to` |
| Chế độ kế toán | Có | TT99/2025 hoặc TT133/2016 (TT200/2014 không còn dùng) | `regime` |
| Người ký, nơi lập | Không | Nơi lập, người lập biểu, kế toán trưởng, giám đốc và chức danh, đơn vị dịch vụ kế toán và số chứng chỉ; mỗi mục tối đa 200 ký tự | `report_sign` |
| Phân loại ngắn hạn, dài hạn | Không | Phần còn trên 12 tháng (hoặc ngược lại) của khoản phải thu, phải trả, vay… để trình bày đúng trên B01. Theo ngày báo cáo: loại (phần dài hạn, phần ngắn hạn, tương đương tiền), tài khoản trong phạm vi của loại, bên Nợ / Có, đối tượng, số tiền lớn hơn 0; tối đa 500 dòng cho một ngày báo cáo | `bs_class` |
| Thuyết minh | Không | Phần chữ của B09 theo ngày báo cáo (đặc điểm hoạt động, chính sách kế toán, sự kiện sau kỳ…); mỗi mục tối đa 20.000 ký tự | `fs_notes` |

**Theo loại** – mẫu báo cáo theo độ dài kỳ:

| | Kỳ trọn năm dương lịch (01/01–31/12) | Kỳ khác (quý, 6 tháng, tháng) |
|---|---|---|
| Mẫu | B01-DN, B02-DN, B03-DN, B09-DN | B01a-DN, B02a-DN, B03a-DN, B09a-DN |
| Tiêu đề | Báo cáo năm | Báo cáo giữa niên độ; thuyết minh là thuyết minh chọn lọc |
| Dòng căn cứ dưới tiêu đề | Theo chế độ kế toán công ty khai | Theo chế độ kế toán công ty khai |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Chứng từ kết chuyển | Khi Kế toán trưởng kết chuyển | Chứng từ đã ghi sổ ngày cuối kỳ: kết chuyển giảm trừ doanh thu, doanh thu, chi phí sang 911, rồi lãi hoặc lỗ sang 4212; báo các TK 621–627 để lại cho tính giá thành | `closePeriod()` · `KC` |
| Bộ báo cáo B01, B02, B03, B09 | Mỗi khi mở báo cáo | Tính trực tiếp từ chứng từ đã ghi sổ (gồm cả khấu hao, dự phòng); kèm tên đơn vị, MST, địa chỉ (lấy từ Hồ sơ pháp lý), người ký, dòng căn cứ chế độ kế toán | `b01()` · `b02()` · `b03()` · `b09()` |
| Kiểm tra báo cáo | Khi mở Kiểm tra số liệu | Lỗi: B01 không cân (mã 280 khác mã 440), B03 không khớp số dư tiền TK 111–113; cảnh báo phân loại ngắn hạn, dài hạn | `checks()` |
| Hồ sơ chốt kỳ | Khi trình, duyệt, trả lại | Danh sách chốt BCTC của công ty: kỳ, trạng thái, người lập, người duyệt, thời điểm, ghi chú | `fs_close` |
| Người chịu trách nhiệm khâu BCTC | Khi Kiểm tra kế toán (TIMORI ONE) hỏi | Sai sót thuộc kỳ đã trình hoặc đã duyệt được gắn người lập và người duyệt báo cáo kỳ đó | `covering()` |
| Nhật ký | Mỗi thao tác | Nhật ký thao tác | `audit()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Chỉ lập và trình được khi công ty đã khóa sổ đến hết ngày cuối kỳ. Chưa khóa thì bị chặn, kèm ngày phải khóa đến.
- **R2** Người duyệt là Kế toán trưởng khác người lập.
  - Đăng nhập chung với TIMORI ONE: phải có chức danh chứa "Kế toán trưởng" ở TIMORI ONE (gồm cả Kế toán trưởng nhóm). Kế toán viên, người không có chức danh này bị chặn.
  - Phần mềm chạy riêng: mọi người có vai trò Kế toán trưởng hoặc Quản trị đều duyệt được.
- **R3** Mỗi công ty chỉ có một hồ sơ chốt cho một kỳ; Quý 3, 6 tháng và Năm là các hồ sơ riêng. Chỉ lập lại được khi hồ sơ đang Bị trả lại; kỳ đã trình hoặc đã duyệt thì bị chặn.
- **R4** Số liệu báo cáo chỉ lấy từ chứng từ đã ghi sổ. Báo cáo kết quả kinh doanh không tính chứng từ kết chuyển.
- **R5** Kết chuyển là bút toán cuối kỳ đưa doanh thu, chi phí về xác định kết quả kinh doanh (911) rồi sang lợi nhuận chưa phân phối (4212).
  - Mỗi ngày chỉ kết chuyển một lần; muốn chạy lại phải bỏ ghi sổ chứng từ kết chuyển cũ.
  - Không đụng tới chi phí sản xuất 621, 622, 623, 627; các tài khoản này kết chuyển ở Giá thành.
  - Ngày cuối kỳ thuộc kỳ đã khóa thì bị chặn, nên phải kết chuyển trước khi khóa sổ.
  - Không có số dư doanh thu, chi phí cần kết chuyển thì bị chặn và báo.
- **R6** Từ lúc trình, kỳ coi như đã chốt: chuyển dòng sang tài khoản chi tiết thuộc kỳ đó cần Chủ tịch xác nhận (xem HETHONGTK).

**Edge case**

- **E1** B01 không cân hoặc B03 không khớp số dư tiền → nên chặn trình. ⚠ Hiện chỉ báo lỗi ở Kiểm tra số liệu, vẫn cho trình và duyệt.
- **E2** Chưa kết chuyển cuối kỳ → nên chặn trình. ⚠ Hiện không kiểm tra; Kiểm tra số liệu chỉ ghi mức Thông tin "Chưa kết chuyển cuối kỳ".
- **E3** Công ty đăng ký chế độ TT133/2016 → báo cáo vẫn lập theo mẫu TT99 kèm cảnh báo để Kế toán trưởng chuyển mẫu hoặc đổi chế độ.
- **E4** Giữa lúc trình và lúc duyệt, Chủ tịch mở lại kỳ đã khóa → nên chặn duyệt. ⚠ Hiện bước duyệt không kiểm tra lại kỳ còn khóa.
- **E5** Chủ tịch mở lại kỳ đã có báo cáo được duyệt và kế toán sửa chứng từ → báo cáo cần quay về chờ chốt lại. ⚠ Hiện vẫn hiện Đã duyệt trong khi số liệu tính lại theo sổ mới, số đã duyệt không còn được giữ.
- **E6** Kế toán trưởng sửa phân loại ngắn hạn, dài hạn hoặc thuyết minh của ngày cuối một kỳ đã duyệt → nên bị chặn. ⚠ Hiện vẫn sửa được.
- **E7** Cần hủy một báo cáo đã duyệt để chốt lại → cần có thao tác. ⚠ Hiện không có cách hủy hay mở lại hồ sơ Đã duyệt.
- **E8** Còn chứng từ nháp trong kỳ khi kết chuyển → không chặn; chứng từ nháp không được tính. Kiểm tra số liệu nhắc "Chứng từ chưa ghi sổ".

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| KTTH, Kế toán trưởng | Kết chuyển; khai chế độ kế toán, người ký, phân loại ngắn hạn dài hạn, thuyết minh; lập và trình báo cáo kỳ; xem | `ktt` |
| Kế toán trưởng (chức danh ở TIMORI ONE) | Duyệt hoặc trả lại báo cáo do người khác lập (R2) | `ktt` + chức danh "Kế toán trưởng" |
| Kế toán viên | Xem báo cáo, hồ sơ chốt | `ketoan` |
| Chủ tịch, CFO, Kiểm soát nội bộ | Xem báo cáo, hồ sơ chốt; Chủ tịch mở lại kỳ đã khóa (xem CHUNGTUKT) | `viewer` |
| Quản trị hệ thống | Như Kế toán trưởng; duyệt được khi phần mềm chạy riêng | `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Cuối kỳ** (phần mềm Kế toán) | |
| ├ Kết chuyển & khóa sổ | Kết chuyển |
| └ Kết chuyển & khóa sổ › thẻ Chốt báo cáo tài chính | Lập và trình, Duyệt, Trả lại, Xem hồ sơ chốt |
| **Báo cáo tài chính & Thuế** (phần mềm Kế toán) | |
| ├ B01-DN Tình hình tài chính | Xem, In |
| ├ B02-DN Kết quả HĐKD | Xem, In |
| ├ B03-DN Lưu chuyển tiền tệ | Xem, In |
| ├ B09-DN Thuyết minh BCTC | Khai chế độ kế toán, người ký; Soạn thuyết minh |
| ├ Phân loại ngắn hạn – dài hạn | Khai phần dài hạn |
| └ Kiểm tra số liệu | Rà lỗi trước khi chốt |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Vai trò ghi theo phần mềm Kế toán (do TIMORI ONE cấp khi đăng nhập chung), trừ các bước làm ở TIMORI ONE. Mọi tài khoản test được giao công ty VHS; thử ở công ty VHS.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| KTTH lập và trình báo cáo kỳ | Kế toán trưởng | Chức danh ở TIMORI ONE là KTTH – Phụ trách kế toán | test.ktth |
| Kế toán trưởng kết chuyển, khóa sổ, khai thuyết minh, người ký | Kế toán trưởng | – | test.kttruong hoặc test.ktth |
| Kế toán trưởng duyệt hoặc trả lại | Kế toán trưởng | Chức danh ở TIMORI ONE có chữ "Kế toán trưởng" (test.kttruong là Kế toán trưởng nhóm; test.ktth không duyệt được); khác người lập | test.kttruong |
| Kế toán trưởng thứ hai, khi Kế toán trưởng nhóm tự lập | Kế toán trưởng | Chức danh có chữ "Kế toán trưởng", khác người lập, giao công ty VHS | Chưa có – cần tạo thêm một Kế toán trưởng nhóm thứ hai giao VHS, chỉ khi muốn thử trường hợp test.kttruong tự lập |
| Người xem báo cáo, hồ sơ chốt | Kế toán viên hoặc Chỉ xem | – | test.ketoan, test.cfo, test.ksnb |
| Chủ tịch mở lại kỳ đã khóa | Chỉ xem | Chức danh Chủ tịch ở TIMORI ONE | test.chutich |

**Kịch bản thử nhanh:**

1. Chuẩn bị: đăng nhập phần mềm Kế toán bằng test.kttruong, chọn VHS, vào Cuối kỳ › Kết chuyển & khóa sổ, khóa sổ đến 31/03/2026. Chứng từ có sẵn của VHS đều từ tháng 4/2026 nên việc khóa này ít ảnh hưởng tới các thử nghiệm khác.
2. Đăng nhập test.ktth, cùng trang, ở thẻ "Chốt báo cáo tài chính" chọn kỳ "Quý 1 2026" rồi bấm "Lập & trình duyệt". Mong đợi: dòng Quý 1/2026 ở trạng thái "Chờ Kế toán trưởng duyệt"; test.ktth không thấy nút Duyệt.
3. Đăng nhập test.kttruong, bấm "Trả lại" và ghi lý do. Mong đợi: trạng thái "Bị trả lại – lập lại".
4. test.ktth lập và trình lại; test.kttruong bấm "Duyệt". Mong đợi: trạng thái "Đã duyệt", cột "Kế toán trưởng duyệt" ghi tên và ngày.
5. Thử chặn: test.ktth chọn "Quý 2 2026" và bấm lập. Mong đợi: bị chặn với lý do phải khóa sổ đến hết kỳ (30/06/2026) (R1).
6. Thử xong, muốn trả VHS về chưa khóa sổ thì đăng nhập test.chutich, vào Kết chuyển & khóa sổ, bấm "Mở khóa".
