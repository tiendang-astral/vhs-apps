# Tờ khai thuế `TOKHAI`

> **Căn cứ:** Thông tư 89/2026/TT-BTC; Luật 67/2025/QH15 (thuế suất TNDN); mã nguồn `Timori-ke-toan-app/tax.mjs`, `invrates.mjs` · **Cập nhật:** 22/12/2026

**Mô tả:** Phần mềm kế toán tự tính các tờ khai thuế của từng công ty từ sổ sách đã ghi sổ, hóa đơn và bảng lương: tờ khai thuế GTGT 01/GTGT, tờ khai khấu trừ thuế TNCN 05/KK-TNCN, bảng tổng hợp quyết toán TNCN 05/QTT-TNCN và bảng tính quyết toán thuế TNDN 03/TNDN. Kế toán bổ sung các chỉ tiêu phải nhập tay, xem đối chiếu với sổ, lưu tờ khai theo kỳ và xuất tệp XML để nhập vào HTKK hoặc eTax. Kế toán trưởng đánh dấu tờ khai đã nộp; từ đó số liệu được chốt và phần mềm báo khi sổ sách thay đổi để cân nhắc khai bổ sung. Phần mềm không tự nộp tờ khai lên cơ quan thuế.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    A["Kế toán trưởng khai Hồ sơ thuế của công ty"] --> B["Kế toán chọn mẫu, kỳ; xem số tự tính, đối chiếu và cảnh báo"]
    B --> C["Kế toán nhập chỉ tiêu tay, lưu tờ khai nháp"]
    C --> D["Kế toán xuất XML"]
    subgraph HT["HTKK / eTax"]
        E["Kế toán nhập XML, kiểm tra, ký và nộp"]
    end
    D --> E
    E --> F["Kế toán trưởng đánh dấu đã nộp"]
    F --> G(["Kết thúc"])
    F -. "Hủy đánh dấu" .-> C
    F -- "Sổ sách thay đổi sau khi nộp" --> H["Kế toán lập tờ khai bổ sung"]
    H --> C
```

## 2. Sơ đồ trạng thái

```mermaid
stateDiagram-v2
    state "Nháp" as draft
    state "Đã nộp" as filed
    [*] --> draft: Lưu tờ khai lần đầu
    draft --> filed: Kế toán trưởng đánh dấu đã nộp
    filed --> draft: Kế toán trưởng hủy đánh dấu
    filed --> draft: Lập tờ khai bổ sung (bản mới)
    draft --> [*]: Xóa nháp
    filed --> [*]
```

**Ghi chú**

- Mỗi tờ khai xác định bằng công ty, mẫu, kỳ và lần khai. Lần khai 0 là tờ khai chính thức; mỗi lần lập bổ sung tạo bản mới, lần khai tăng 1, ở trạng thái Nháp.
- Tờ khai Nháp lưu lại được nhiều lần; mỗi lần lưu, số liệu tính lại theo sổ.
- Màn hình luôn mở bản có lần khai lớn nhất của kỳ.

| Trạng thái | Ý nghĩa | Mã | Mã thao tác dẫn tới |
|---|---|---|---|
| Nháp | Đang lập; số liệu tính lại theo sổ mỗi lần lưu; xóa được | `draft` | lưu tờ khai · `supplement` · `unfile` |
| Đã nộp | Đã đánh dấu nộp cơ quan thuế; số liệu được chốt, không sửa được | `filed` | `file` |

## 3. Input & Output

**Input** – Hồ sơ thuế của công ty, do Kế toán trưởng khai:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Kỳ khai GTGT | Không | Tháng hoặc quý; mặc định quý | `vat_period` |
| Cơ quan thuế (mã, tên) | Không | Tối đa 300 ký tự mỗi trường; ghi vào XML | `tax_office_code` · `tax_office_name` |
| Địa chỉ, điện thoại, email, người ký, ngành nghề | Không | Ghi vào XML | `ward` · `province` · `phone` · `email` · `signer` · `business_line` |
| Thuế suất TNDN | Không | Từ 0 đến 50%; bỏ trống thì phần mềm tự xác định theo doanh thu năm trước | `cit_rate` |
| Doanh thu năm trước | Không | Không âm; bỏ trống thì phần mềm cộng từ sổ | `prev_revenue` |
| Mã tờ khai, phiên bản XML | Không | Phải khớp bản HTKK đang áp dụng; nhập thử vào HTKK trước khi nộp. Mã tờ khai GTGT mặc định 842 | `maTKhai_gtgt` · `pban_gtgt` · `maTKhai_tncn` · `pban_tncn` |

**Input** – khi lập tờ khai:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Mẫu tờ khai | Có | 01/GTGT, 05/KK-TNCN, 05/QTT-TNCN hoặc 03/TNDN | `form` |
| Kỳ | Có | Đúng loại kỳ của mẫu (bảng Theo loại) | `period` |
| Chỉ tiêu nhập tay | Không | Chỉ các chỉ tiêu được phép nhập của từng mẫu; là số, không quá 10^15; sai thì bị chặn và báo tên chỉ tiêu | `manual` |

**Theo loại** – điểm khác nhau giữa bốn mẫu:

| | Thuế GTGT | Khấu trừ TNCN | Quyết toán TNCN | Quyết toán TNDN |
|---|---|---|---|---|
| Mẫu | `01/GTGT` | `05/KK-TNCN` | `05/QTT-TNCN` | `03/TNDN` |
| Kỳ | Tháng hoặc quý | Quý (Thông tư 89/2026 bỏ kỳ khai tháng) | Năm | Năm |
| Số tự tính lấy từ | Hóa đơn trên chứng từ đã ghi sổ có ngày hóa đơn trong kỳ; hóa đơn nhiều thuế suất được tách theo từng thuế suất | Bảng lương đã ghi sổ các tháng trong kỳ | Bảng lương đã ghi sổ cả năm; thuế cả năm tính lại theo biểu lũy tiến năm | Lợi nhuận trước thuế trên Báo cáo kết quả kinh doanh; thuế đã tạm nộp từ sổ |
| Chỉ tiêu nhập tay | [22], [23a], [24a], thuế không đủ điều kiện khấu trừ khác, [32b], [34a], [37], [38], [39a], [40b], [42] | [23], [25]–[28], [37]–[41], [45] | Không có | Các khoản điều chỉnh nhóm B, C, E, G và thuế suất [C7a] |
| Đối chiếu với sổ | [35] với phát sinh Có TK 3331; [24] với Nợ TK 133; [34] với doanh thu thuần TK 511 trừ 521 | [42] với phát sinh Có TK 3335 | Không | E1 với chi phí thuế TNDN hiện hành Nợ TK 8211 |
| Gợi ý thêm | Số thuế không được khấu trừ do Quét hóa đơn phát hiện | Số tháng có bảng lương | Người thiếu mã số thuế | Chi phí có thể không được trừ: hóa đơn từ 5 triệu trả tiền mặt, tiền phạt, chi phí từ 200.000 đồng không kèm hóa đơn |
| Xuất XML | Có | Có | Không (lập trên HTKK theo bảng tính) | Không (lập trên HTKK theo bảng tính) |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Bảng chỉ tiêu tờ khai | Khi xem | Màn hình Tờ khai thuế; chỉ tiêu tự tính, nhập tay và công thức | `compute()` |
| Bảng đối chiếu với sổ | Khi xem | Cùng màn hình; lệch quá 1.000 đồng thì thành cảnh báo | `recon` |
| Cảnh báo | Khi xem | Cùng màn hình | `warnings` |
| Tờ khai đã lưu | Khi lưu | Danh sách tờ khai của công ty, theo kỳ và lần khai | `tax_returns` |
| Tệp XML | Khi bấm xuất (01/GTGT, 05/KK-TNCN) | Tải về; tên tệp gồm mã số thuế, mẫu, kỳ, lần khai; tờ khai bổ sung ghi loại bổ sung và số lần | `toXml()` |
| Cảnh báo ở Kiểm tra số liệu | Khi xem Kiểm tra số liệu | Kỳ GTGT đã kết thúc có hóa đơn mà chưa lập tờ khai; tờ khai GTGT đã nộp mà sổ đã đổi | `checks()` |
| Nhật ký | Mỗi lần khai Hồ sơ thuế, lưu, lập bổ sung, đánh dấu, hủy đánh dấu, xóa | Nhật ký của phần mềm kế toán | `audit()` |

## 4. Quy tắc & Edge case

**Quy tắc**

*Chung*

- **R1** Số tự tính chỉ lấy từ chứng từ, hóa đơn, bảng lương đã ghi sổ. Khi cộng phát sinh tài khoản để đối chiếu, bút toán kết chuyển và số dư đầu kỳ không được tính. Chỉ tiêu là một ô có mã số trên tờ khai, ví dụ [25].
- **R2** Tờ khai đã nộp không sửa, không lưu đè được; muốn thay đổi phải lập tờ khai bổ sung.
- **R3** Tờ khai đã nộp luôn hiển thị số đã chốt. Tính lại theo sổ ra số khác thì phần mềm báo các chỉ tiêu đã đổi và nhắc cân nhắc khai bổ sung.
- **R4** Tệp XML xuất theo số đã lưu của tờ khai, không theo số đang tính lại trên màn hình. Tệp dùng để nhập vào HTKK (phần mềm hỗ trợ kê khai) hoặc eTax (cổng nộp thuế điện tử) của cơ quan thuế.
- **R5** Khi lưu, phần mềm kiểm tra tờ khai không bị người khác sửa kể từ lúc mở; bị sửa thì yêu cầu tải lại.

*Thuế GTGT*

- **R6** Chỉ tiêu [22] mặc định lấy [43] của tờ khai kỳ trước đã lưu trong phần mềm; kế toán nhập tay khác thì phần mềm báo chênh lệch.
- **R7** Thuế GTGT của hóa đơn đầu vào từ 5 triệu đồng đánh dấu thanh toán tiền mặt tự động bị loại khỏi [25].
- **R8** Hóa đơn đầu vào không chịu thuế hoặc không kê khai không được tính vào [23], [24].
- **R9** Hóa đơn bán ra thuế suất 8% được cộng vào dòng thuế suất 10% ([32], [33]) và phần mềm nhắc lập phụ lục giảm thuế.
- **R10** Kỳ không có hóa đơn nào thì [21] "không phát sinh" được đánh dấu.
- **R11** Thuế đề nghị hoàn [42] không vượt quá số chưa khấu trừ hết [41].

*Thuế TNCN và TNDN*

- **R12** 05/KK-TNCN chỉ tính người có bảng lương đã ghi sổ trong kỳ; người cư trú và không cư trú tách riêng.
- **R13** Quyết toán TNCN tính lại thuế cả năm theo biểu lũy tiến năm chỉ với cá nhân cư trú (khai ở hồ sơ nhân viên) có hợp đồng lao động; người khác lấy đúng số đã khấu trừ.
- **R14** Thuế suất TNDN lấy theo thứ tự: số Kế toán trưởng nhập ở tờ khai, số khai ở Hồ sơ thuế, rồi tự xác định theo doanh thu năm trước (đến 3 tỷ đồng: 15%; đến 50 tỷ đồng: 17%; còn lại 20%).
- **R15** Số thuế TNDN đã tạm nộp mặc định lấy từ tiền nộp thuế (Nợ TK 3334, Có tiền) trong năm; kế toán nhập tay thì dùng số nhập.

**Edge case**

*Khi lập và lưu*

- **E1** Kỳ đang lập khác kỳ khai GTGT trong Hồ sơ thuế (ví dụ hồ sơ khai quý, lập theo tháng) → chỉ cảnh báo, vẫn lập được.
- **E2** Chưa có tờ khai kỳ trước trong phần mềm → [22] bằng 0 và phần mềm nhắc kiểm tra, nhập tay (R6).
- **E3** Tờ khai kỳ trước còn Nháp → [22] chỉ nên lấy từ tờ khai đã nộp. ⚠ Hiện phần mềm lấy [43] của bản mới nhất kỳ trước, kể cả khi còn Nháp.
- **E4** Quét hóa đơn phát hiện hóa đơn đầu vào không đủ điều kiện khấu trừ (đã hủy, bị thay thế, chưa cấp mã, bất hợp pháp, trả tiền mặt) mà chỉ tiêu loại trừ đang nhập ít hơn → cảnh báo kèm số gợi ý; kế toán tự nhập vào chỉ tiêu "không đủ điều kiện khấu trừ khác".
- **E5** Có hóa đơn của người bán không hoạt động tại địa chỉ đăng ký hoặc đã ngừng hoạt động → cảnh báo để Kế toán trưởng quyết định có loại hay không.
- **E6** Quý chưa đủ 3 tháng bảng lương đã ghi sổ → cảnh báo tờ khai TNCN chưa đủ số liệu.
- **E7** Năm quyết toán:
  - Lỗ → cảnh báo được chuyển lỗ tối đa 5 năm.
  - Còn phải nộp TNDN → nhắc rủi ro tiền chậm nộp nếu tạm nộp 4 quý thấp hơn 80% số quyết toán.
- **E8** Hai người cùng lưu lần đầu một tờ khai → người lưu sau bị báo "Dữ liệu bị trùng".
- **E9** Người thứ hai mở màn hình trước khi người thứ nhất lưu lần đầu, rồi lưu sau → phải được báo tờ khai đã bị sửa (R5). ⚠ Hiện lần lưu sau ghi đè tờ khai của người thứ nhất mà không báo.

*Sau khi nộp*

- **E10** Kế toán trưởng hủy đánh dấu đã nộp → tờ khai về Nháp; không bắt buộc ghi lý do.
- **E11** Xuất XML tờ khai bổ sung → bản XML phải đủ để nộp bổ sung. ⚠ Hiện XML chỉ ghi loại tờ khai bổ sung và số lần, không có phụ lục; bản giải trình khai bổ sung phải lập thêm trên HTKK.
- **E12** Hóa đơn điều chỉnh, thay thế làm đổi số của kỳ đã nộp → Quét hóa đơn điện tử nhắc khai bổ sung.

## 5. Phân quyền

Quyền theo vai trò trong phần mềm kế toán và công ty được giao.

| Vai trò | Quyền | Mã |
|---|---|---|
| Kế toán viên | Xem Hồ sơ thuế, xem và tính thử tờ khai; lưu tờ khai nháp, lập tờ khai bổ sung, xóa tờ khai nháp (kể cả do người khác lập); xuất XML | `ketoan` |
| Kế toán trưởng (KTTH, Kế toán trưởng nhóm) | Như Kế toán viên; khai Hồ sơ thuế; đánh dấu và hủy đánh dấu đã nộp | `ktt` |
| Chỉ xem | Xem Hồ sơ thuế, danh sách và nội dung tờ khai; xuất XML | `viewer` |
| Quản trị hệ thống | Như Kế toán trưởng với mọi công ty | `admin` |
| Hành chính nhân sự | Không vào được | `hcns` |

## 6. Trang chức năng

| Trang | Chức năng |
|---|---|
| **Báo cáo tài chính & Thuế** (phần mềm Kế toán) | |
| ├ Tờ khai thuế | Chọn mẫu, kỳ; Tính lại, Lưu tờ khai, Lập tờ khai bổ sung, Xóa nháp, Xuất XML, Đánh dấu đã nộp, Hủy đánh dấu |
| └ Tờ khai thuế › Hồ sơ thuế | Khai hồ sơ thuế |

## 7. Tài khoản kiểm thử

Mỗi người tham gia luồng cần một tài khoản có vai trò dưới đây. Tài khoản test và mật khẩu chung: [TAI-KHOAN-TEST.md](../TAI-KHOAN-TEST.md).

| Người trong luồng | Vai trò cần có | Điều kiện thêm | Tài khoản test |
|---|---|---|---|
| Kế toán trưởng khai Hồ sơ thuế, đánh dấu đã nộp | Kế toán trưởng (phần mềm Kế toán) | Được giao công ty VHS ở phần mềm Kế toán | test.ktth hoặc test.kttruong |
| Kế toán lập, lưu tờ khai nháp, xuất XML | Kế toán viên (phần mềm Kế toán) | Được giao công ty | test.ketoan |
| Lãnh đạo chỉ xem | Chỉ xem (phần mềm Kế toán) | Được giao công ty; xem và xuất XML, không lưu | test.cfo (test.chutich, test.ksnb cùng quyền) |
| Người không được vào | Hành chính nhân sự (phần mềm Kế toán) | – | test.hcns |

**Kịch bản thử nhanh:**

1. Đăng nhập phần mềm Kế toán bằng test.ktth, chọn VHS, vào Báo cáo tài chính & Thuế › Tờ khai thuế, bấm Hồ sơ thuế, khai kỳ khai GTGT, cơ quan thuế, người ký rồi lưu. Mong đợi: phần mềm báo "Đã lưu hồ sơ thuế".
2. Đăng nhập test.ketoan, mở Tờ khai thuế › Tờ khai thuế GTGT (01/GTGT), chọn kỳ quý 4/2026 (hoặc tháng, theo Hồ sơ thuế), bấm Tính lại, rồi Lưu tờ khai và Xuất XML. Mong đợi: bảng Tờ khai đã lập có dòng Lần đầu, trạng thái Nháp, người lập test.ketoan; không có nút Đánh dấu đã nộp. Sổ VHS ở local chưa có chứng từ đã ghi sổ nên các chỉ tiêu có thể bằng 0; làm trước kịch bản [Quét hóa đơn điện tử](QUETHD-quet-hoa-don-dien-tu.md) và ghi sổ chứng từ nháp nếu muốn có số liệu.
3. Đăng nhập test.ktth, mở tờ khai vừa lưu, bấm Đánh dấu đã nộp. Mong đợi: trạng thái Đã nộp; không lưu đè được nữa, chỉ còn Lập tờ khai bổ sung và Hủy đánh dấu đã nộp.
4. Đăng nhập test.ketoan, bấm Lập tờ khai bổ sung. Mong đợi: dòng mới Bổ sung 1, trạng thái Nháp.
5. Đăng nhập test.cfo: xem được danh sách và nội dung tờ khai, không có nút Lưu tờ khai. Đăng nhập test.hcns: không thấy mục Tờ khai thuế.
