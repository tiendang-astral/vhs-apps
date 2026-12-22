# Đánh giá hiệu quả & dấu hiệu né lỗi `HIEUQUA`

> **Loại tài liệu:** Mô tả chức năng đang chạy · **Căn cứ:** Phương án Chủ tịch duyệt ngày 17/11/2026; mã nguồn `Timori-Quan-tri-tai-chinh/app/services/hrperf.py`, `perfeng.py` · **Cập nhật:** 21/12/2026
>
> **Ký hiệu sơ đồ:** `["…"]` một bước công việc · `{"…"}` bước duyệt · khung = các bước thực hiện ở chức năng khác.

**Mô tả:** Phần mềm tự chấm điểm hiệu quả 0–100 cho từng người dùng TIMORI ONE, chỉ dựa trên thao tác thật trên phần mềm, không nhập tay: lập chứng từ, duyệt, tốc độ xử lý, số lần bị trả lại, việc treo lâu, việc được giao, điểm nhiệm vụ tháng. Mỗi lỗi xảy ra (bị trả lại, mở lại hoặc hủy chứng từ đã ghi sổ, đính chính hợp đồng…) được tính điểm và chia trách nhiệm cho người lập cùng mọi cấp đã duyệt. Phần mềm cũng tự dò các dấu hiệu né lỗi (hủy rồi lập lại, lập chứng từ bù trừ, chia nhỏ hồ sơ, duyệt khi chưa mở hồ sơ, dùng chung thiết bị…) và chờ Chủ tịch kết luận. Chủ tịch chốt bảng xếp hạng cuối mỗi tuần hoặc tháng.

**Yêu cầu kỹ thuật:** Kỳ xem: tuần này, tuần trước, tháng này, tháng trước, 30 ngày hoặc 90 ngày (tùy chọn từ 7 đến 180 ngày). Mỗi lần kết luận tối đa 500 dấu hiệu. Số liệu tính lại mỗi lần mở; chưa có số liệu về thời gian phản hồi khi dữ liệu lớn.

---

## 1. Luồng hoạt động

```mermaid
flowchart TD
    subgraph NV["Các nghiệp vụ có duyệt"]
        A["Nhân viên lập, các cấp duyệt, trả lại, mở lại, hủy"]
    end
    A --> B["Chủ tịch, CFO, quản lý xem bảng hiệu quả"]
    B --> C{"Chủ tịch kết luận dấu hiệu né lỗi"}
    C -- "Xác nhận hoặc bác bỏ" --> F["Chủ tịch chốt kỳ tuần trước hoặc tháng trước"]
    F --> G(["Kết thúc, bảng xếp hạng giữ nguyên"])
```

Mọi thao tác trên chứng từ, đề nghị, khai báo, hợp đồng, nghỉ phép được phần mềm ghi lại. Khi có người mở bảng hiệu quả, phần mềm tính điểm lỗi, chia trách nhiệm, dò dấu hiệu né lỗi mới và đưa vào danh sách chờ Chủ tịch kết luận. Chủ tịch xác nhận (điểm lỗi của dấu hiệu đó nhân đôi) hoặc bác bỏ (ghi lý do), có thể chọn nhiều dấu hiệu một lần. Khi tuần hoặc tháng đã kết thúc, Chủ tịch bấm chốt; từ đó bảng xếp hạng của kỳ được giữ nguyên, lỗi phát hiện sau tính vào kỳ sau.

**Cách chấm điểm**

Điểm hiệu quả là bình quân có trọng số của các tiêu chí người đó có dữ liệu. Tiêu chí không phù hợp với việc người đó làm thì không tính và trọng số được chia lại.

| Tiêu chí | Trọng số | Cách tính | Chỉ tính khi | Mã |
|---|---|---|---|---|
| Độ chính xác số liệu | 25 | 100 trừ 10 lần số điểm lỗi trên mỗi 100 hồ sơ; từ 10 điểm lỗi trên 100 hồ sơ trở lên là 0 | Có ít nhất 3 hồ sơ hoặc có điểm lỗi | `accuracy` |
| Tốc độ duyệt | 20 | Thời gian xử lý bình quân từ 4 giờ trở xuống được 100, từ 48 giờ trở lên là 0 | Có ít nhất 3 lượt duyệt | `speed` |
| Việc được giao đúng hạn | 13 | Tỷ lệ việc hoàn thành đúng hạn | Có ít nhất 2 việc đến hạn trong kỳ | `tasks` |
| Chất lượng hồ sơ lập | 12 | Tỷ lệ hồ sơ của mình không bị trả lại | Có ít nhất 3 hồ sơ của mình | `quality` |
| Không để treo | 10 | 100 trừ 20 cho mỗi hồ sơ đang giữ quá hạn hoặc bản nháp quá 3 ngày | Là người duyệt, hoặc đang giữ hồ sơ, hoặc có bản nháp cũ | `backlog` |
| Khối lượng | 10 | So với trung vị của những người cùng vai trò, tối đa 100 | Có thao tác trong kỳ | `volume` |
| Điểm nhiệm vụ tháng | 10 | Bình quân điểm các tháng đã chốt | Có tháng đã chốt | `kpi` |

Mỗi lần đi muộn, về sớm đã được duyệt trừ thêm 2 điểm. Người có ít hơn 5 thao tác, không có việc được giao, không có điểm nhiệm vụ và không có lỗi thì không xếp hạng.

**Điểm lỗi và chia trách nhiệm**

Mỗi lỗi có điểm gốc, nhân với hệ số số tiền và hệ số nguyên nhân. Người lập chịu toàn bộ điểm; mỗi người đã duyệt hồ sơ đó chịu thêm theo hệ số vị trí.

| Lỗi | Điểm gốc | Mã |
|---|---|---|
| Bị trả lại, từ chối khi đang duyệt | 1 | `return_` |
| Mở lại chứng từ đang duyệt / đã ghi sổ | 1 / 3 | `reopen_pending` · `reopen_posted` |
| Hủy chứng từ đang duyệt / đã ghi sổ | 2 / 4 | `cancel_pending` · `cancel_posted` |
| Đề nghị đã duyệt xong bị kế toán trả lại chứng từ chi | 3 | `voucher_returned` |
| Đính chính hợp đồng đã ký | 3 | `contract_correction` |
| Hủy hoặc xóa rồi lập lại cùng nội dung | 2 (1 nếu hồ sơ đã bị trả lại trước đó) | `twin` |
| Bỏ ghi sổ / hủy sau ghi sổ ở phần mềm kế toán | 3 / 4 | `acc_unpost` · `acc_cancel_after_post` |
| Xuất hóa đơn khi chưa đủ hàng: hết tháng chưa bổ sung / phải điều chỉnh, thay thế / phải xin gia hạn | 3 / 2 / 1 | `invoice_fix_overdue` · `invoice_adjust` · `invoice_extend` |

| Hệ số | Giá trị | Mã |
|---|---|---|
| Số tiền | Dưới 100 triệu ×1 · từ 100 triệu đến 1 tỷ ×1,5 · trên 1 tỷ ×2 | `amount_factor()` |
| Nguyên nhân | Sai do nhập liệu, kiểm tra ×1 · lập trùng ×1 · sai từ chứng từ gốc bên ngoài ×0,3 · thay đổi nghiệp vụ ×0 | `CAUSES` |
| Vị trí người duyệt | KSNB, KTTH 0,6 · Kế toán trưởng nhóm, Trưởng phòng HCNS 0,5 · Trưởng bộ phận, Pháp chế, Quản lý hợp đồng 0,4 · CFO, Giám đốc khối 0,3 · Ngân quỹ 0,2 (0,6 khi lỗi sai tài khoản, số tiền) · Chủ tịch 0 | `ROLE_COEF` |

Người trả lại đúng (người lập sửa nội dung hoặc bỏ hồ sơ) được ghi một lần phát hiện lỗi; mỗi lần phát hiện trừ 1 điểm lỗi của chính người đó, tối đa một nửa số điểm lỗi. Người trả lại mà hồ sơ được gửi lại nguyên văn rồi được duyệt thì bị tính "trả lại không cần thiết", mỗi lần 0,5 điểm lỗi.

## 2. Sơ đồ trạng thái

Sơ đồ thể hiện vòng trạng thái của một dấu hiệu né lỗi.

```mermaid
stateDiagram-v2
    state "Chờ kết luận" as pending
    state "Đã xác nhận" as confirmed
    state "Đã bác bỏ" as dismissed
    [*] --> pending: Phần mềm phát hiện
    pending --> confirmed: Chủ tịch xác nhận
    pending --> dismissed: Chủ tịch bác bỏ, ghi lý do
    confirmed --> pending: Chủ tịch xem lại
    dismissed --> pending: Chủ tịch xem lại
    confirmed --> [*]
    dismissed --> [*]
```

Mỗi dấu hiệu chỉ được ghi một lần; lần tính sau không ghi đè kết luận đã có. Kỳ đánh giá có thêm một trạng thái riêng: khi Chủ tịch chốt, bảng xếp hạng của kỳ được lưu lại và không tính lại nữa.

| Trạng thái | Ý nghĩa | Mã |
|---|---|---|
| Chờ kết luận | Phần mềm vừa phát hiện, chưa tính điểm | `pending` |
| Đã xác nhận | Chủ tịch xác nhận là né lỗi; người đó chịu gấp đôi điểm của dấu hiệu | `confirmed` |
| Đã bác bỏ | Chủ tịch xác định không phải né lỗi; không tính điểm | `dismissed` |
| Kỳ đã chốt | Bảng xếp hạng của tuần hoặc tháng đã được Chủ tịch chốt | `perf_closes` |

## 3. Input & Output

**Input** – phần lớn số liệu phần mềm tự lấy từ nhật ký thao tác. Người dùng chỉ nhập các thông tin sau:

| Trường | Bắt buộc | Ràng buộc | Mã |
|---|---|---|---|
| Nguyên nhân khi đề nghị mở lại, hủy chứng từ | Có | Một trong bốn nguyên nhân ở bảng hệ số. Chọn "lập trùng" thì phải có chứng từ khác còn hiệu lực, lập trước, cùng loại, cùng đối tượng, số tiền lệch không quá 5% | `cause` |
| Bằng chứng | Với nguyên nhân bên ngoài hoặc thay đổi nghiệp vụ | Ít nhất 5 ký tự (số văn bản ngân hàng, hóa đơn điều chỉnh, biên bản…), kèm tệp trên chứng từ | `evidence` |
| Kỳ xem, công ty | Không | Mặc định 30 ngày, toàn bộ phạm vi người xem | `period` · `company_id` |
| Kết luận dấu hiệu | Khi Chủ tịch kết luận | Xác nhận, bác bỏ hoặc xem lại; bác bỏ phải ghi lý do; mỗi lần tối đa 500 dấu hiệu | `op` · `note` |

**Theo loại** – các dấu hiệu né lỗi phần mềm tự dò:

| Dấu hiệu | Phát hiện khi | Điểm khi xác nhận | Mã |
|---|---|---|---|
| Hủy với lý do "không phải lỗi" rồi lập lại | Trong 30 ngày có hồ sơ mới cùng nội dung | Gấp đôi điểm lỗi hủy | `twin_after_cancel` |
| Lập chứng từ bù trừ thay vì đề nghị sửa, hủy | Hai chứng từ cùng công ty, cùng đối tượng, cùng số tiền, ngược chiều, cách nhau không quá 60 ngày | 3 × hệ số số tiền, nhân đôi | `offset` |
| Nghi chia nhỏ hồ sơ | Từ 3 hồ sơ dưới 100 triệu cùng người lập, cùng đối tượng trong 7 ngày, tổng từ 100 triệu | 1, nhân đôi | `split` |
| Ngày chứng từ lùi xa ngày lập | Ngày chứng từ sớm hơn ngày lập quá 15 ngày | 1, nhân đôi | `backdate` |
| Bút toán điều chỉnh, đảo ở phần mềm kế toán | Phần mềm kế toán báo có bút toán điều chỉnh | 3 × hệ số số tiền, nhân đôi | `adjust` |
| Hay chọn nguyên nhân "bên ngoài / thay đổi nghiệp vụ" | Từ 3 lần, tỷ lệ trên 50% và gấp đôi bình quân chung | 0 | `cause_outlier` |
| Duyệt khi chưa mở hồ sơ | Từ 3 lần trong kỳ duyệt khoản từ 100 triệu mà chưa mở hồ sơ, hoặc mới mở chưa tới 30 giây đã duyệt | 0 | `quick_approve` |
| Rút, hủy hồ sơ khi đang ở bước người duyệt | Người lập hủy đề nghị đang chờ, không qua bước trả lại | 0 | `recall_hold` |
| Nhiều tài khoản cùng một thiết bị | Cùng một trình duyệt đăng nhập từ 2 tài khoản trong một ngày | 0 | `device` |
| Nghi một người nhiều tài khoản | Trùng họ tên hoặc email giữa các tài khoản đang hoạt động | 0 | `identity` |
| Đổi tài khoản ngân hàng đối tác sát ngày chi | Đổi số tài khoản đối tác được duyệt trong vòng 7 ngày trước hoặc sau một khoản chi cho đối tác đó | 0 | `bank_change` |

**Output** – kết quả phần mềm tạo ra:

| Kết quả | Khi nào | Gửi cho ai / lưu ở đâu | Mã |
|---|---|---|---|
| Bảng hiệu quả | Mỗi lần mở | Tóm tắt hôm nay, 7 ngày, 14 ngày; xu hướng 8 tuần, 6 tháng; 10 người cao điểm nhất; tối đa 8 người cần chú ý; người chưa có thao tác; tổng hợp theo vai trò; lỗi theo loại | `report()` |
| Chi tiết một người | Khi bấm vào tên | Các lỗi người đó chịu, phần điểm và vai trò trong từng lỗi; các dấu hiệu né lỗi | `person` |
| Dấu hiệu né lỗi | Mỗi lần có người mở bảng hiệu quả | Lưu ở danh sách chờ Chủ tịch kết luận | `perf_flags` |
| Bảng xếp hạng đã chốt | Khi Chủ tịch chốt | Lưu lại, hiện thay cho bảng tính lại khi xem đúng kỳ đó ở phạm vi toàn tập đoàn | `perf_closes` |
| Dấu vết thao tác | Khi đăng nhập, khi mở hồ sơ, khi gửi duyệt | Thiết bị đăng nhập, lần mở xem hồ sơ (cách nhau ít nhất 10 phút), nội dung chính của hồ sơ lúc gửi | `perf_logins` · `perf_views` · `perf_snapshots` |

## 4. Quy tắc & Edge case

*R là quy tắc luôn phải đúng. E là tình huống đặc biệt và cách phần mềm xử lý. Dấu ⚠ đánh dấu chỗ phần mềm hiện chưa làm đúng. Khi góp ý, vui lòng ghi kèm mã (ví dụ "sửa R5").*

**Quy tắc**

- **R1** Điểm chỉ lấy từ thao tác thật trên phần mềm, không ai nhập tay điểm.
- **R2** Chỉ chứng từ kế toán được tính là "lập"; đề nghị tạm ứng, thanh toán của nhân viên không tính là lập, chỉ dùng làm mẫu số cho độ chính xác và chất lượng.
- **R3** Chứng từ phần mềm tự lập từ đề nghị, hợp đồng hoặc bảng lương được tính là "lập" cho người kế toán xử lý đầu tiên; lượt đó không tính thêm là lượt duyệt.
- **R4** Thời gian xử lý tính từ thao tác ngay trước trên cùng hồ sơ đến lúc người duyệt xử lý; nhắc duyệt không làm mới mốc; tối đa 30 ngày.
- **R5** Lượt duyệt khoản từ 100 triệu khi chưa mở hồ sơ hoặc mở dưới 30 giây không được tính vào tốc độ.
- **R6** Mỗi lỗi chia cho người lập và mọi cấp đã duyệt hồ sơ trong lần gửi đó; mỗi người chỉ chịu một lần trên một lỗi; người lập không chịu thêm phần của người duyệt.
- **R7** Không đánh giá Quản trị hệ thống, Chủ tịch và nhân viên chỉ dùng Công việc & Nghỉ phép.
- **R8** Chỉ Chủ tịch kết luận dấu hiệu né lỗi và chốt kỳ.
- **R9** Bác bỏ dấu hiệu phải ghi lý do.
- **R10** Chỉ chốt được kỳ đã kết thúc; mỗi kỳ chốt một lần.
- **R11** Hồ sơ đã hủy, đã xóa không tính vào khối lượng và mẫu số.
- **R12** Người hay bị nghi chia nhỏ hồ sơ bị trừ 2 hồ sơ ở phần khối lượng cho mỗi lần nghi.

**Edge case**

*Phạm vi xem*

- **E1** Quản lý mở bảng hiệu quả → chỉ thấy mình và các vị trí dưới quyền: CFO thấy người làm tài chính; Kế toán trưởng nhóm thấy KTTH, kế toán viên, Ngân quỹ cùng công ty; KTTH thấy kế toán viên cùng công ty; Giám đốc khối thấy người cùng công ty trừ Giám đốc, CFO, KSNB; Trưởng phòng HCNS thấy nhân viên HCNS; ngoài ra mọi người dưới mình theo sơ đồ tổ chức.
- **E2** Người không phải Chủ tịch, KSNB xem chi tiết một người → chỉ thấy dấu hiệu đã được xác nhận, không thấy dấu hiệu đang chờ hoặc đã bác bỏ.
- **E3** Giám đốc khối chọn một công ty ngoài phạm vi → phần mềm chặn.
- **E4** Xem kỳ đã chốt theo từng công ty → phải hiện đúng bảng đã chốt. ⚠ Hiện bảng chốt chỉ dùng khi xem toàn tập đoàn; xem theo công ty vẫn tính lại theo số liệu mới.

*Kết luận và chốt*

- **E5** Kết luận nhiều dấu hiệu mà có dấu hiệu đã được kết luận trước đó → phần mềm chặn cả lần, báo số dấu hiệu cần tải lại trang.
- **E6** Chọn "lập trùng" khi không có chứng từ trùng → phần mềm chặn, yêu cầu chọn đúng nguyên nhân.
- **E7** Chốt kỳ 30 ngày, 90 ngày hoặc tuần, tháng hiện tại → phần mềm chặn vì kỳ chưa kết thúc (R10).
- **E8** Hai người cùng mở bảng hiệu quả lúc phần mềm đang ghi một dấu hiệu mới → cả hai phải xem được bình thường. ⚠ Hiện phần mềm kiểm tra rồi mới ghi, nên người mở sau có thể bị báo lỗi trùng dấu hiệu và không xem được lần đó.

*Số liệu*

- **E9** Phần mềm kế toán không trả lời → vẫn tính điểm, bỏ qua phần bỏ ghi sổ, hủy sau ghi sổ ở phần mềm kế toán, và ghi rõ chưa lấy được.
- **E10** Hai người trùng họ tên → số hồ sơ đang giữ quá hạn phải tính riêng cho từng người. ⚠ Hiện phần này ghép theo họ tên nên hai người trùng tên bị cộng chung.
- **E11** Dữ liệu nhiều năm → bảng phải mở nhanh. ⚠ Hiện mỗi lần mở, phần mềm đọc toàn bộ chứng từ và nhật ký từ trước tới nay rồi mới lọc theo kỳ, nên càng về sau càng chậm.
- **E12** Một người chỉ duyệt, không lập → không bị chấm chất lượng hồ sơ lập; một người chỉ lập → không bị chấm tốc độ duyệt.

## 5. Phân quyền

| Vai trò | Quyền | Mã |
|---|---|---|
| Chủ tịch | Xem toàn bộ, theo từng công ty; xem mọi dấu hiệu; kết luận dấu hiệu; chốt kỳ. Không bị đánh giá | `chairman` |
| KSNB | Xem toàn bộ và mọi dấu hiệu để hậu kiểm; không kết luận, không chốt | `auditor` |
| CFO, Giám đốc khối, Kế toán trưởng nhóm, KTTH, Trưởng phòng HCNS | Xem mình và vị trí dưới quyền (E1); chỉ thấy dấu hiệu đã xác nhận | `cfo` · `director` · `group_chief` · `chief_accountant` · `hr_head` |
| Người dùng khác của TIMORI ONE | Xem điểm của chính mình | – |
| Nhân viên chỉ dùng Công việc & Nghỉ phép, Quản trị hệ thống | Không xem | `employee` · `admin` |

## 6. Thuật ngữ

| Thuật ngữ | Nghĩa | Mã |
|---|---|---|
| Chặn | Phần mềm không cho thực hiện tiếp và hiện rõ lý do | API trả lỗi 4xx kèm lý do; không chỉ ẩn nút |
| Điểm lỗi | Điểm gốc của lỗi nhân hệ số số tiền và hệ số nguyên nhân | `points` |
| Hệ số vị trí | Phần điểm lỗi một người duyệt phải chịu so với người lập | `ROLE_COEF` |
| Dấu hiệu né lỗi | Thao tác có thể nhằm che lỗi hoặc tránh luồng duyệt, chờ Chủ tịch kết luận | `perf_flags` |
| Dấu vân tay hồ sơ | Các thông tin chính (loại, đối tượng, số tiền…) dùng để nhận ra hồ sơ lập lại cùng nội dung | `fp` |
| Trả lại không cần thiết | Trả lại mà người lập gửi lại nguyên văn và hồ sơ vẫn được duyệt | `unjust` |
| Chốt kỳ | Chủ tịch lưu lại bảng xếp hạng của tuần hoặc tháng đã kết thúc | `close_period()` |
| KSNB | Kiểm soát nội bộ | `auditor` |
| KTTH | Kế toán phụ trách công ty | `chief_accountant` |

## 7. Chức năng liên quan

| Chức năng | Liên quan thế nào |
|---|---|
| Chứng từ thu chi, Đề nghị tạm ứng / thanh toán | Cung cấp nhật ký lập, duyệt, trả lại, mở lại, hủy; nơi người dùng chọn nguyên nhân khi đề nghị mở lại, hủy |
| Hồ sơ nhân sự, Duyệt khai báo, Quản lý hợp đồng, Nghỉ phép | Cung cấp lượt duyệt, từ chối và đính chính hợp đồng đã ký |
| Xuất hóa đơn & thu tiền | Cung cấp các lần xuất hóa đơn khi chưa đủ hàng phải bổ sung, điều chỉnh, gia hạn |
| Phần mềm kế toán | Cung cấp các lần bỏ ghi sổ, hủy sau ghi sổ, bút toán điều chỉnh |
| Nhiệm vụ tháng, Giao việc | Cung cấp điểm nhiệm vụ tháng đã chốt và việc được giao đúng hạn |
| Theo dõi luồng duyệt | Cung cấp số hồ sơ mỗi người đang giữ và giữ quá hạn |
| Tài khoản & phân quyền | Cung cấp vai trò, công ty phụ trách và thiết bị đăng nhập |
