# Hệ thống tài khoản và tách tài khoản chi tiết `HETHONGTK`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Thông tư 99/2025/TT-BTC; Quy chế hạch toán kế toán tập đoàn thông qua ngày 27/11/2026; mã nguồn `Timori-ke-toan-app/coa.mjs`, `coatpl.mjs`, `coasplit.mjs`, `banksplit.mjs`, phần danh mục tài khoản trong `server.mjs`; `test-he-thong-tk-tt99.mjs`, `test-tach-tk-ngan-hang.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Mỗi công ty có một hệ thống tài khoản riêng, nạp sẵn theo Thông tư 99 cộng các tài khoản chi tiết chung của tập đoàn. Kế toán trưởng chọn mảng kinh doanh (Năng lượng, Logistics, Phần mềm AI) để mở thêm tài khoản doanh thu và giá vốn của mảng đó, và tự mở thêm tài khoản chi tiết khi cần. Khi một tài khoản đã có bút toán cần chia thành các tài khoản con (ví dụ 511 thành 5111, 5113; 1121 thành từng ngân hàng), Kế toán trưởng mở tài khoản con rồi chuyển các dòng cũ sang tài khoản con; dòng thuộc kỳ đã khóa sổ hoặc đã chốt báo cáo cần Chủ tịch xác nhận. Tổng của tài khoản mẹ và báo cáo tài chính không thay đổi.

**Yêu cầu kỹ thuật:** Số hiệu tài khoản gồm 3 đến 8 chữ số. Mỗi lần chuyển tối đa 3.000 dòng (tách tài khoản chi tiết) hoặc 2.000 dòng (tách theo ngân hàng); màn hình hiện tối đa 1.500 và 1.000 dòng chờ chuyển. Tài khoản tiền gửi tách theo ngân hàng tự đánh số tối đa 9 tài khoản con. Phần mềm cập nhật hệ thống tài khoản mỗi lần khởi động.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán trưởng chọn mảng kinh doanh, mở TK chi tiết"] --> B["Kế toán trưởng mở TK con cho TK đang có bút toán"]
    B --> C["Kế toán trưởng chọn TK con cho từng dòng cũ, bấm Chuyển"]
    C -- "Có dòng kỳ đã khóa sổ, đã chốt BCTC" --> D{"Chủ tịch xác nhận"}
    D --> C
    C -- "Hết dòng" --> E["Kế toán trưởng sửa cấu hình còn trỏ vào TK mẹ"]
    E --> F(["Kết thúc"])
```

Kế toán trưởng chọn mảng kinh doanh cho công ty hoặc tự thêm tài khoản chi tiết. Với tài khoản mẹ đang có bút toán hoặc đang được cấu hình, phần mềm không tự mở tài khoản con mà đưa vào mục "Tách TK chi tiết" để Kế toán trưởng chủ động mở. Sau khi mở, các dòng cũ còn ghi vào tài khoản mẹ hiện ra kèm tài khoản con gợi ý; Kế toán trưởng chọn và bấm Chuyển. Dòng đã ghi sổ thuộc kỳ đã khóa sổ hoặc kỳ đã chốt báo cáo tài chính được giữ lại cho đến khi Chủ tịch xác nhận một lần cho tài khoản đó. Cuối cùng, Kế toán trưởng sửa những nơi cấu hình còn trỏ vào tài khoản mẹ mà phần mềm nêu ra (tài khoản ngân hàng, mã hàng, tài sản, nhân viên, ánh xạ đồng bộ). Tách tài khoản tiền gửi theo ngân hàng đi theo cùng luồng, khác ở bảng Theo loại.

## 2. Sơ đồ trạng thái

Sơ đồ dưới đây là vòng đời của một tài khoản mẹ khi tách tài khoản chi tiết.

```mermaid
stateDiagram-v2
    state "TK chi tiết đang dùng" as leaf
    state "Chờ tách" as pending
    state "Đã mở TK con, còn dòng cũ" as opened
    state "Chủ tịch đã xác nhận kỳ khóa" as chair
    state "Đã tách xong" as done
    [*] --> leaf
    leaf --> pending: Có TK chuẩn cần mở nhưng TK đang dùng
    pending --> opened: Kế toán trưởng mở TK con
    opened --> chair: Chủ tịch xác nhận
    opened --> done: Chuyển hết dòng
    chair --> done: Chuyển hết dòng
    done --> [*]
```

Tài khoản mẹ chưa có bút toán và không được cấu hình thì được thêm tài khoản con ngay khi khởi động hoặc khi chọn mảng kinh doanh, không qua bước Chờ tách. Các trạng thái này được phần mềm xác định từ danh mục tài khoản, các dòng chứng từ còn ghi vào tài khoản mẹ và lần xác nhận của Chủ tịch; riêng trạng thái của một tài khoản đơn lẻ chỉ có Đang theo dõi hoặc Ngừng theo dõi.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| TK chi tiết đang dùng | Tài khoản không có tài khoản con, ghi sổ được | `leafSet()` |
| Chờ tách | Có tài khoản con theo chuẩn chưa mở vì tài khoản mẹ đang có bút toán hoặc cấu hình | `missing()` với `safe=false` |
| Đã mở TK con, còn dòng cũ | Tài khoản mẹ đã thành tài khoản tổng hợp; còn dòng chứng từ ghi vào nó | `coa_split.opened_at` · `bank_split` |
| Chủ tịch đã xác nhận kỳ khóa | Được chuyển cả dòng thuộc kỳ đã khóa sổ, đã chốt BCTC | `locked_ok_at` |
| Đã tách xong | Không còn dòng nào ghi vào tài khoản mẹ | `remaining()` rỗng |
| Đang theo dõi / Ngừng theo dõi | Tài khoản dùng được hay không trong chứng từ mới | `accounts.active` |

## 3. Input & Output

**Input** – thông tin Kế toán trưởng nhập:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Số hiệu tài khoản | Có | 3–8 chữ số; tài khoản cấp 1 (3 số đầu) phải có sẵn | `code` |
| Tên tài khoản | Có | Tối đa 300 ký tự | `name` |
| Tính chất | Có | Dư Nợ, dư Có, lưỡng tính, hoặc không có số dư | `nature` (`D` `C` `L` `X`) |
| Đang theo dõi | Không | Mặc định có | `active` |
| Mảng kinh doanh | Khi chọn mảng | Năng lượng, Logistics, Phần mềm AI; một công ty chọn được nhiều mảng | `tpl` (`NL` `LOG` `AI`) |
| TK con cho từng dòng | Khi chuyển dòng | Phải là tài khoản chi tiết, thuộc đúng tài khoản mẹ | `items[].acc` |

**Theo loại** – hai cách tách tài khoản:

| | Tách TK chi tiết theo Thông tư 99 | Tách TK tiền gửi theo ngân hàng |
|---|---|---|
| Mã | `coa-split` | `bank-split` |
| Tài khoản áp dụng | Tài khoản mẹ có tài khoản con chuẩn chưa mở (ví dụ 511, 515, 635) | 1121, 1122 |
| TK con mở ra | Theo danh mục chuẩn TT99, tập đoàn, mảng kinh doanh | 11211, 11212… theo từng tài khoản ngân hàng đã duyệt, tên gồm ngân hàng và 4 số cuối |
| Gợi ý TK con cho dòng cũ | Chỉ có một TK con; diễn giải khớp tên TK; từ khóa trong diễn giải; TK đối tượng thường dùng | Diễn giải ghi ngân hàng hoặc số tài khoản; ngân hàng đối tượng thường dùng; công ty chỉ có một ngân hàng |
| Chuyển tự động | Không | Chứng từ nhận từ TIMORI ONE được chuyển theo tài khoản tiền bên đó |
| Cấu hình đi kèm | Phần mềm chỉ nêu nơi còn trỏ vào TK mẹ | Phần mềm tự gắn TK con vào tài khoản ngân hàng và ánh xạ đồng bộ; tài khoản ngân hàng duyệt sau cũng tự có TK con |
| Xác nhận của Chủ tịch | Một lần cho từng tài khoản mẹ | Một lần cho cả đợt của công ty |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Hệ thống tài khoản công ty mới | Khi tạo công ty | TT99 cộng tài khoản chung tập đoàn | `seedAccounts()` |
| Cập nhật theo TT99 | Mỗi lần khởi động | Đổi tên tài khoản về tên TT99 (khi tên đang là tên chuẩn cũ); thêm tài khoản con an toàn; ghi nhật ký | `sync()` |
| Danh sách Chờ tách | Khi mở thẻ Tách TK chi tiết | Tài khoản mẹ, tài khoản con sẽ mở, số dòng đang dùng, nơi cấu hình trỏ vào | `view()` |
| Dòng chứng từ đổi tài khoản | Khi bấm Chuyển | Chỉ đổi số hiệu tài khoản trên dòng, giữ số tiền; ghi nhật ký trên từng chứng từ | `apply()` |
| Bút toán tự lập vào TK chi tiết ưu tiên | Khi phân hệ tự lập bút toán vào tài khoản đã có TK con | Ví dụ 515 vào 5151, 635 vào 6351, 242 vào 2428, 632 vào 6328 | `PREF` · `leafFor()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ Kế toán trưởng thêm, sửa tài khoản, chọn mảng kinh doanh, mở tài khoản con và chuyển dòng.
- **R2** Phần mềm không tự mở tài khoản con cho tài khoản mẹ đang có bút toán hoặc đang được cấu hình, vì khi đó tài khoản mẹ thành tài khoản tổng hợp và không ghi sổ tiếp được.
- **R3** Chuyển dòng chỉ đổi sang tài khoản con của chính tài khoản mẹ đó; số tiền, tổng tài khoản mẹ và báo cáo tài chính không đổi.
- **R4** Dòng đã ghi sổ thuộc kỳ đã khóa sổ hoặc kỳ báo cáo đã trình, đã duyệt chỉ được chuyển sau khi Chủ tịch xác nhận.
- **R5** Mỗi lần chuyển dòng đều ghi nhật ký trên chứng từ, gồm tài khoản cũ, tài khoản mới và cách chọn.
- **R6** Khi cập nhật theo TT99, phần mềm chỉ đổi tên tài khoản nếu tên đang là tên chuẩn cũ; tên do Kế toán trưởng tự đặt được giữ nguyên.
- **R7** Phần mềm không tự thêm tài khoản cấp 1 mà công ty chưa có.
- **R8** Tài khoản 154 và 241 theo dõi theo công trình, dự án trên dòng chứng từ, không mở tài khoản con.
- **R9** Giá vốn mở theo đúng đuôi mã doanh thu (ví dụ 51134 Cho thuê kho đi với 63234).
- **R10** Mỗi công ty chỉ tách tài khoản tiền gửi theo ngân hàng một lần.

**Edge case**

*Tách tài khoản chi tiết*

- **E1** Tài khoản mẹ đang có bút toán khi cập nhật TT99 hoặc chọn mảng kinh doanh → không tự thêm tài khoản con, đưa vào danh sách Chờ tách (R2).
- **E2** Chọn mảng kinh doanh đã chọn → chặn. Chưa có cách bỏ chọn một mảng đã chọn.
- **E3** Chọn tài khoản không phải con của tài khoản mẹ hoặc còn tài khoản con → chặn cả lần chuyển và nêu số chứng từ (R3).
- **E4** Dòng thuộc kỳ đã khóa khi Chủ tịch chưa xác nhận → giữ lại, báo số dòng bị giữ; các dòng khác vẫn chuyển (R4).
- **E5** Còn cấu hình trỏ vào tài khoản mẹ (tài khoản ngân hàng, mã hàng, tài sản, nhân viên, ánh xạ đồng bộ) → phần mềm nêu danh sách để Kế toán trưởng sửa; chứng từ tự lập từ các cấu hình này sẽ không ghi sổ được cho đến khi sửa.
- **E6** Kế toán trưởng tự thêm tay một tài khoản con cho tài khoản mẹ đang có bút toán hoặc cấu hình → tài khoản mẹ thành tài khoản tổng hợp ngay, dòng cũ hiện ở danh sách chuyển. ⚠ Hiện khi thêm tay, phần mềm không cảnh báo về các cấu hình còn trỏ vào tài khoản mẹ như khi mở ở thẻ Tách TK chi tiết.
- **E7** Thêm tài khoản 5 số mà chưa có tài khoản 4 số tương ứng (ví dụ 51199 khi chưa có 5119) → nên bị chặn. ⚠ Hiện phần mềm chỉ kiểm tra tài khoản cấp 1.
- **E8** Bấm Thêm với số hiệu đã có → phải báo đã tồn tại. ⚠ Hiện phần mềm ghi đè tên, tính chất của tài khoản đang có.
- **E9** Cho ngừng theo dõi một tài khoản còn số dư hoặc đang được cấu hình → nên bị chặn hoặc cảnh báo. ⚠ Hiện phần mềm cho ngừng mà không kiểm tra; chứng từ mới vào tài khoản đó bị chặn khi ghi sổ.

*Tách tài khoản tiền gửi theo ngân hàng*

- **E10** Công ty chưa có tài khoản ngân hàng nào → chặn bước tách.
- **E11** Đã đủ 9 tài khoản con của 1121 → chặn; Kế toán trưởng mở thêm tay ở Hệ thống tài khoản.
- **E12** Tài khoản ngân hàng mới được duyệt sau khi đã tách → phần mềm tự mở tài khoản con và gắn ánh xạ đồng bộ.
- **E13** TIMORI ONE không kết nối được lúc tách → bước tách vẫn xong, phần chuyển tự động báo lỗi; Kế toán trưởng bấm chuyển tự động lại sau.
- **E14** Chứng từ từ TIMORI ONE có nhiều tài khoản ngân hàng cùng chiều → không chuyển tự động, để Kế toán trưởng chọn.

*Xác nhận của Chủ tịch*

- **E15** Người không phải Chủ tịch bấm xác nhận → chặn (R4).
- **E16** Chủ tịch xác nhận cho một công ty → chỉ nên áp dụng cho công ty Chủ tịch được giao. ⚠ Hiện phần mềm không kiểm tra công ty được giao ở bước xác nhận.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán trưởng, KTTH | Thêm, sửa, ngừng theo dõi tài khoản; chọn mảng kinh doanh; mở tài khoản con; chuyển dòng; tách tài khoản tiền gửi theo ngân hàng | `ktt` |
| Chủ tịch | Xác nhận cho chuyển dòng thuộc kỳ đã khóa sổ, đã chốt báo cáo; xem | `canUnlock()` |
| Kế toán viên, Chỉ xem | Xem hệ thống tài khoản, danh sách chờ tách, dòng chờ chuyển | `ketoan` · `viewer` |
| Hành chính nhân sự | Chỉ xem danh mục tài khoản | `hcns` |
| Quản trị hệ thống | Như Kế toán trưởng ở mọi công ty | `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| TK chi tiết | Tài khoản không có tài khoản con; chỉ tài khoản này được ghi sổ | `leafSet()` |
| TK tổng hợp, TK mẹ | Tài khoản đã có tài khoản con | – |
| TK chung tập đoàn | Tài khoản chi tiết mọi công ty đều có theo Quy chế (5151, 6351, 7112, 8113, 2421…) | `GROUP` |
| Mảng kinh doanh | Nhóm tài khoản doanh thu, giá vốn riêng của Năng lượng, Logistics, Phần mềm AI | `SEGMENTS` |
| Cấu hình trỏ vào tài khoản | Nơi phần mềm dùng tài khoản để tự lập bút toán: tài khoản ngân hàng, mã hàng, thẻ tài sản, nhân viên, ánh xạ đồng bộ | `configRefs()` |
| TT99 | Thông tư 99/2025/TT-BTC về chế độ kế toán doanh nghiệp, hiệu lực 01/01/2026 | – |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ kế toán | Chỉ ghi sổ được vào tài khoản chi tiết; dòng chứng từ được đổi tài khoản khi tách |
| Chốt báo cáo tài chính | Kỳ đã trình, đã duyệt báo cáo cần Chủ tịch xác nhận khi chuyển dòng |
| Duyệt khai báo (TIMORI ONE) | Tài khoản ngân hàng mới được duyệt thì tự có tài khoản con khi công ty đã tách |
| Chứng từ thu chi (TIMORI ONE) | Cung cấp tài khoản tiền của từng chứng từ để chuyển tự động sang tài khoản con theo ngân hàng |
| Hàng tồn kho, Tài sản cố định, Bảng lương | Cấu hình tài khoản kho, tài sản, chi phí lương phải trỏ vào tài khoản chi tiết |
| Số dư ban đầu | Báo lỗi khi tài khoản đã nhập số dư không còn là tài khoản chi tiết |
