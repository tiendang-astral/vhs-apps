# Hệ thống tài khoản và tách tài khoản chi tiết `HETHONGTK`

> **Căn cứ:** Thông tư 99/2025/TT-BTC; Quy chế hạch toán kế toán tập đoàn thông qua ngày 27/11/2026; mã nguồn `Timori-ke-toan-app/coa.mjs`, `coatpl.mjs`, `coasplit.mjs`, `banksplit.mjs`, phần danh mục tài khoản trong `server.mjs`; `test-he-thong-tk-tt99.mjs`, `test-tach-tk-ngan-hang.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Mỗi công ty có một hệ thống tài khoản riêng, nạp sẵn theo Thông tư 99 cộng các tài khoản chi tiết chung của tập đoàn. Kế toán trưởng chọn mảng kinh doanh (Năng lượng, Logistics, Phần mềm AI) để mở thêm tài khoản doanh thu và giá vốn của mảng đó, và tự mở thêm tài khoản chi tiết khi cần. Khi một tài khoản đã có bút toán cần chia thành các tài khoản con (ví dụ 511 thành 5111, 5113; 1121 thành từng ngân hàng), Kế toán trưởng mở tài khoản con rồi chuyển các dòng cũ sang tài khoản con; dòng thuộc kỳ đã khóa sổ hoặc đã chốt báo cáo cần Chủ tịch xác nhận. Tổng của tài khoản mẹ và báo cáo tài chính không thay đổi.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán trưởng chọn mảng kinh doanh, mở TK chi tiết"] --> B["Kế toán trưởng mở TK con cho TK đang có bút toán"]
    B --> C["Kế toán trưởng chọn TK con cho từng dòng cũ, bấm Chuyển"]
    C -- "Có dòng kỳ đã khóa sổ, đã chốt BCTC" --> D{"Chủ tịch xác nhận"}
    D -- "Xác nhận" --> C
    C -- "Hết dòng" --> E["Kế toán trưởng sửa những nơi còn dùng TK mẹ"]
    E --> F(["Kết thúc"])
```

## 2. Sơ đồ trạng thái

Vòng đời của một tài khoản mẹ khi tách tài khoản chi tiết:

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

**Ghi chú**

- TK mẹ chưa có bút toán và chưa được dùng ở đâu thì được thêm TK con ngay, không qua Chờ tách.
- Tách TK tiền gửi theo ngân hàng đi cùng vòng này, khác nhau ở bảng Theo loại.
- Riêng mỗi tài khoản chỉ có hai trạng thái: Đang theo dõi hoặc Ngừng theo dõi.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| TK chi tiết đang dùng | Tài khoản không có tài khoản con, ghi sổ được | `leafSet()` | `seedAccounts()` (tạo công ty) · `sync()` · thêm tài khoản |
| Chờ tách | Có tài khoản con theo chuẩn chưa mở vì tài khoản mẹ đang có bút toán hoặc đang được dùng | `missing()` với `safe=false` | `sync()` · `applyTpl()` (chọn mảng kinh doanh) |
| Đã mở TK con, còn dòng cũ | Tài khoản mẹ đã thành tài khoản tổng hợp; còn dòng chứng từ ghi vào nó | `coa_split.opened_at` · `bank_split` | `open` · `start` (tách theo ngân hàng) · thêm tay TK con |
| Chủ tịch đã xác nhận kỳ khóa | Được chuyển cả dòng thuộc kỳ đã khóa sổ, đã chốt BCTC | `locked_ok_at` | `chair` |
| Đã tách xong | Không còn dòng nào ghi vào tài khoản mẹ | `remaining()` rỗng | `apply` · `auto` (tách theo ngân hàng) |
| Đang theo dõi / Ngừng theo dõi | Tài khoản dùng được hay không trong chứng từ mới | `accounts.active` | sửa tài khoản |

## 3. Input & Output

**Input** – thông tin Kế toán trưởng nhập:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Số hiệu tài khoản | Có | 3–8 chữ số; tài khoản cấp 1 (3 số đầu) phải có sẵn | `code` |
| Tên tài khoản | Có | Tối đa 300 ký tự | `name` |
| Tính chất | Có | Dư Nợ, dư Có, lưỡng tính, hoặc không có số dư | `nature` (`D` `C` `L` `X`) |
| Đang theo dõi | Không | Mặc định có | `active` |
| Mảng kinh doanh | Khi chọn mảng | Năng lượng, Logistics, Phần mềm AI; một công ty chọn được nhiều mảng | `tpl` (`NL` `LOG` `AI`) |
| TK con cho từng dòng | Khi chuyển dòng | Phải là tài khoản chi tiết, thuộc đúng tài khoản mẹ. Mỗi lần chuyển tối đa 3.000 dòng (tách TK chi tiết) hoặc 2.000 dòng (tách theo ngân hàng); màn hình hiện tối đa 1.500 và 1.000 dòng chờ chuyển | `items[].acc` |

**Theo loại** – hai cách tách tài khoản:

| | Tách TK chi tiết theo Thông tư 99 | Tách TK tiền gửi theo ngân hàng |
|---|---|---|
| Mã | `coa-split` | `bank-split` |
| Tài khoản áp dụng | Tài khoản mẹ có tài khoản con chuẩn chưa mở (ví dụ 511, 515, 635) | 1121, 1122 |
| TK con mở ra | Theo danh mục chuẩn TT99, tập đoàn, mảng kinh doanh | 11211, 11212… theo từng tài khoản ngân hàng đã duyệt, tên gồm ngân hàng và 4 số cuối; tối đa 9 tài khoản con |
| Gợi ý TK con cho dòng cũ | Chỉ có một TK con; diễn giải khớp tên TK; từ khóa trong diễn giải; TK đối tượng thường dùng | Diễn giải ghi ngân hàng hoặc số tài khoản; ngân hàng đối tượng thường dùng; công ty chỉ có một ngân hàng |
| Chuyển tự động | Không | Chứng từ nhận từ TIMORI ONE được chuyển theo tài khoản tiền bên đó |
| Cấu hình đi kèm | Phần mềm chỉ nêu nơi còn dùng TK mẹ | Phần mềm tự gắn TK con vào tài khoản ngân hàng và ánh xạ đồng bộ; tài khoản ngân hàng duyệt sau cũng tự có TK con |
| Xác nhận của Chủ tịch | Một lần cho từng tài khoản mẹ | Một lần cho cả đợt của công ty |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Hệ thống tài khoản công ty mới | Khi tạo công ty | TT99 cộng tài khoản chung tập đoàn | `seedAccounts()` |
| Cập nhật theo TT99 | Mỗi lần khởi động | Đổi tên tài khoản về tên TT99; thêm tài khoản con được phép thêm ngay; ghi nhật ký | `sync()` |
| Danh sách Chờ tách | Khi mở thẻ Tách TK chi tiết | Tài khoản mẹ, tài khoản con sẽ mở, số dòng đang dùng, nơi đang dùng TK mẹ | `view()` |
| Dòng chứng từ đổi tài khoản | Khi bấm Chuyển | Chỉ đổi số hiệu tài khoản trên dòng, giữ số tiền; ghi nhật ký trên từng chứng từ gồm tài khoản cũ, tài khoản mới và cách chọn | `apply()` |
| Bút toán tự lập vào TK chi tiết ưu tiên | Khi phân hệ tự lập bút toán vào tài khoản đã có TK con | Ví dụ 515 vào 5151, 635 vào 6351, 242 vào 2428, 632 vào 6328 | `PREF` · `leafFor()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Chỉ tài khoản chi tiết (không có tài khoản con) được ghi sổ. Tài khoản đã có tài khoản con là tài khoản tổng hợp.
- **R2** Khi tự cập nhật theo TT99 và khi chọn mảng kinh doanh, phần mềm:
  - Chỉ đổi tên tài khoản nếu tên đang là tên chuẩn cũ; tên Kế toán trưởng tự đặt được giữ nguyên.
  - Không tự thêm tài khoản cấp 1 mà công ty chưa có.
  - Không tự mở tài khoản con cho tài khoản mẹ đang có bút toán hoặc đang được dùng để tự lập bút toán (tài khoản ngân hàng, mã hàng, tài sản, nhân viên, ánh xạ đồng bộ). Tài khoản đó vào danh sách Chờ tách để Kế toán trưởng chủ động mở.
- **R3** Chuyển dòng chỉ đổi sang tài khoản chi tiết của chính tài khoản mẹ đó; số tiền, tổng tài khoản mẹ và báo cáo tài chính không đổi. Chọn sai cho một dòng thì cả lần chuyển bị chặn, kèm số chứng từ.
- **R4** Dòng đã ghi sổ thuộc kỳ đã khóa sổ hoặc kỳ báo cáo đã trình, đã duyệt chỉ được chuyển sau khi Chủ tịch xác nhận. Chưa xác nhận thì các dòng này bị giữ lại và báo số dòng; các dòng khác vẫn chuyển.
- **R5** Tài khoản 154 và 241 theo dõi theo công trình, dự án trên dòng chứng từ, không mở tài khoản con.
- **R6** Giá vốn mở theo đúng đuôi mã doanh thu (ví dụ 51134 Cho thuê kho đi với 63234).
- **R7** Mỗi công ty chỉ tách tài khoản tiền gửi theo ngân hàng một lần.

**Edge case**

*Tách tài khoản chi tiết*

- **E1** Chọn lại mảng kinh doanh đã chọn → chặn. Chưa có cách bỏ chọn một mảng đã chọn.
- **E2** Còn nơi dùng tài khoản mẹ để tự lập bút toán (tài khoản ngân hàng, mã hàng, tài sản, nhân viên, ánh xạ đồng bộ) → phần mềm nêu danh sách để Kế toán trưởng sửa. Chứng từ tự lập từ những nơi này không ghi sổ được cho đến khi sửa.
- **E3** Tài khoản đã nhập ở Số dư ban đầu nay có tài khoản con → danh sách kiểm tra số dư ban đầu báo lỗi.
- **E4** Kế toán trưởng tự thêm tay tài khoản con cho tài khoản mẹ đang dùng → tài khoản mẹ thành tài khoản tổng hợp ngay, dòng cũ hiện ở danh sách chuyển. ⚠ Hiện thêm tay không cảnh báo những nơi còn dùng tài khoản mẹ như khi mở ở thẻ Tách TK chi tiết.
- **E5** Thêm tài khoản 5 số khi chưa có tài khoản 4 số tương ứng (ví dụ 51199 khi chưa có 5119) → nên bị chặn. ⚠ Hiện chỉ kiểm tra tài khoản cấp 1.
- **E6** Bấm Thêm với số hiệu đã có → phải báo đã tồn tại. ⚠ Hiện ghi đè tên, tính chất của tài khoản đang có.
- **E7** Ngừng theo dõi tài khoản còn số dư hoặc đang được dùng → nên bị chặn hoặc cảnh báo. ⚠ Hiện cho ngừng mà không kiểm tra; chứng từ mới vào tài khoản đó bị chặn khi ghi sổ.

*Tách tài khoản tiền gửi theo ngân hàng*

- **E8** Công ty chưa có tài khoản ngân hàng nào → chặn bước tách.
- **E9** Đã đủ 9 tài khoản con của 1121 → chặn; Kế toán trưởng mở thêm tay ở Hệ thống tài khoản.
- **E10** Tài khoản ngân hàng mới được duyệt sau khi đã tách → phần mềm tự mở tài khoản con và gắn ánh xạ đồng bộ.
- **E11** TIMORI ONE không kết nối được lúc tách → bước tách vẫn xong, phần chuyển tự động báo lỗi; Kế toán trưởng chạy chuyển tự động lại sau.
- **E12** Chứng từ từ TIMORI ONE có nhiều tài khoản ngân hàng cùng chiều → không chuyển tự động, để Kế toán trưởng chọn.

*Xác nhận của Chủ tịch*

- **E13** Chủ tịch xác nhận cho một công ty → chỉ nên áp dụng cho công ty Chủ tịch được giao. ⚠ Hiện không kiểm tra công ty được giao ở bước xác nhận.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán trưởng, KTTH | Thêm, sửa, ngừng theo dõi tài khoản; chọn mảng kinh doanh; mở tài khoản con; chuyển dòng; tách tài khoản tiền gửi theo ngân hàng | `ktt` |
| Chủ tịch | Xác nhận cho chuyển dòng thuộc kỳ đã khóa sổ, đã chốt báo cáo; xem | `canUnlock()` |
| Kế toán viên, Chỉ xem | Xem hệ thống tài khoản, danh sách chờ tách, dòng chờ chuyển | `ketoan` · `viewer` |
| Hành chính nhân sự | Chỉ xem danh mục tài khoản | `hcns` |
| Quản trị hệ thống | Như Kế toán trưởng ở mọi công ty | `admin` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Danh mục** (phần mềm Kế toán) | |
| ├ Hệ thống tài khoản | Xem, thêm, sửa, ngừng theo dõi tài khoản |
| ├ Hệ thống tài khoản › thẻ TK chi tiết theo Quy chế tập đoàn | Chọn mảng kinh doanh |
| ├ Hệ thống tài khoản › thẻ Tách TK chi tiết theo Thông tư 99 | Mở TK con, chuyển dòng, Chủ tịch xác nhận. Chỉ hiện khi có tài khoản chờ tách |
| └ Tài khoản ngân hàng, quỹ › thẻ Tách TK tiền gửi theo ngân hàng | Tách 1121, 1122, chuyển dòng, Chủ tịch xác nhận |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Vai trò ghi theo phần mềm Kế toán (do TIMORI ONE cấp khi đăng nhập chung), trừ các bước làm ở TIMORI ONE. Mọi tài khoản test được giao công ty VHS; thử ở công ty VHS.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán trưởng thêm tài khoản, chọn mảng kinh doanh, mở TK con, chuyển dòng | Kế toán trưởng | – | test.kttruong hoặc test.ktth |
| Chủ tịch xác nhận chuyển dòng thuộc kỳ đã khóa sổ, đã chốt báo cáo | Chỉ xem | Chức danh Chủ tịch ở TIMORI ONE | test.chutich |
| Kế toán viên xem hệ thống tài khoản, dòng chờ chuyển | Kế toán viên | – | test.ketoan |
| Người duyệt tài khoản ngân hàng mới (TIMORI ONE) | KTTH, Kế toán trưởng nhóm, CFO, Giám đốc khối, Chủ tịch (TIMORI ONE) | Theo tài liệu Duyệt khai báo | test.ktth, test.kttruong, test.cfo, test.giamdoc, test.chutich |

**Kịch bản thử nhanh:**

1. Đăng nhập phần mềm Kế toán bằng test.ketoan, chọn VHS, vào Danh mục › Hệ thống tài khoản, thử thêm một tài khoản. Mong đợi: bị chặn, chỉ Kế toán trưởng được thêm.
2. Chuẩn bị: VHS có ít nhất một chứng từ đã ghi sổ ghi vào TK 5113, ví dụ chứng từ ở kịch bản của tài liệu Dự phòng hoặc Theo dõi hợp đồng. Lưu ý: chọn mảng Logistics làm 5113, 5117, 5118 và 632 thành tài khoản tổng hợp, không ghi trực tiếp được nữa và không quay lại được, nên chạy kịch bản này sau các kịch bản khác có dùng các tài khoản đó.
3. Đăng nhập test.kttruong, ở thẻ "TK chi tiết theo Quy chế tập đoàn" chọn mảng Logistics. Mong đợi: các TK con của tài khoản chưa có bút toán được mở ngay; 5113 đang có bút toán được đưa vào thẻ "Tách TK chi tiết theo Thông tư 99".
4. Ở thẻ "Tách TK chi tiết theo Thông tư 99", test.kttruong mở TK con cho 5113, chọn TK con cho từng dòng cũ rồi bấm chuyển. Mong đợi: dòng chuyển sang TK con; tổng doanh thu trên B02-DN không đổi.
5. Muốn thử bước Chủ tịch xác nhận: trước bước 4, test.kttruong khóa sổ đến ngày của chứng từ đó. Khi chuyển, dòng bị giữ lại; đăng nhập test.chutich, bấm xác nhận ở cùng thẻ, rồi test.kttruong chuyển tiếp. Thử xong, test.chutich mở khóa sổ ở Cuối kỳ › Kết chuyển & khóa sổ.
