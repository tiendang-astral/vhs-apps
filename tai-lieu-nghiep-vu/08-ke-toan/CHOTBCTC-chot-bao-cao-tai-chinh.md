# Chốt báo cáo tài chính kỳ `CHOTBCTC`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quyết định Chủ tịch ngày 25/11/2026; Thông tư 99/2025/TT-BTC (Điều 16, 17, Phụ lục IV); mã nguồn `Timori-ke-toan-app/fsclose.mjs`, `statements.mjs`, `bctcmeta.mjs`, `reports.mjs`, phần kết chuyển và người ký báo cáo trong `server.mjs`; `test-bctc.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Cuối mỗi quý, 6 tháng và năm, kế toán của từng công ty lập bộ báo cáo tài chính gồm Báo cáo tình hình tài chính (B01), Báo cáo kết quả hoạt động kinh doanh (B02), Báo cáo lưu chuyển tiền tệ (B03) và Bản thuyết minh (B09). Số liệu lấy tự động từ sổ sách đã ghi sổ; phần chữ của thuyết minh và việc phân loại ngắn hạn, dài hạn do Kế toán trưởng khai. Sau khi kết chuyển và khóa sổ đến hết kỳ, KTTH lập và trình; Kế toán trưởng (người khác) duyệt hoặc trả lại. Báo cáo đã chốt ghi rõ người lập, người duyệt để Kiểm tra kế toán ở TIMORI ONE nêu tên người chịu trách nhiệm khi phát hiện sai sót trong kỳ đã chốt.

**Yêu cầu kỹ thuật:** Kỳ chốt gồm Quý 1–4, 6 tháng đầu năm và Năm. Ghi chú khi trình, duyệt tối đa 500 ký tự; mỗi mục thuyết minh tối đa 20.000 ký tự; tối đa 500 dòng phân loại ngắn hạn, dài hạn cho một ngày báo cáo. Chưa có số liệu về khối lượng.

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

Trước khi chốt, kế toán ghi sổ đủ chứng từ của kỳ và tính giá thành nếu có. Kế toán trưởng chạy kết chuyển xác định kết quả kinh doanh, rồi khóa sổ đến ngày cuối kỳ. Kế toán trưởng khai các thông tin trình bày: chế độ kế toán, người lập, kế toán trưởng, giám đốc ký, đơn vị dịch vụ kế toán (nếu có), phân loại phần dài hạn của các khoản phải thu, phải trả và phần chữ của thuyết minh. KTTH bấm lập và trình kỳ báo cáo. Một Kế toán trưởng khác người lập xem báo cáo, rồi duyệt hoặc trả lại kèm lý do; bị trả lại thì người lập sửa và trình lại.

**Tuyến duyệt**

| Người lập | Bước duyệt | Mã |
|---|---|---|
| KTTH hoặc Kế toán trưởng | Kế toán trưởng khác người lập | `submitted → approved` |

- Khi đăng nhập chung với TIMORI ONE, người duyệt phải có chức danh chứa "Kế toán trưởng" ở TIMORI ONE (gồm cả Kế toán trưởng nhóm). Khi phần mềm chạy riêng, mọi người có vai trò Kế toán trưởng hoặc Quản trị đều duyệt được.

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

Mỗi công ty có một hồ sơ chốt cho mỗi kỳ (ví dụ Quý 3/2026, 6 tháng 2026, Năm 2026 là ba hồ sơ riêng). Báo cáo đã duyệt không có thao tác hủy hay mở lại.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chưa chốt | Chưa có hồ sơ chốt cho kỳ này | – |
| Chờ Kế toán trưởng duyệt | Đã trình, đang chờ duyệt. Từ đây các dòng thuộc kỳ coi như kỳ đã chốt khi tách tài khoản | `submitted` |
| Đã duyệt | Kế toán trưởng đã duyệt báo cáo kỳ | `approved` |
| Bị trả lại | Kế toán trưởng trả lại kèm lý do; người lập sửa và trình lại | `returned` |

## 3. Input & Output

**Input** – thông tin kế toán nhập:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Kỳ báo cáo | Có | Quý, 6 tháng đầu năm hoặc năm; công ty phải khóa sổ đến hết ngày cuối kỳ | `period` (`2026-Q3`, `2026-H1`, `2026-Y`) |
| Ghi chú khi trình | Không | Tối đa 500 ký tự | `note` |
| Lý do trả lại | Khi trả lại | Không để trống | `note` |
| Kỳ kết chuyển | Có, khi kết chuyển | Từ ngày – đến ngày hợp lệ; ngày cuối không thuộc kỳ đã khóa | `from` · `to` |
| Chế độ kế toán | Có | TT99/2025 hoặc TT133/2016 (TT200/2014 không còn dùng) | `regime` |
| Người ký, nơi lập | Không | Nơi lập, người lập biểu, kế toán trưởng, giám đốc và chức danh, đơn vị dịch vụ kế toán và số chứng chỉ; mỗi mục tối đa 200 ký tự | `report_sign` |
| Phân loại ngắn hạn, dài hạn | Không | Theo ngày báo cáo: loại (phần dài hạn, phần ngắn hạn, tương đương tiền), tài khoản trong phạm vi của loại, bên Nợ / Có, đối tượng, số tiền lớn hơn 0 | `bs_class` |
| Thuyết minh | Không | Phần chữ của B09 theo ngày báo cáo (đặc điểm hoạt động, chính sách kế toán, sự kiện sau kỳ…) | `fs_notes` |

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
| Bộ báo cáo B01, B02, B03, B09 | Mỗi khi mở báo cáo | Tính trực tiếp từ chứng từ đã ghi sổ; kèm tên đơn vị, MST, địa chỉ, người ký, dòng căn cứ chế độ kế toán | `b01()` · `b02()` · `b03()` · `b09()` |
| Kiểm tra báo cáo | Khi mở Kiểm tra số liệu | Lỗi: B01 không cân (mã 280 khác mã 440), B03 không khớp số dư tiền TK 111–113; cảnh báo phân loại ngắn hạn, dài hạn | `checks()` |
| Hồ sơ chốt kỳ | Khi trình, duyệt, trả lại | Danh sách chốt BCTC của công ty: kỳ, trạng thái, người lập, người duyệt, thời điểm, ghi chú | `fs_close` |
| Người chịu trách nhiệm khâu BCTC | Khi Kiểm tra kế toán (TIMORI ONE) hỏi | Sai sót thuộc kỳ đã trình hoặc đã duyệt được gắn người lập và người duyệt báo cáo kỳ đó | `covering()` |
| Nhật ký | Mỗi thao tác | Nhật ký thao tác | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ lập và trình được khi công ty đã khóa sổ đến hết ngày cuối kỳ.
- **R2** Người lập không được tự duyệt báo cáo của mình.
- **R3** Chỉ báo cáo đang chờ duyệt mới được duyệt hoặc trả lại.
- **R4** Trả lại phải ghi lý do.
- **R5** Mỗi công ty chỉ có một hồ sơ chốt cho một kỳ; chỉ lập lại được khi hồ sơ đang Bị trả lại.
- **R6** Số liệu báo cáo chỉ lấy từ chứng từ đã ghi sổ; báo cáo kết quả kinh doanh không tính chứng từ kết chuyển.
- **R7** Kỳ trọn năm dương lịch dùng mẫu năm; kỳ khác dùng mẫu giữa niên độ.
- **R8** Kết chuyển chỉ chạy một lần cho một ngày; muốn chạy lại phải bỏ ghi sổ chứng từ kết chuyển cũ.
- **R9** Kết chuyển không đụng tới chi phí sản xuất 621, 622, 623, 627; các tài khoản này kết chuyển ở Giá thành.
- **R10** Chỉ Kế toán trưởng khai chế độ kế toán, người ký, phân loại ngắn hạn dài hạn và thuyết minh.

**Edge case**

*Khi lập và trình*

- **E1** Chưa khóa sổ đến hết kỳ → chặn, nêu ngày phải khóa đến (R1).
- **E2** Kỳ đã trình hoặc đã duyệt → chặn lập lại (R5).
- **E3** B01 không cân hoặc B03 không khớp số dư tiền → nên chặn trình. ⚠ Hiện phần mềm chỉ báo lỗi ở Kiểm tra số liệu, vẫn cho trình và duyệt.
- **E4** Chưa kết chuyển cuối kỳ → nên chặn trình. ⚠ Hiện không kiểm tra; Kiểm tra số liệu chỉ ghi mức Thông tin "Chưa kết chuyển cuối kỳ".
- **E5** Công ty đăng ký chế độ TT133/2016 → báo cáo vẫn lập theo mẫu TT99 kèm cảnh báo để Kế toán trưởng chuyển mẫu hoặc đổi chế độ.

*Khi duyệt*

- **E6** Người lập tự bấm duyệt → chặn (R2).
- **E7** Kế toán viên hoặc người không có chức danh Kế toán trưởng bấm duyệt → chặn.
- **E8** Giữa lúc trình và lúc duyệt, Chủ tịch mở lại kỳ đã khóa → nên chặn duyệt. ⚠ Hiện bước duyệt không kiểm tra lại kỳ còn khóa.

*Sau khi duyệt*

- **E9** Chủ tịch mở lại kỳ đã có báo cáo được duyệt và kế toán sửa chứng từ → báo cáo cần quay về trạng thái chờ chốt lại. ⚠ Hiện báo cáo vẫn hiện Đã duyệt trong khi số liệu tính lại theo sổ mới, nên số đã duyệt không còn được giữ.
- **E10** Kế toán trưởng sửa phân loại ngắn hạn dài hạn hoặc thuyết minh của ngày cuối một kỳ đã duyệt → nên bị chặn. ⚠ Hiện vẫn sửa được.
- **E11** Cần hủy một báo cáo đã duyệt để chốt lại → chưa có thao tác. ⚠ Hiện không có cách hủy hay mở lại hồ sơ Đã duyệt.

*Kết chuyển*

- **E12** Kết chuyển lần nữa cùng ngày → chặn, yêu cầu bỏ ghi sổ chứng từ cũ (R8).
- **E13** Không có số dư doanh thu, chi phí cần kết chuyển → chặn và báo.
- **E14** Còn chứng từ nháp trong kỳ khi kết chuyển → không chặn; chứng từ nháp không được tính. Kiểm tra số liệu nhắc "Chứng từ chưa ghi sổ".
- **E15** Ngày cuối kỳ kết chuyển thuộc kỳ đã khóa → chặn; vì vậy phải kết chuyển trước khi khóa sổ.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| KTTH, Kế toán trưởng | Kết chuyển; khai chế độ kế toán, người ký, phân loại ngắn hạn dài hạn, thuyết minh; lập và trình báo cáo kỳ; xem | `ktt` |
| Kế toán trưởng (chức danh ở TIMORI ONE) | Duyệt hoặc trả lại báo cáo do người khác lập | `ktt` + chức danh "Kế toán trưởng" |
| Kế toán viên | Xem báo cáo, hồ sơ chốt | `ketoan` |
| Chủ tịch, CFO, Kiểm soát nội bộ | Xem báo cáo, hồ sơ chốt; Chủ tịch mở lại kỳ đã khóa (xem CHUNGTUKT) | `viewer` |
| Quản trị hệ thống | Như Kế toán trưởng; duyệt được khi phần mềm chạy riêng | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| BCTC | Báo cáo tài chính | – |
| B01, B02, B03, B09 | Báo cáo tình hình tài chính, Báo cáo kết quả hoạt động kinh doanh, Báo cáo lưu chuyển tiền tệ, Bản thuyết minh | `b01` `b02` `b03` `b09` |
| Giữa niên độ | Báo cáo cho kỳ ngắn hơn một năm (quý, 6 tháng) | `interim` |
| Kết chuyển | Bút toán cuối kỳ đưa doanh thu, chi phí về xác định kết quả kinh doanh (911) rồi sang lợi nhuận chưa phân phối (4212) | `KC` |
| Phân loại ngắn hạn, dài hạn | Khai báo phần của khoản phải thu, phải trả, vay… còn trên 12 tháng (hoặc ngược lại) để trình bày đúng trên B01 | `bs_class` |
| KTTH | Kế toán tổng hợp, kế toán phụ trách công ty | – |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ kế toán | Cung cấp số liệu đã ghi sổ; khóa sổ đến hết kỳ là điều kiện để chốt; Chủ tịch mở lại kỳ ở đây |
| Giá thành công trình, dự án | Kết chuyển chi phí sản xuất trước khi kết chuyển kết quả kinh doanh |
| Tài sản cố định, Dự phòng | Cung cấp số liệu khấu hao, dự phòng cho B01, B09 |
| Hệ thống tài khoản | Kỳ đã trình, đã duyệt cần Chủ tịch xác nhận khi chuyển dòng sang tài khoản chi tiết |
| Kiểm tra kế toán hằng tuần (TIMORI ONE) | Nhận người lập, người duyệt báo cáo kỳ để nêu người chịu trách nhiệm sai sót |
| Hồ sơ pháp lý công ty | Cung cấp tên, MST, địa chỉ đơn vị trên báo cáo |
| Thuế | Tờ khai thuế lấy số từ cùng sổ sách |
