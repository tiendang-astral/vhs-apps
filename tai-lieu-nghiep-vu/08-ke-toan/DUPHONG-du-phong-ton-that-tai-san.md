# Trích lập, hoàn nhập dự phòng tổn thất tài sản `DUPHONG`

> **Căn cứ:** TT 48/2019/TT-BTC (sửa đổi bởi TT 24/2022/TT-BTC), TT 99/2025/TT-BTC; mã nguồn `Timori-ke-toan-app/provisions.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Vào cuối kỳ (thường là ngày 31/12), Kế toán trưởng mở bảng tính dự phòng của một công ty trên phần mềm kế toán. Phần mềm tự tính tuổi nợ của từng khách hàng và mức dự phòng nợ phải thu khó đòi theo TT 48; Kế toán trưởng bổ sung giá trị thuần của hàng tồn kho và số dự phòng tổn thất đầu tư. Phần mềm so sánh số phải có với số dự phòng đang có trên sổ, rồi ghi sổ một chứng từ dự phòng gồm phần trích thêm và phần hoàn nhập. Cùng màn hình còn có chức năng lập chứng từ xóa nợ phải thu không có khả năng thu hồi.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán trưởng chọn ngày lập dự phòng"] --> B["Kế toán trưởng xem bảng tính, nhập số tự nhập, giá trị thuần, dự phòng đầu tư"]
    B --> C{"Kế toán trưởng kiểm tra bản xem trước"}
    C -- "Sửa số" --> B
    C -- "Ghi sổ" --> D(["Kết thúc: chứng từ dự phòng đã ghi sổ"])
    A --> W["Kế toán trưởng lập chứng từ xóa nợ"]
    subgraph CT["Chứng từ kế toán"]
        W2["Kế toán kiểm tra, ghi sổ chứng từ xóa nợ"]
    end
    W --> W2 --> E(["Kết thúc: nợ đã xóa khỏi sổ"])
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Đã ghi sổ" as posted
    state "Nháp" as draft
    state "Đã hủy" as cancelled
    [*] --> posted: Kế toán trưởng ghi sổ dự phòng
    posted --> draft: Bỏ ghi sổ
    draft --> cancelled: Hủy
    cancelled --> [*]
    posted --> [*]
```

**Ghi chú**

- Lần lập dự phòng không có trạng thái riêng; trạng thái là của chứng từ dự phòng phần mềm tự lập.
- Không có bước duyệt: chứng từ dự phòng được ghi sổ ngay khi Kế toán trưởng bấm ghi sổ.
- Bỏ ghi sổ, hủy làm ở màn hình Chứng từ. Chứng từ dự phòng đã hủy không khôi phục được.
- Chứng từ xóa nợ là chứng từ thông thường, đi theo vòng trạng thái của chứng từ kế toán (xem CHUNGTUKT).

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Đã ghi sổ | Số dự phòng đã vào sổ sách; lần lập được tính là đã làm | `posted` | `runDP()` |
| Nháp | Kế toán trưởng đã bỏ ghi sổ; vẫn chặn lập lại cho cùng ngày cho tới khi bị hủy | `draft` | `unpost` |
| Đã hủy | Chứng từ không còn hiệu lực; được phép lập lại cho ngày đó | `cancelled` | `cancel` |

## 3. Input & Output

**Input** – thông tin Kế toán trưởng nhập vào bảng tính dự phòng:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty người dùng được giao | `company_id` |
| Ngày lập dự phòng | Có | Ngày hợp lệ, không thuộc kỳ đã khóa sổ (bị chặn thì gợi ý ngày đầu kỳ đang mở). Mặc định là ngày cuối kỳ đang xem | `date` |
| Dự phòng tự nhập cho một khách hàng | Không | Số tiền nguyên, không âm. Dùng khi số theo TT 48 không phù hợp, ví dụ con nợ phá sản, bỏ trốn dù chưa quá hạn. Để trống thì dùng số theo TT 48 | `overrides[].amount` |
| Lý do tự nhập | Khi có số tự nhập | Tối đa 300 ký tự | `overrides[].reason` |
| Giá trị thuần có thể thực hiện của mặt hàng | Không | Đơn giá, không âm. Bằng giá bán ước tính trừ chi phí ước tính để hoàn thành và tiêu thụ. Để trống thì giữ nguyên số dự phòng đã lập cho mặt hàng đó | `nrv[]` |
| Dự phòng phải có cho đơn vị nhận đầu tư | Không | Số tiền nguyên, không âm; đơn vị phải có trong danh mục đối tượng. Có thể thêm đơn vị mới vào bảng. Để trống thì giữ nguyên số đã lập | `investments[]` |

**Input** – thông tin Kế toán trưởng nhập khi xóa nợ:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Ngày | Có | Không thuộc kỳ đã khóa sổ | `date` |
| Tài khoản | Có | Phải thu khách hàng hoặc Phải thu khác; giá trị khác được hiểu là Phải thu khách hàng | `acc` |
| Khách hàng | Có | Khách hàng đang còn dư nợ phải thu | `partner_id` |
| Số tiền xóa nợ | Có | Lớn hơn 0 và không vượt số dư nợ phải thu của khách hàng | `amount` |
| Căn cứ xóa nợ | Có | Quyết định của Hội đồng xử lý nợ, hồ sơ chứng minh…; tối đa 300 ký tự | `reason` |

**Theo loại** – điểm khác nhau giữa ba loại dự phòng:

| | Nợ phải thu khó đòi | Giảm giá hàng tồn kho | Tổn thất đầu tư vào đơn vị khác |
|---|---|---|---|
| Tài khoản dự phòng | `2293` | `2294` | `2292` |
| Theo dõi theo | Từng khách hàng | Từng mặt hàng | Từng đơn vị nhận đầu tư |
| Số phải có | Phần mềm tự tính theo tuổi nợ (bảng mức trích dưới); Kế toán trưởng có thể nhập số khác kèm lý do | Giá gốc tồn kho tại ngày lập (lấy từ Kho) trừ số lượng tồn nhân giá trị thuần, không âm | Kế toán trưởng nhập theo báo cáo tài chính của bên nhận đầu tư |
| Trích thêm ghi vào | Chi phí dự phòng trong chi phí quản lý doanh nghiệp (`6426`) | Giá vốn hàng bán, tài khoản chi tiết dự phòng nếu có (`632` / `6328`) | Chi phí tài chính, tài khoản chi tiết dự phòng nếu có (`635` / `6353`) |
| Hoàn nhập | Ghi ngược lại bút toán trích thêm | Ghi ngược lại | Ghi ngược lại |

Mức trích dự phòng nợ phải thu khó đòi theo thời gian quá hạn, tính cho từng khoản nợ:

| Thời gian quá hạn | Mức trích | Mã |
|---|---|---|
| Chưa đến hạn | 0% | `notdue` |
| Quá hạn dưới 6 tháng | 0% | `lt6` |
| Từ 6 tháng đến dưới 1 năm | 30% | `m6` |
| Từ 1 năm đến dưới 2 năm | 50% | `y1` |
| Từ 2 năm đến dưới 3 năm | 70% | `y2` |
| Từ 3 năm trở lên | 100% | `y3` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Bảng tính dự phòng (bản xem trước) | Mỗi lần mở hoặc tính lại | Tính lại từ toàn bộ chứng từ đã ghi sổ đến ngày lập. Màn hình Cuối kỳ → Trích lập dự phòng; in hoặc xuất CSV được. Kèm danh sách cảnh báo (R8) | `preview()` |
| Bảng tuổi nợ | Khi xem bảng tính hoặc báo cáo | Số dư nợ của từng khách hàng chia theo các khoảng quá hạn; thuyết minh mục "Nợ xấu" trên BCTC lấy bảng này và số dự phòng đã lập | `aging()` |
| Chứng từ dự phòng | Khi Kế toán trưởng ghi sổ | Sổ sách công ty, loại chứng từ DP, đã ghi sổ; số chứng từ theo dạng DP[năm]-[5 chữ số] | `vouchers` type `DP` |
| Hồ sơ lần lập dự phòng | Cùng lúc với chứng từ | Lưu ngày, số Kế toán trưởng đã nhập và chi tiết bảng tính tại thời điểm ghi sổ; dùng để tự điền lại ở lần sau | `provision_runs` |
| Chứng từ xóa nợ | Khi Kế toán trưởng lập xóa nợ | Chứng từ nghiệp vụ khác ở trạng thái Nháp, chờ kế toán ghi sổ | `vouchers` type `NVK` |
| Cảnh báo ở Kiểm tra số liệu | Khi kiểm tra một kỳ kết thúc ngày 31/12 | Màn hình Kiểm tra số liệu; chuyển sang TIMORI ONE trong kiểm tra kế toán hằng tuần | `checks()` |
| Nhật ký | Khi ghi sổ dự phòng hoặc lập chứng từ xóa nợ | Ghi ai làm, lúc nào và các số tổng | `audit()` |

## 4. Quy tắc & Edge case

**Quy tắc**

- **R1** Chứng từ dự phòng chỉ ghi phần chênh lệch giữa số phải có (số dự phòng cần có trên sổ tại ngày lập) và số đã lập (số dư dự phòng đang có trên sổ).
  - Chênh lệch dương thì trích thêm: tăng dự phòng, tăng chi phí.
  - Chênh lệch âm thì hoàn nhập: giảm dự phòng lập thừa, giảm chi phí.
  - Không có chênh lệch thì bị chặn vì không có gì để ghi sổ.
- **R2** Mỗi công ty chỉ có một chứng từ dự phòng còn hiệu lực cho một ngày lập. Chứng từ cùng ngày chưa hủy (kể cả đã bỏ ghi sổ về Nháp) thì bị chặn, phải bỏ ghi sổ và hủy chứng từ đó trước.
- **R3** Không được lập tay chứng từ dự phòng ở màn hình chứng từ; chỉ lập được từ màn hình dự phòng.
- **R4** Tuổi nợ là thời gian một khoản nợ đã quá hạn thanh toán, tính đến ngày lập dự phòng.
  - Hạn thanh toán bằng ngày chứng từ cộng số ngày "Hạn thanh toán" khai ở danh mục đối tượng. Chưa khai thì hạn là chính ngày chứng từ, quá hạn ngay từ hôm sau.
  - Diễn giải ghi "hạn thanh toán" hoặc "hạn TT" kèm một ngày thì dùng ngày đó.
  - Số dư nợ đầu kỳ nhập khi bắt đầu dùng phần mềm: ngày phát sinh nợ là ngày hóa đơn ghi trong diễn giải (ví dụ "HĐ 0000123 ngày 15/06/2023").
  - Số khách hàng đã trả được trừ vào khoản nợ phát sinh sớm nhất trước. Nợ Phải thu khách hàng và Phải thu khác của cùng khách hàng được gộp lại để tính.
- **R5** Số dự phòng tự nhập cho một khách hàng thay thế hoàn toàn số tính theo TT 48. Lần lập sau tự điền lại số tự nhập lần trước; Kế toán trưởng xóa ô tự nhập thì quay về số theo TT 48 và có thể hoàn nhập.
- **R6** Các tài khoản dùng để ghi dự phòng phải có và là tài khoản chi tiết. Công ty đã tách các tài khoản này thành tài khoản con thì bị chặn, phải kiểm tra hệ thống tài khoản.
- **R7** Khi xóa nợ, phần đã lập dự phòng của khách hàng được dùng trước; phần còn lại ghi vào chi phí quản lý doanh nghiệp.
- **R8** Bảng tính cảnh báo, không chặn, khi:
  - Số dự phòng của một khách hàng lớn hơn số dư nợ. ⚠ Hiện vẫn cho ghi sổ, nên dự phòng có thể vượt số nợ.
  - Có nợ phải thu không gắn khách hàng: không tính được tuổi nợ nên không trích. Cảnh báo cả ở bảng tính lẫn Kiểm tra số liệu.
  - Khách hàng là công ty nội bộ Group có số phải trích: vẫn tính theo TT 48 nhưng nhắc xem xét, vì khi hợp nhất phải loại trừ.
- **R9** Kỳ kiểm tra kết thúc ngày 31/12 mà còn khách hàng có số theo TT 48 khác số đang có, và chưa có chứng từ dự phòng đã ghi sổ đúng ngày 31/12, thì báo "Chưa lập dự phòng cuối năm".
  - Nhiệm vụ năm "Trích lập dự phòng cuối năm" ở Kiểm tra kế toán hằng tuần (TIMORI ONE) hạn 31/03 năm sau, xong khi có chứng từ này.
  - Ghi sổ ngày 30/12 thay vì 31/12 thì vẫn bị báo và nhiệm vụ năm vẫn chưa xong.
- **R10** Công ty chưa được Chủ tịch duyệt trên TIMORI ONE hoặc bị từ chối thì không ghi sổ dự phòng được.
- **R11** Lập dự phòng trước khi kết chuyển và khóa sổ cuối kỳ.

**Edge case**

- **E1** Khách hàng đã trả hết hoặc trả trước (dư nợ bằng 0 hoặc âm) nhưng còn dự phòng cũ → số phải có bằng 0, hoàn nhập toàn bộ.
- **E2** Lập dự phòng cho một ngày sớm hơn lần lập đã ghi sổ trước đó → phải tính lại cả lần sau. ⚠ Hiện chỉ chặn trùng đúng ngày; số dự phòng ở ngày sau bị cộng dồn và lệch so với số phải có.
- **E3** Khách hàng có nợ ở cả Phải thu khách hàng và Phải thu khác, xóa nợ một tài khoản → phải so với số dư của đúng tài khoản được chọn. ⚠ Hiện so với tổng hai tài khoản, nên có thể xóa vượt số dư của tài khoản được chọn.
- **E4** Lập hai chứng từ xóa nợ nháp cho cùng khách hàng, hoặc chạy lại dự phòng trước khi ghi sổ chứng từ xóa nợ → phải kiểm tra lại số dư nợ và số dự phòng khi ghi sổ. ⚠ Hiện chỉ kiểm tra lúc lập nháp, nên tổng số xóa có thể vượt số nợ và phần dùng dự phòng có thể không còn đúng.
- **E5** Chứng từ xóa nợ nháp do Kế toán trưởng lập → kế toán viên mở ra được. ⚠ Hiện kế toán viên sửa được số tiền và ghi sổ mà không cần Kế toán trưởng xác nhận lại.

## 5. Phân quyền

Quyền theo vai trò trên phần mềm kế toán, chỉ với công ty người dùng được giao:

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán trưởng | Xem bảng tính và bảng tuổi nợ; nhập số, ghi sổ dự phòng; bỏ ghi sổ chứng từ dự phòng; lập chứng từ xóa nợ | `ktt` |
| Quản trị hệ thống | Như Kế toán trưởng, với mọi công ty | `admin` |
| Kế toán viên | Xem bảng tính và bảng tuổi nợ, không nhập số; hủy chứng từ dự phòng sau khi Kế toán trưởng đã bỏ ghi sổ; sửa và ghi sổ chứng từ xóa nợ nháp (E5) | `ketoan` |
| Chỉ xem | Xem bảng tính và bảng tuổi nợ | `viewer` |
| Hành chính nhân sự | Không xem được | `hcns` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Cuối kỳ** (phần mềm Kế toán) | |
| ├ Trích lập dự phòng › tab Phải thu khó đòi (2293) | Xem tuổi nợ, Nhập số tự nhập |
| ├ Trích lập dự phòng › tab Giảm giá hàng tồn kho (2294) | Nhập giá trị thuần |
| ├ Trích lập dự phòng › tab Tổn thất đầu tư (2292) | Nhập số phải có |
| └ Trích lập dự phòng | Xem, Ghi sổ trích lập / hoàn nhập, Xóa nợ, In, Xuất CSV |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md). Vai trò ghi theo phần mềm Kế toán (do TIMORI ONE cấp khi đăng nhập chung), trừ các bước làm ở TIMORI ONE. Mọi tài khoản test được giao công ty VHS; thử ở công ty VHS.

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán trưởng nhập số, ghi sổ dự phòng, lập chứng từ xóa nợ | Kế toán trưởng | – | test.kttruong hoặc test.ktth |
| Kế toán viên kiểm tra, ghi sổ chứng từ xóa nợ | Kế toán viên | – | test.ketoan |
| Người chỉ xem bảng tính | Chỉ xem | – | test.cfo |

**Kịch bản thử nhanh:**

1. Chuẩn bị: đăng nhập phần mềm Kế toán bằng test.ketoan, chọn VHS. Ở Danh mục › Khách hàng, NCC, NV chọn một khách hàng, khai hạn thanh toán 30 ngày. Lập và ghi sổ một chứng từ ngày 15/04/2026 ghi Nợ 131 khách hàng đó, Có 5113 (nếu VHS đã chọn mảng kinh doanh thì dùng một TK con của 5113), số tiền 100.000.000 đ.
2. Đăng nhập test.kttruong, vào Cuối kỳ › Trích lập dự phòng, chọn ngày lập 31/12/2026. Mong đợi: tab Phải thu khó đòi (2293) hiện khoản nợ quá hạn từ 6 tháng đến dưới 1 năm, mức trích 30%, số phải trích 30.000.000 đ.
3. test.kttruong bấm "Ghi sổ trích lập / hoàn nhập". Mong đợi: một chứng từ dự phòng đã ghi sổ, trích thêm 30.000.000 đ; bấm ghi sổ lần nữa cho cùng ngày bị chặn.
4. test.kttruong bấm "Xóa nợ không thu hồi được", chọn khách hàng trên, nhập 100.000.000 đ. Mong đợi: chứng từ xóa nợ nháp dùng 30.000.000 đ dự phòng, phần còn lại vào chi phí quản lý doanh nghiệp.
5. Đăng nhập test.ketoan, mở chứng từ xóa nợ nháp ở Nghiệp vụ › Chứng từ, ghi sổ. Đăng nhập test.cfo mở Trích lập dự phòng: chỉ xem được, không có nút ghi sổ.
