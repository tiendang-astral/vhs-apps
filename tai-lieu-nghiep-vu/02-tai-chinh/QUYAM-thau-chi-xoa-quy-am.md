# Thấu chi & xóa quỹ âm `QUYAM`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Quy định Chủ tịch ngày 20/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/cashguard.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Phần mềm không cho ghi sổ một chứng từ nếu việc đó làm tài khoản ngân hàng hoặc quỹ tiền mặt bị âm. Khi buộc phải chi ngay dù chưa đủ tiền, Ngân quỹ hoặc kế toán đề nghị thấu chi (số thiếu, lý do, hạn hoàn trả) để CFO hoặc Chủ tịch duyệt; có thấu chi được duyệt thì chứng từ được chi và ghi sổ. Khi tiền đã về bù, KTTH lập lệnh xóa quỹ âm, qua CFO, KSNB và Chủ tịch duyệt để đóng khoản thấu chi. Lãnh đạo theo dõi các khoản thấu chi còn hiệu lực và quá hạn trên dashboard.

**Yêu cầu kỹ thuật:** Kiểm soát này bật mặc định và có thể tắt bằng cấu hình của máy chủ. Số dư được tính từ số dư khai báo đầu kỳ của tài khoản cộng các chứng từ đã ghi sổ. Chưa có số liệu về khối lượng đề nghị thấu chi.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph CT1["Chứng từ thu chi"]
        A["Người duyệt chứng từ thấy báo thiếu tiền"]
    end
    A --> B["Ngân quỹ / KTTH / KT trưởng nhóm đề nghị thấu chi"]
    B --> C{"CFO hoặc Chủ tịch duyệt"}
    C -- "Không duyệt" --> X(["Kết thúc: chờ tiền về hoặc trả lại chứng từ"])
    C -- "Duyệt" --> D
    subgraph CT2["Chứng từ thu chi"]
        D["Ngân quỹ chi, ghi sổ"] --> E["Kế toán ghi sổ khoản tiền về bù"]
    end
    E --> F["KTTH lập lệnh xóa quỹ âm"]
    F --> G{"CFO → KSNB → Chủ tịch"}
    G -- "Trả lại" --> F
    G -- "Chủ tịch duyệt" --> H(["Kết thúc"])
```

Khi một chứng từ đang chờ duyệt mà tài khoản chi không đủ tiền, màn hình chứng từ hiện số thiếu. Ngân quỹ, KTTH hoặc Kế toán trưởng nhóm lập đề nghị thấu chi, ghi lý do phải chi ngay, nguồn tiền hoàn trả và hạn hoàn trả. CFO hoặc Chủ tịch duyệt (có thể điều chỉnh hạn) hoặc không duyệt. Khi thấu chi được duyệt, chứng từ đi tiếp và Ngân quỹ chi được dù tài khoản sẽ âm. Sau khi tiền về và khoản thu được ghi sổ, số dư tài khoản trở lại không âm; lúc này KTTH lập lệnh xóa quỹ âm, ghi rõ khoản tiền đã về. Lệnh xóa lần lượt qua CFO, KSNB và Chủ tịch; bất kỳ bước nào cũng có thể trả lại để KTTH lập lại.

**Tuyến duyệt**

Hai việc có hai tuyến khác nhau:

| Việc | Các bước duyệt | Mã |
|---|---|---|
| Đề nghị thấu chi | CFO hoặc Chủ tịch (một người duyệt là xong) | `decide()` |
| Lệnh xóa quỹ âm | CFO → KSNB → Chủ tịch | `cfo → ksnb → chair` |

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Chờ duyệt thấu chi" as pending
    state "Đã duyệt thấu chi" as approved
    state "Không duyệt" as rejected
    state "Đang duyệt lệnh xóa quỹ âm" as clearing
    state "Đã xóa quỹ âm" as cleared
    state "Đã hủy" as cancelled
    [*] --> pending: Đề nghị
    pending --> approved: CFO / Chủ tịch duyệt
    pending --> rejected: Không duyệt
    pending --> cancelled: Lập đề nghị mới
    approved --> clearing: KTTH lập lệnh xóa
    clearing --> approved: Trả lại
    clearing --> cleared: Chủ tịch duyệt
    rejected --> [*]
    cleared --> [*]
```

Trong trạng thái Đang duyệt lệnh xóa quỹ âm, lệnh lần lượt chờ CFO, KSNB rồi Chủ tịch; bước đang chờ hiện kèm trên danh sách.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ duyệt thấu chi | Đã đề nghị, chờ CFO hoặc Chủ tịch | `pending` |
| Đã duyệt thấu chi | Được chi dù thiếu tiền; quỹ âm chưa được xóa | `approved` |
| Không duyệt | CFO hoặc Chủ tịch không đồng ý; chứng từ vẫn bị chặn ghi sổ | `rejected` |
| Đang duyệt lệnh xóa quỹ âm | KTTH đã lập lệnh xóa, đang chờ CFO / KSNB / Chủ tịch | `clearing` |
| Đã xóa quỹ âm | Khoản thấu chi đã được bù và đóng | `cleared` |
| Đã hủy | Đề nghị đang chờ bị thay bằng đề nghị mới cho cùng chứng từ, cùng tài khoản | `cancelled` |

## 3. Input & Output

**Input** – thông tin người dùng nhập vào:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Chứng từ cần thấu chi | Có | Chứng từ đang chờ duyệt hoặc chờ chi, và ghi sổ sẽ làm tài khoản âm | `module` · `doc_id` |
| Lý do | Có | Lý do phải chi ngay và nguồn tiền hoàn trả, từ 10 đến 500 ký tự | `reason` |
| Hạn hoàn trả | Có | Ngày hợp lệ, không trước ngày chứng từ. Người duyệt có thể sửa khi duyệt | `repay_date` |
| Số tiền thấu chi | – | Phần mềm tự tính bằng số thiếu của từng tài khoản | `amount` |
| Ghi chú khi duyệt / không duyệt | Khi không duyệt | Tối đa 500 ký tự | `note` |
| Khoản tiền đã về (lệnh xóa) | Có | Chứng từ thu, ngày, số tiền; từ 10 đến 500 ký tự | `clear_note` |
| Ghi chú khi duyệt / trả lại lệnh xóa | Khi trả lại | Tối đa 500 ký tự | `note` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Báo thiếu tiền trên chứng từ | Khi xem chứng từ đang chờ | Người xem chứng từ: tài khoản, số dư thấp nhất, số chi, số thiếu, đề nghị thấu chi đã có | `doc_info()` |
| Đề nghị thấu chi | Khi đề nghị; mỗi tài khoản thiếu một đề nghị | Danh sách Thấu chi / quỹ âm và mục Việc chờ tôi duyệt | `overdrafts` |
| Thông báo | Khi đề nghị; khi duyệt hoặc không duyệt; khi lệnh xóa sang bước mới, bị trả lại, hoặc hoàn tất | Đề nghị: mọi CFO và Chủ tịch. Kết quả: người đề nghị. Lệnh xóa: người giữ bước tiếp theo; trả lại: KTTH lập lệnh; hoàn tất: KTTH lập lệnh và người đề nghị thấu chi | `_notify()` |
| Lịch sử | Mỗi thao tác | Ghi vào lịch sử của chứng từ gốc | `_doc_log()` |
| Cảnh báo số dư | Khi tài khoản có thấu chi còn hiệu lực | Dashboard: "Thấu chi đã duyệt, hạn …" thay cho cảnh báo âm quỹ; "Thấu chi QUÁ HẠN" khi quá hạn mà vẫn âm; "Đã có tiền về – KTTH lập lệnh xóa quỹ âm" khi số dư đã không âm | `account_alert()` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Phần mềm chặn ghi sổ nếu chứng từ làm tài khoản bị âm vào cuối ngày chứng từ hoặc cuối bất kỳ ngày nào sau đó có phát sinh.
- **R2** Chứng từ chỉ được ghi sổ khi thiếu tiền nếu có thấu chi đã duyệt cho đúng chứng từ và tài khoản đó, với số tiền không nhỏ hơn số thiếu tại lúc ghi sổ.
- **R3** Chỉ đề nghị thấu chi cho chứng từ đang chờ duyệt hoặc chờ chi, và chỉ khi thực sự thiếu tiền.
- **R4** Chỉ Ngân quỹ, KTTH và Kế toán trưởng nhóm được đề nghị thấu chi; KTTH và Kế toán trưởng nhóm chỉ với công ty mình phụ trách.
- **R5** Chỉ CFO hoặc Chủ tịch được duyệt thấu chi, và người đề nghị không được tự duyệt.
- **R6** Không duyệt thấu chi, trả lại lệnh xóa quỹ âm đều phải ghi lý do.
- **R7** Lập đề nghị mới cho cùng chứng từ, cùng tài khoản thì đề nghị đang chờ trước đó bị hủy.
- **R8** Chỉ KTTH phụ trách công ty được lập lệnh xóa quỹ âm, và chỉ khi thấu chi đã duyệt, chứng từ đã ghi sổ và số dư hiện tại của tài khoản không âm.
- **R9** Lệnh xóa quỹ âm phải qua đủ ba bước CFO, KSNB, Chủ tịch theo thứ tự; mỗi bước chỉ người đúng vai trò được xử lý.
- **R10** Lệnh xóa bị trả lại thì khoản thấu chi trở về Đã duyệt thấu chi để KTTH lập lại.
- **R11** Mọi thao tác thấu chi và xóa quỹ âm được ghi vào lịch sử của chứng từ gốc.

**Edge case**

- **E1** Chứng từ ghi lùi ngày, số dư ngày đó vẫn đủ nhưng làm âm một ngày sau → phần mềm chặn (R1).
- **E2** Đề nghị thấu chi khi số dư đủ chi → phần mềm chặn, báo "không cần thấu chi" (R3).
- **E3** Chuyển tiền giữa hai tài khoản → chỉ tài khoản bị trừ tiền được xét thiếu.
- **E4** Thấu chi đã duyệt nhưng trước khi Ngân quỹ chi có chứng từ khác ghi sổ làm số thiếu tăng → phần mềm chặn ghi sổ; cần lập đề nghị thấu chi mới cho đủ số thiếu (R2).
- **E5** Lý do dưới 10 ký tự, hoặc hạn hoàn trả trước ngày chứng từ → phần mềm chặn.
- **E6** Chứng từ bị trả lại hoặc mở lại trong khi đề nghị thấu chi còn chờ → đề nghị phải không duyệt được nữa. ⚠ Hiện phần mềm không kiểm tra trạng thái chứng từ khi duyệt thấu chi, nên CFO hoặc Chủ tịch vẫn duyệt được.
- **E7** Chứng từ bị hủy sau khi thấu chi đã duyệt → khoản thấu chi phải được đóng. ⚠ Hiện khoản thấu chi vẫn ở Đã duyệt thấu chi; không lập được lệnh xóa vì chứng từ không còn ghi sổ, không có cách đóng, và dashboard vẫn hiện cảnh báo thấu chi cho tài khoản.
- **E8** KTTH lập lệnh xóa khi tài khoản vẫn còn âm → phần mềm chặn và báo số còn âm (R8).
- **E9** Tài khoản lại bị âm trong lúc lệnh xóa đang chờ duyệt → Chủ tịch không được duyệt xóa. ⚠ Hiện phần mềm chỉ kiểm tra số dư lúc KTTH lập lệnh, không kiểm tra lại khi các bước duyệt.
- **E10** Quá hạn hoàn trả mà tài khoản vẫn âm → dashboard và danh sách báo quá hạn.
- **E11** Hai người cùng duyệt một đề nghị hoặc một bước lệnh xóa một lúc → chỉ lần bấm đầu có hiệu lực. ⚠ Hiện phần mềm không khóa bản ghi khi duyệt, nên cả hai lần đều được ghi vào lịch sử và người duyệt sau ghi đè thông tin người duyệt trước.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Ngân quỹ | Đề nghị thấu chi cho chứng từ của mọi công ty; xem mọi khoản thấu chi | `treasury` |
| KTTH | Đề nghị thấu chi và lập lệnh xóa quỹ âm cho công ty mình phụ trách; xem khoản thấu chi của công ty mình | `chief_accountant` |
| Kế toán trưởng nhóm | Đề nghị thấu chi cho công ty mình phụ trách; xem khoản thấu chi của công ty mình | `group_chief` |
| CFO | Duyệt hoặc không duyệt thấu chi (trừ đề nghị của chính mình); duyệt hoặc trả lại lệnh xóa ở bước CFO; xem tất cả | `cfo` |
| Kiểm soát nội bộ | Duyệt hoặc trả lại lệnh xóa ở bước KSNB; xem tất cả | `auditor` |
| Chủ tịch | Duyệt hoặc không duyệt thấu chi; duyệt hoặc trả lại lệnh xóa ở bước cuối; xem tất cả | `chairman` |
| Giám đốc nhóm | Xem khoản thấu chi của công ty mình | `director` |
| Vai trò khác | Không xem được | – |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Quỹ âm | Tài khoản ngân hàng hoặc quỹ tiền mặt có số dư trên sổ nhỏ hơn 0 | `balance_now()` |
| Số dư thấp nhất | Số dư nhỏ nhất của tài khoản tính từ cuối ngày chứng từ trở đi, dùng để xét thiếu tiền | `floor_balance()` |
| Số thiếu | Phần tiền còn thiếu nếu ghi sổ chứng từ | `short` |
| Thấu chi | Cho phép chi vượt số dư trong một thời hạn, có người duyệt | `overdrafts` |
| Xóa quỹ âm | Xác nhận tiền đã về bù cho khoản thấu chi và đóng khoản đó | `clear_request()` · `clear_decide()` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |
| CFO | Giám đốc tài chính | `cfo` |
| KSNB | Kiểm soát nội bộ | `auditor` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ thu chi | Gọi kiểm tra số dư ngay trước khi ghi sổ và chặn nếu thiếu tiền; hiện số thiếu trên chứng từ đang chờ để người duyệt đề nghị thấu chi. Khoản thu ghi sổ làm số dư trở lại không âm |
| Dashboard | Hiện cảnh báo thấu chi còn hiệu lực, quá hạn, hoặc đã có tiền về chờ xóa quỹ âm |
| Việc chờ tôi duyệt | Hiện đề nghị thấu chi và lệnh xóa quỹ âm đến lượt người dùng |
