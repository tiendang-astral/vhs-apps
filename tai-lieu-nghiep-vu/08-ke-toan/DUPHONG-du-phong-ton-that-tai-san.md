# Trích lập, hoàn nhập dự phòng tổn thất tài sản `DUPHONG`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** TT 48/2019/TT-BTC (sửa đổi bởi TT 24/2022/TT-BTC), TT 99/2025/TT-BTC; mã nguồn `Timori-ke-toan-app/provisions.mjs` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Vào cuối kỳ (thường là ngày 31/12), Kế toán trưởng mở bảng tính dự phòng của một công ty trên phần mềm kế toán. Phần mềm tự tính tuổi nợ của từng khách hàng và mức dự phòng nợ phải thu khó đòi theo TT 48; Kế toán trưởng bổ sung giá trị thuần của hàng tồn kho và số dự phòng tổn thất đầu tư. Phần mềm so sánh số phải có với số dự phòng đang có trên sổ, rồi ghi sổ một chứng từ dự phòng gồm phần trích thêm và phần hoàn nhập. Cùng màn hình còn có chức năng lập chứng từ xóa nợ phải thu không có khả năng thu hồi.

**Yêu cầu kỹ thuật:** Bảng tính được tính lại từ toàn bộ chứng từ đã ghi sổ đến ngày lập mỗi lần xem. Bảng tính in được và xuất được ra tệp CSV. Chưa có số liệu về khối lượng.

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

Kế toán trưởng chọn công ty và ngày lập dự phòng. Phần mềm hiện ba bảng: nợ phải thu khó đòi, giảm giá hàng tồn kho và tổn thất đầu tư. Nếu công ty đã ghi sổ dự phòng ở một kỳ trước, phần mềm tự điền lại các số Kế toán trưởng đã nhập lần đó. Kế toán trưởng nhập hoặc sửa số, bấm tính lại để xem bản xem trước (tổng dự phòng phải có, số trích thêm, số hoàn nhập), rồi bấm ghi sổ. Không có bước duyệt riêng: chứng từ dự phòng được ghi sổ ngay khi Kế toán trưởng xác nhận.

Khi một khoản nợ chắc chắn không thu được và đã có quyết định xử lý, Kế toán trưởng lập chứng từ xóa nợ. Phần mềm tạo chứng từ ở trạng thái Nháp và mở ra để kế toán kiểm tra rồi ghi sổ theo luồng chứng từ thông thường.

## 2. Sơ đồ trạng thái

Lần lập dự phòng không có trạng thái riêng; trạng thái của nó là trạng thái của chứng từ dự phòng mà phần mềm tự lập.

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

Chứng từ dự phòng được lập thẳng ở trạng thái Đã ghi sổ. Muốn lập lại cho cùng ngày, Kế toán trưởng bỏ ghi sổ, kế toán hủy chứng từ, rồi chạy lại ở màn hình dự phòng. Chứng từ dự phòng đã hủy không khôi phục được. Chứng từ xóa nợ là chứng từ thông thường nên đi theo vòng trạng thái của chứng từ kế toán (Nháp, Đã ghi sổ, Đã hủy, khôi phục được).

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Đã ghi sổ | Số dự phòng đã vào sổ sách; lần lập được tính là đã làm | `posted` |
| Nháp | Kế toán trưởng đã bỏ ghi sổ; vẫn chặn lập lại cho cùng ngày cho tới khi bị hủy | `draft` |
| Đã hủy | Chứng từ không còn hiệu lực; được phép lập lại cho ngày đó | `cancelled` |

## 3. Input & Output

**Input** – thông tin Kế toán trưởng nhập vào bảng tính dự phòng:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Công ty | Có | Công ty người dùng được giao | `company_id` |
| Ngày lập dự phòng | Có | Ngày hợp lệ, không thuộc kỳ đã khóa sổ. Mặc định là ngày cuối kỳ đang xem | `date` |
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
| Số phải có | Phần mềm tự tính theo tuổi nợ (bảng mức trích dưới); Kế toán trưởng có thể nhập số khác kèm lý do | Giá gốc tồn kho trừ số lượng tồn nhân giá trị thuần, không âm | Kế toán trưởng nhập theo báo cáo tài chính của bên nhận đầu tư |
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
| Bảng tính dự phòng (bản xem trước) | Mỗi lần mở hoặc tính lại | Màn hình Cuối kỳ → Trích lập dự phòng; in hoặc xuất CSV được. Kèm danh sách cảnh báo (R13) | `preview()` |
| Bảng tuổi nợ | Khi xem bảng tính hoặc báo cáo | Số dư nợ của từng khách hàng chia theo các khoảng quá hạn | `aging()` |
| Chứng từ dự phòng | Khi Kế toán trưởng ghi sổ | Sổ sách công ty, loại chứng từ DP, đã ghi sổ; số chứng từ theo dạng DP[năm]-[5 chữ số] | `vouchers` type `DP` |
| Hồ sơ lần lập dự phòng | Cùng lúc với chứng từ | Lưu ngày, số Kế toán trưởng đã nhập và chi tiết bảng tính tại thời điểm ghi sổ; dùng để tự điền lại ở lần sau | `provision_runs` |
| Chứng từ xóa nợ | Khi Kế toán trưởng lập xóa nợ | Chứng từ nghiệp vụ khác ở trạng thái Nháp, chờ kế toán ghi sổ | `vouchers` type `NVK` |
| Cảnh báo ở Kiểm tra số liệu | Khi kiểm tra một kỳ kết thúc ngày 31/12 | Màn hình Kiểm tra số liệu; chuyển sang TIMORI ONE trong kiểm tra kế toán hằng tuần | `checks()` |
| Nhật ký | Khi ghi sổ dự phòng hoặc lập chứng từ xóa nợ | Ghi ai làm, lúc nào và các số tổng | `audit()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Chỉ Kế toán trưởng (hoặc Quản trị hệ thống) được ghi sổ dự phòng và lập chứng từ xóa nợ.
- **R2** Chứng từ dự phòng chỉ ghi phần chênh lệch giữa số dự phòng phải có và số dư dự phòng đang có trên sổ tại ngày lập: chênh lệch dương thì trích thêm, chênh lệch âm thì hoàn nhập.
- **R3** Mỗi công ty chỉ có một chứng từ dự phòng còn hiệu lực cho một ngày lập.
- **R4** Không được lập tay chứng từ dự phòng ở màn hình chứng từ; chỉ lập được từ màn hình dự phòng.
- **R5** Hạn thanh toán của một khoản nợ bằng ngày chứng từ cộng số ngày "Hạn thanh toán" khai báo ở danh mục đối tượng. Nếu diễn giải ghi "hạn thanh toán" hoặc "hạn TT" kèm một ngày, phần mềm dùng ngày đó.
- **R6** Với số dư nợ đầu kỳ nhập khi bắt đầu dùng phần mềm, ngày phát sinh nợ là ngày hóa đơn ghi trong diễn giải (ví dụ "HĐ 0000123 ngày 15/06/2023").
- **R7** Số tiền khách hàng đã trả được trừ vào khoản nợ phát sinh sớm nhất trước. Nợ Phải thu khách hàng và Phải thu khác của cùng một khách hàng được gộp lại để tính.
- **R8** Mức trích nợ phải thu khó đòi tính riêng cho từng khoản nợ còn lại theo bảng mức trích ở mục 3, rồi cộng lại theo khách hàng.
- **R9** Số dự phòng tự nhập cho một khách hàng thay thế hoàn toàn số tính theo TT 48 và phải có lý do.
- **R10** Mặt hàng hoặc đơn vị nhận đầu tư không được nhập số mới thì giữ nguyên số dự phòng đang có, không trích thêm cũng không hoàn nhập.
- **R11** Các tài khoản dùng để ghi dự phòng phải tồn tại và là tài khoản chi tiết; nếu không, phần mềm chặn ghi sổ.
- **R12** Khi xóa nợ, phần đã lập dự phòng của khách hàng được dùng trước; phần còn lại ghi vào chi phí quản lý doanh nghiệp.
- **R13** Bảng tính cảnh báo (không chặn) khi: số dự phòng của một khách hàng lớn hơn số dư nợ; có nợ phải thu không gắn khách hàng; khách hàng là công ty nội bộ trong Group có số phải trích.
- **R14** Kỳ kiểm tra kết thúc ngày 31/12 mà còn khách hàng có số dự phòng theo TT 48 khác số đang có, và chưa có chứng từ dự phòng đã ghi sổ đúng ngày 31/12, thì phần mềm báo "Chưa lập dự phòng cuối năm".
- **R15** Lần lập và lần xóa nợ đều được ghi vào nhật ký.

**Edge case**

*Khi tính bảng dự phòng*

- **E1** Nợ phải thu không gắn khách hàng → không tính được tuổi nợ nên không trích dự phòng; phần mềm cảnh báo cần bổ sung đối tượng, cả ở bảng tính lẫn ở Kiểm tra số liệu (R13).
- **E2** Khách hàng đã trả hết hoặc trả trước (dư nợ bằng 0 hoặc âm) nhưng còn dự phòng cũ → số phải có bằng 0, phần mềm hoàn nhập toàn bộ (R2).
- **E3** Khách hàng là công ty nội bộ Group → vẫn tính theo TT 48 nhưng phần mềm nhắc xem xét trước khi trích, vì khi hợp nhất phải loại trừ (R13).
- **E4** Kế toán trưởng nhập dự phòng lớn hơn số dư nợ của khách hàng → phần mềm cảnh báo (R13). ⚠ Hiện phần mềm vẫn cho ghi sổ, nên số dự phòng có thể vượt số nợ.
- **E5** Đã có lần lập ở kỳ trước có số tự nhập → phần mềm tự điền lại số đó. Kế toán trưởng xóa ô tự nhập thì phần mềm quay về số theo TT 48 và có thể hoàn nhập (R9).
- **E6** Khách hàng chưa khai báo số ngày hạn thanh toán → hạn thanh toán là chính ngày chứng từ, nợ bắt đầu tính quá hạn ngay từ hôm sau (R5).

*Khi ghi sổ*

- **E7** Đã có chứng từ dự phòng chưa hủy cho cùng ngày (kể cả đã bỏ ghi sổ về Nháp) → phần mềm chặn và yêu cầu bỏ ghi sổ, hủy chứng từ đó trước (R3).
- **E8** Số phải có bằng đúng số đang có, không có chênh lệch → phần mềm chặn vì không có gì để ghi sổ (R2).
- **E9** Ngày lập thuộc kỳ đã khóa sổ → phần mềm chặn và gợi ý ghi vào ngày đầu kỳ đang mở.
- **E10** Công ty đã tách tài khoản chi phí dự phòng hoặc tài khoản dự phòng thành tài khoản con → phần mềm chặn và yêu cầu kiểm tra hệ thống tài khoản (R11).
- **E11** Công ty chưa được Chủ tịch duyệt trên TIMORI ONE hoặc bị từ chối → không ghi sổ được.
- **E12** Kế toán trưởng lập dự phòng cho một ngày sớm hơn lần lập đã ghi sổ trước đó → phải tính lại cả lần sau. ⚠ Hiện phần mềm chỉ chặn trùng đúng ngày; lần lập lùi ngày không tính tới chứng từ của ngày sau, nên số dự phòng ở ngày sau bị cộng dồn và lệch so với số phải có.
- **E13** Kế toán trưởng ghi sổ dự phòng ngày 30/12 thay vì 31/12 → phần mềm vẫn báo "Chưa lập dự phòng cuối năm" và nhiệm vụ năm trên TIMORI ONE vẫn chưa xong, vì chỉ tính lần lập đúng ngày 31/12 (R14).

*Khi xóa nợ*

- **E14** Số xóa nợ lớn hơn số dư nợ của khách hàng → phần mềm chặn và cho biết số dư (R12).
- **E15** Không ghi căn cứ xóa nợ → phần mềm chặn.
- **E16** Khách hàng có nợ ở cả Phải thu khách hàng và Phải thu khác → phải kiểm tra số dư của đúng tài khoản được chọn. ⚠ Hiện phần mềm so với tổng của hai tài khoản, nên có thể xóa nợ vượt số dư của tài khoản được chọn.
- **E17** Lập hai chứng từ xóa nợ nháp cho cùng khách hàng, hoặc chạy lại dự phòng trước khi ghi sổ chứng từ xóa nợ → phải kiểm tra lại số dư nợ và số dự phòng khi ghi sổ. ⚠ Hiện phần mềm chỉ kiểm tra lúc lập nháp; khi ghi sổ không kiểm tra lại, nên tổng số xóa có thể vượt số nợ và phần dùng dự phòng có thể không còn đúng.
- **E18** Chứng từ xóa nợ nháp do Kế toán trưởng lập → kế toán viên mở ra được. ⚠ Hiện kế toán viên được sửa số tiền và ghi sổ chứng từ này mà không cần Kế toán trưởng xác nhận lại.

## 5. Phân quyền

Quyền theo vai trò trên phần mềm kế toán, chỉ với công ty người dùng được giao:

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán trưởng | Xem bảng tính và bảng tuổi nợ; nhập số, ghi sổ dự phòng; bỏ ghi sổ chứng từ dự phòng; lập chứng từ xóa nợ | `ktt` |
| Quản trị hệ thống | Như Kế toán trưởng, với mọi công ty | `admin` |
| Kế toán viên | Xem bảng tính và bảng tuổi nợ, không nhập số; hủy chứng từ dự phòng sau khi Kế toán trưởng đã bỏ ghi sổ; sửa và ghi sổ chứng từ xóa nợ nháp (E18) | `ketoan` |
| Chỉ xem | Xem bảng tính và bảng tuổi nợ | `viewer` |
| Hành chính nhân sự | Không xem được | `hcns` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Dự phòng | Khoản ghi trước vào chi phí cho tổn thất có thể xảy ra với tài sản | TK `229` |
| Trích lập | Ghi tăng số dự phòng, đồng thời tăng chi phí | – |
| Hoàn nhập | Ghi giảm số dự phòng đã lập thừa, đồng thời giảm chi phí | – |
| Tuổi nợ | Thời gian một khoản nợ đã quá hạn thanh toán tính đến ngày lập dự phòng | `aging()` |
| Giá trị thuần có thể thực hiện | Giá bán ước tính của hàng tồn kho trừ chi phí ước tính để hoàn thành và bán được hàng | `nrv` |
| Số phải có | Số dự phòng cần có trên sổ tại ngày lập | `required` |
| Đã lập | Số dư dự phòng đang có trên sổ tại ngày lập, theo các chứng từ đã ghi sổ | `current` |
| Xóa nợ | Ghi giảm khoản phải thu không còn khả năng thu hồi khỏi sổ, sau khi có quyết định xử lý | `writeOff()` |
| TT 48 | Thông tư 48/2019/TT-BTC về trích lập và xử lý các khoản dự phòng | – |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Danh mục đối tượng | Cung cấp số ngày hạn thanh toán của khách hàng để tính tuổi nợ và cho biết khách hàng nào là công ty nội bộ Group |
| Chứng từ kế toán | Cung cấp các khoản nợ, khoản thu và số dư dự phòng đã ghi sổ; nhận chứng từ dự phòng và chứng từ xóa nợ. Bỏ ghi sổ, hủy chứng từ dự phòng thực hiện ở đây |
| Kho | Cung cấp số lượng và giá gốc hàng tồn kho tại ngày lập để tính dự phòng giảm giá |
| Kết chuyển & khóa sổ | Dự phòng là một bước trước kết chuyển cuối kỳ; kỳ đã khóa sổ thì không lập dự phòng được |
| Báo cáo tài chính | Số dự phòng hiện trên bảng cân đối kế toán; thuyết minh mục "Nợ xấu" lấy bảng tuổi nợ và số dự phòng đã lập |
| Kiểm tra số liệu | Nhận cảnh báo "Chưa lập dự phòng cuối năm" và "Phải thu không gắn đối tượng" |
| Kiểm tra kế toán hằng tuần (TIMORI ONE) | Theo dõi nhiệm vụ năm "Trích lập dự phòng cuối năm", hạn 31/03 năm sau; nhiệm vụ được tính là xong khi có chứng từ dự phòng đã ghi sổ ngày 31/12 |
| Duyệt khai báo (TIMORI ONE) | Công ty chưa được Chủ tịch duyệt thì không ghi sổ dự phòng được |
