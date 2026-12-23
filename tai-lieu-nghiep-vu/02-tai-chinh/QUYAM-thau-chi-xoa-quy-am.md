# Thấu chi & xóa quỹ âm `QUYAM`

> **Căn cứ:** Quy định Chủ tịch ngày 20/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/cashguard.py` · **Cập nhật:** 22/12/2026

**Mô tả:** Phần mềm không cho ghi sổ một chứng từ nếu việc đó làm tài khoản ngân hàng hoặc quỹ tiền mặt bị âm. Khi buộc phải chi ngay dù chưa đủ tiền, Ngân quỹ hoặc kế toán đề nghị thấu chi (số thiếu, lý do, hạn hoàn trả) để CFO (giám đốc tài chính) hoặc Chủ tịch duyệt; có thấu chi được duyệt thì chứng từ được chi và ghi sổ. Khi tiền đã về bù, KTTH (kế toán phụ trách công ty) lập lệnh xóa quỹ âm, qua CFO, KSNB (kiểm soát nội bộ) và Chủ tịch duyệt để đóng khoản thấu chi. Lãnh đạo theo dõi các khoản thấu chi còn hiệu lực và quá hạn trên dashboard.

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
    pending --> approved: Duyệt
    pending --> rejected: Không duyệt
    pending --> cancelled: Lập đề nghị mới
    approved --> clearing: KTTH lập lệnh xóa
    clearing --> approved: Trả lại
    clearing --> cleared: Chủ tịch duyệt
    rejected --> [*]
    cleared --> [*]
```

**Ghi chú**

- Đang duyệt lệnh xóa quỹ âm: lệnh lần lượt chờ CFO, KSNB rồi Chủ tịch; bước đang chờ hiện kèm trên danh sách.
- Bất kỳ bước nào của lệnh xóa trả lại thì khoản thấu chi về Đã duyệt thấu chi để KTTH lập lại.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Chờ duyệt thấu chi | Đã đề nghị, chờ CFO hoặc Chủ tịch | `pending` | `request()` |
| Đã duyệt thấu chi | Được chi dù thiếu tiền; quỹ âm chưa được xóa | `approved` | `decide()` duyệt · `clear_decide()` trả lại |
| Không duyệt | CFO hoặc Chủ tịch không đồng ý; chứng từ vẫn bị chặn ghi sổ | `rejected` | `decide()` không duyệt |
| Đang duyệt lệnh xóa quỹ âm | KTTH đã lập lệnh xóa, đang chờ CFO / KSNB / Chủ tịch | `clearing` | `clear_request()` · `clear_decide()` duyệt bước CFO, KSNB |
| Đã xóa quỹ âm | Khoản thấu chi đã được bù và đóng | `cleared` | `clear_decide()` duyệt bước Chủ tịch |
| Đã hủy | Đề nghị đang chờ bị thay bằng đề nghị mới cho cùng chứng từ, cùng tài khoản | `cancelled` | `request()` lần sau |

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

**Quy tắc**

- **R1** Không ghi sổ được chứng từ làm tài khoản bị âm vào cuối ngày chứng từ hoặc cuối bất kỳ ngày nào sau đó có phát sinh.
  - Số dư tính từ số dư đầu kỳ khai báo của tài khoản cộng các chứng từ đã ghi sổ.
  - Số dư thấp nhất là số dư nhỏ nhất từ cuối ngày chứng từ trở đi; số thiếu là phần tiền còn thiếu nếu ghi sổ chứng từ.
  - Chứng từ ghi lùi ngày, ngày đó vẫn đủ tiền nhưng làm âm một ngày sau, cũng bị chặn.
  - Kiểm soát này luôn bật, trừ khi bộ phận kỹ thuật tắt cho toàn hệ thống.
- **R2** Chứng từ thiếu tiền chỉ được ghi sổ khi có thấu chi đã duyệt cho đúng chứng từ và tài khoản đó, số tiền không nhỏ hơn số thiếu lúc ghi sổ. Nếu số thiếu tăng thêm (do chứng từ khác ghi sổ trước) thì phải đề nghị thấu chi mới cho đủ.
- **R3** Một người duyệt (CFO hoặc Chủ tịch) là xong. Người đề nghị không tự duyệt thấu chi của mình.
- **R4** Chỉ lập lệnh xóa quỹ âm khi thấu chi đã duyệt, chứng từ đã ghi sổ và số dư hiện tại của tài khoản không âm. Tài khoản còn âm thì phần mềm chặn và báo số còn âm.

**Edge case**

- **E1** Chuyển tiền giữa hai tài khoản → chỉ tài khoản bị trừ tiền được xét thiếu.
- **E2** Chứng từ bị trả lại hoặc mở lại trong khi đề nghị thấu chi còn chờ → đề nghị phải không duyệt được nữa. ⚠ Hiện CFO hoặc Chủ tịch vẫn duyệt được.
- **E3** Chứng từ bị hủy sau khi thấu chi đã duyệt → khoản thấu chi phải được đóng. ⚠ Hiện khoản thấu chi vẫn ở Đã duyệt thấu chi, không lập được lệnh xóa, không có cách đóng, dashboard vẫn cảnh báo.
- **E4** Tài khoản lại bị âm trong lúc lệnh xóa đang chờ duyệt → Chủ tịch không được duyệt xóa. ⚠ Hiện chỉ xét số dư lúc KTTH lập lệnh, các bước duyệt sau không xét lại.
- **E5** Hai người cùng duyệt một đề nghị hoặc một bước lệnh xóa một lúc → chỉ lần bấm đầu có hiệu lực. ⚠ Hiện cả hai lần đều được ghi nhận, người sau ghi đè người duyệt trước.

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

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Nghiệp vụ** | |
| └ Thấu chi & xóa quỹ âm | Xem, duyệt, không duyệt thấu chi; lập lệnh xóa quỹ âm; duyệt, trả lại lệnh xóa |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Người lập chứng từ chi (để tạo tình huống thiếu tiền) | Kế toán viên | Được giao công ty VHS; có quyền lập Thu Chi & Vay nợ | test.ketoan |
| Người đề nghị thấu chi | Ngân quỹ – Thanh toán | Mọi công ty | test.nganquy |
| Người đề nghị thấu chi (công ty mình) | KTTH – Phụ trách kế toán, Kế toán trưởng nhóm | Được giao công ty VHS | test.ktth, test.kttruong |
| Người duyệt thấu chi | Giám đốc tài chính (CFO) hoặc Chủ tịch | Không phải người đề nghị | test.cfo, test.chutich |
| Người lập lệnh xóa quỹ âm | KTTH – Phụ trách kế toán | Được giao công ty VHS | test.ktth |
| Duyệt lệnh xóa: bước CFO, KSNB, Chủ tịch | Giám đốc tài chính (CFO), Kiểm soát nội bộ, Chủ tịch | Đúng thứ tự | test.cfo, test.ksnb, test.chutich |
| Người chỉ xem | Giám đốc khối | Được giao công ty VHS | test.giamdoc |
| Người không được xem | Kế toán ngân sách | – | test.ktngansach |

**Kịch bản thử nhanh:**

1. **Chuẩn bị:** tài khoản VP-VHS-358 của VHS hiện còn khoảng 1,7 triệu đồng (xem lại số dư ở Tổng quan › Dashboard trước khi thử). Chuẩn bị một tệp PDF bất kỳ. test.ketoan lập ở Thu Chi & Vay nợ chứng từ "Nộp thuế, phí, lệ phí" 5.000.000 đồng từ VP-VHS-358, ghi Người đề nghị, đính kèm tệp → Gửi duyệt; test.ktth, test.kttruong, test.cfo, test.giamdoc lần lượt duyệt.
2. test.nganquy mở chứng từ ở Chờ Ngân quỹ chi → thấy báo thiếu tiền; thử xác nhận chi → bị chặn. Bấm "Đề nghị thấu chi", ghi lý do (ít nhất 10 ký tự) và hạn hoàn trả. Mong đợi: đề nghị Chờ duyệt thấu chi, hiện ở Việc chờ tôi duyệt của test.cfo và test.chutich.
3. test.cfo vào Nghiệp vụ › Thấu chi & xóa quỹ âm → Duyệt. test.nganquy xác nhận chi, ghi số UNC. Mong đợi: chứng từ Đã ghi sổ, tài khoản âm; Dashboard của test.cfo hiện "Thấu chi đã duyệt" kèm hạn.
4. Tiền về: test.ketoan lập chứng từ "Thu khác" 5.000.000 đồng vào VP-VHS-358 → Gửi duyệt; test.ktth, test.kttruong, test.cfo, test.giamdoc duyệt. Mong đợi: Đã ghi sổ, số dư tài khoản không còn âm; Việc chờ tôi duyệt của test.ktth hiện việc "Lập lệnh xóa quỹ âm".
5. test.ktth vào Thấu chi & xóa quỹ âm → Lập lệnh xóa quỹ âm, ghi khoản tiền đã về. test.cfo, test.ksnb, test.chutich lần lượt duyệt (thử test.ksnb trả lại không lý do → bị chặn). Mong đợi: Đã xóa quỹ âm.
