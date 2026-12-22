# RUNBOOK — vhs-app

| Thư mục | App | Cổng prod | Cổng dev |
|---|---|---|---|
| `hub/` | Trang tổng | 10079 | 10079 |
| `Timori-Quan-tri-tai-chinh/` | FINANCE (Quản trị tài chính) | 10080 | 10082 |
| `Timori-Quan-tri-tai-chinh/` (bản test, mục 9) | FINANCE bản test | 11080 | — |
| `Timori-ke-toan-app/` | Kế toán | 10085 | 10086 |
| `vhs-task/` | Daily Work tasks (erp.erpunicore.vn) | 10083 | 10083 |

---

## 1. Chạy tất cả (hub + Timori + vhs-task)

Chạy từ thư mục gốc repo.

### Dev
Cần có: `env/hub/.env.dev`, `env/Timori-Quan-tri-tai-chinh/.env.dev`, `env/Timori-ke-toan-app/.env.dev`, `env/vhs-task/.env.dev`.
1. `./scripts/up.sh`
2. Mở http://localhost:10079
3. Tắt: `./scripts/down.sh`

### Prod
Cần có: `env/hub/.env`, `env/Timori-Quan-tri-tai-chinh/.env`, `env/Timori-ke-toan-app/.env`, `env/vhs-task/.env`.
1. `./scripts/deploy.sh`
2. Tắt: `./scripts/down.sh`, hoặc `./scripts/deploy.sh down`

Thiếu file env nào thì script dừng và báo tên file đó. Lệnh tắt không xoá dữ liệu.

Tất cả file env nằm trong thư mục `env/<app>/` ở gốc repo (đã gitignore). Chạy `docker compose` tay trong thư mục app thì luôn thêm `--env-file ../env/<app>/.env` (hoặc `.env.dev`).

---

## 2. Hub

### Chạy trên máy
- Prod: `cd hub && docker compose --env-file ../env/hub/.env up -d --force-recreate`
- Dev: `cd hub && ENV_FILE=../env/hub/.env.dev docker compose --env-file ../env/hub/.env.dev up -d --force-recreate`

Muốn thêm hoặc sửa link app: sửa dòng `APP_<số>=Tên|URL|icon` trong file env, rồi chạy lại lệnh trên.

### Đẩy lên VPS
Cần: SSH được vào `root@45.117.169.133`.
1. `./hub/scripts/deploy.sh`
2. Tắt: `./hub/scripts/down.sh`

Nếu đích là máy hoặc thư mục khác: `HOST=root@x.x.x.x DIR=/root/abc ./hub/scripts/deploy.sh`

---

## 3. Timori: Quản trị tài chính (FINANCE) + Kế toán

Hai repo riêng (đã gitignore trong monorepo), clone vào đúng thư mục:
`git clone git@github.com:vneb-vn/Timori-Quan-tri-tai-chinh.git` và `git clone git@github.com:vneb-vn/Timori-ke-toan-app.git` ở gốc repo.

Hai stack gọi nhau qua mạng Docker chung `timori` (script tự tạo): `http://qttc:8000` ↔ `http://ketoan:8770`. `INTEGRATION_KEY` (QTTC) phải bằng `FIN_KEY` (kế toán).

1. `./Timori-ke-toan-app/scripts/deploy.sh` — **luôn cài kế toán trước**, Quản trị tài chính sau (yêu cầu của Timori).
2. `./Timori-Quan-tri-tai-chinh/scripts/deploy.sh`. **Lần đầu** script tự chép dữ liệu FINANCE cũ từ volume `so_quy_app_pgdata` (vhs-soquy) sang `timori_qttc_pgdata`; CSDL đích đã có dữ liệu thì bỏ qua. Volume cũ giữ nguyên để rollback.
3. Kiểm tra: `curl localhost:10080/api/health` → `{"status":"ok"}`.
4. Tắt: `scripts/down.sh` trong từng thư mục.
5. Tài khoản dùng chung 2 app: `./scripts/setup-timori.sh [user] [mật khẩu] [họ tên] [vai trò]` (mặc định `chairman` / `123456`, vai trò Chủ tịch). Ghi thẳng vào CSDL, không cần mật khẩu admin; tài khoản đã có thì đặt lại mật khẩu.

- Máy chủ phải ra được Internet tới `hoadondientu.gdt.gov.vn:443` (kế toán quét hóa đơn cổng thuế, từ bản 0.20). Kiểm tra: mục 6 bước 5.
- Kế toán chỉ mở `127.0.0.1:10085`; Nginx domain trỏ vào đó và `APP_ORIGIN` trong `env/Timori-ke-toan-app/.env` phải khớp domain.
- Cổng 10080 bị trình duyệt chặn (ERR_UNSAFE_PORT): truy cập qua domain hoặc cổng dev 10082.
- vhs-soquy đã ngừng dùng, chỉ còn là nguồn dữ liệu cho lần migrate đầu.

---

## 4. vhs-task (Daily Work tasks)

Web (cổng 10083) chuyển `/api`, `/uploads`, `/notificationHub` sang API, nên chỉ cần 1 domain. Cổng API 10084 chỉ mở trên 127.0.0.1.

1. `cd vhs-task && cp .env.example ../env/vhs-task/.env`
2. Trong `env/vhs-task/.env`, điền `DB_CONNECTION`, `JWT_SECRET`, lấy từ `backend/VNEB/appsettings.Local.json`. Các biến còn lại đã điền sẵn cho prod: `API_URL` và `FRONTEND_URL` là `https://erp.erpunicore.vn`, `HUB_URL` là `https://apps.erpunicore.vn`.
3. Prod: `./scripts/deploy.sh`. Dev: `docker compose --env-file ../env/vhs-task/.env.dev up -d --build`. Trong `env/vhs-task/.env.dev` thì `API_URL` là `http://localhost:10083`, `HUB_URL` là `http://localhost:10079`.
4. Tắt: `./scripts/down.sh`

- Nếu đặt sau reverse proxy (domain `erp.erpunicore.vn` trỏ về cổng 10083): proxy phải có `client_max_body_size 20m` và hỗ trợ WebSocket, vì SignalR cần WebSocket.
- Nếu đổi `JWT_SECRET` khác khoá đang dùng: mọi người bị đăng xuất.
- Nếu đổi `API_URL`: phải build lại web.
- Nếu đổi `HUB_URL`: chỉ cần chạy lại `docker compose up -d`, không phải build. Để trống `HUB_URL` thì nút về hub bị ẩn.
- Compose này không tạo DB, nên `DB_CONNECTION` phải trỏ tới SQL Server có sẵn `ManagementDB`.

---

## 5. Sao lưu & chuyển VPS

| Script | Dùng khi |
|---|---|
| `scripts/auto-backup-timori.sh` | Sao lưu DB 2 app Timori mỗi đêm (cron), không dừng app |
| `scripts/restore-timori.sh` | Thử khôi phục mỗi tháng, hoặc khôi phục khi mất dữ liệu |
| `scripts/backup.sh` / `restore.sh` | Chỉ khi chuyển sang VPS mới |

### Sao lưu hằng đêm — cài một lần

```sh
apt install -y gnupg rclone
openssl rand -base64 32 > /root/.timori-sao-luu-pass && chmod 600 /root/.timori-sao-luu-pass   # giao Chủ tịch giữ
printf 'BACKUP_PASS_FILE=/root/.timori-sao-luu-pass\nKEEP_DAYS=30\nRCLONE_REMOTE=\n' > /etc/timori.conf && chmod 600 /etc/timori.conf
./scripts/auto-backup-timori.sh                                  # chạy thử
echo '0 1 * * * root /root/apps/vhs-apps/scripts/auto-backup-timori.sh >> /var/log/timori-sao-luu.log 2>&1' > /etc/cron.d/timori-sao-luu
```

Bản sao lưu nằm ở `/root/apps/sao-luu/`. Chép thêm lên Google Drive: cấu hình `rclone config` (remote `gdrive`), đặt `RCLONE_REMOTE=gdrive:TIMORI-sao-luu`.

### Kiểm tra & khôi phục

- Hằng ngày: `tail -3 /root/apps/sao-luu/trang-thai.txt` → phải có `OK`.
- Mỗi tháng: `./scripts/restore-timori.sh --kiem-tra /root/apps/sao-luu/<thư mục>` (không đụng dữ liệu đang chạy).
- Mất dữ liệu: `./scripts/restore-timori.sh /root/apps/sao-luu/<thư mục>` → gõ `KHOI PHUC`. Script tự sao lưu hiện trạng trước khi thay.

### Chuyển VPS

1. VPS cũ: `./scripts/backup.sh` (nén 3 volume + `env/` thành `migrate-<thời gian>.tar.gz`).
2. `scp migrate-….tar.gz` sang VPS mới.
3. VPS mới: clone repo + 2 repo Timori (mục 3), cài Docker, `./scripts/restore.sh migrate-….tar.gz`, rồi `./scripts/deploy.sh`.
4. Mở allowlist IP mới ở máy SQL Server cho vhs-task; đổi DNS, xin lại SSL.

---

## 6. Deploy bản mới lên VPS

Chạy ở gốc repo trên máy local. Trước đó: push vhs-app, `git pull` 2 repo Timori.

```sh
VPS=root@103.176.179.125; D=/root/apps/vhs-apps

# 1. Gửi env (ghi đè bản trên VPS)
rsync -az env/ $VPS:$D/env/ && ssh $VPS "chmod -R go-rwx $D/env"

# 2. Cập nhật vhs-app
ssh $VPS "cd $D && git pull"

# 3. Gửi code 2 app Timori
rsync -az --delete --exclude data/ --exclude __pycache__/ --exclude node_modules/ \
  Timori-Quan-tri-tai-chinh Timori-ke-toan-app $VPS:$D/

# 4. Sao lưu rồi deploy
ssh $VPS "cd $D && ./scripts/auto-backup-timori.sh && ./scripts/deploy.sh"

# 5. Kiểm tra → {"status":"ok"} và {"needsSetup":false,...}
ssh $VPS "curl -s localhost:10080/api/health; echo; curl -s localhost:10085/api/bootstrap"
# Kế toán ra được cổng thuế → 200
ssh $VPS "docker exec timori_ketoan_app node -e \"fetch('https://hoadondientu.gdt.gov.vn/api/captcha',{headers:{'User-Agent':'Mozilla/5.0'}}).then(r=>console.log(r.status)).catch(e=>console.log('LOI',e.cause?.code||e.message))\""
```

- Chỉ cập nhật Timori: ở bước 4 thay `./scripts/deploy.sh` bằng `./Timori-ke-toan-app/scripts/deploy.sh && ./Timori-Quan-tri-tai-chinh/scripts/deploy.sh`.
- Chưa cài sao lưu (mục 5): bỏ `./scripts/auto-backup-timori.sh &&`.

---

## 7. Bản mới bị lỗi → quay về bản cũ

Chạy trên VPS, tại `/root/apps/vhs-apps`.

```sh
# 1. Lấy commit cũ từ bản sao lưu ở bước 4 mục 6
B=/root/apps/sao-luu/$(ls -t /root/apps/sao-luu | grep ^20 | head -1); cat $B/thong-tin.txt

# 2. Code về bản cũ, deploy lại (dữ liệu giữ nguyên)
git -c safe.directory="*" -C Timori-Quan-tri-tai-chinh checkout -f <qttc_code>
git -c safe.directory="*" -C Timori-ke-toan-app checkout -f <ketoan_code>
./Timori-ke-toan-app/scripts/deploy.sh && ./Timori-Quan-tri-tai-chinh/scripts/deploy.sh

# 3. Chỉ khi dữ liệu hỏng: khôi phục dữ liệu (mất nhập liệu từ lúc deploy)
./scripts/restore-timori.sh $B
```

- Bước 1 lấy bản mới nhất; nếu cron đêm đã chạy sau deploy thì chọn bản ngay trước giờ deploy.
- Thường chỉ cần bước 2: bản mới chỉ thêm bảng/cột, code cũ vẫn chạy.
- Deploy lần sau (mục 6) tự ghi đè về bản mới nhất.

---

## 8. CI/CD 2 app Timori (GitHub Actions)

Push `main` (hoặc bấm **Actions → deploy → Run workflow**) ở repo app nào thì chỉ app đó được test rồi deploy. File: `.github/workflows/deploy.yml` trong từng repo, [scripts/ci-deploy.sh](scripts/ci-deploy.sh) trên VPS.

```
test ─fail→ Telegram ❌, dừng
  │ pass
rsync code → /root/apps/ci/new/<app> → ci-deploy.sh:
  check tên volume → sao lưu DB → giữ code cũ → chép code mới → deploy → health check
                                                        lỗi ở 3 bước cuối → rollback code
→ Telegram ✅ / ❌ / 🚨
```

### Cài một lần

1. VPS: `cd /root/apps/vhs-apps && git pull` (cần có `scripts/ci-deploy.sh`).
2. Máy local, tạo key riêng cho CI:
   ```sh
   ssh-keygen -t ed25519 -f ~/.ssh/timori_ci -N "" -C timori-ci
   ssh-copy-id -i ~/.ssh/timori_ci.pub root@<IP>
   ssh-keyscan <IP>      # dán kết quả vào VPS_KNOWN_HOSTS
   ```
3. Khai ở **cả 2 repo**, Settings → Secrets and variables → Actions:

| Tên | Loại | Giá trị |
|---|---|---|
| `VPS_HOST` | variable | IP VPS |
| `VPS_USER` | variable | `root` |
| `VPS_KNOWN_HOSTS` | variable | kết quả `ssh-keyscan` |
| `VPS_SSH_KEY` | secret | nội dung file `~/.ssh/timori_ci` |
| `TELEGRAM_BOT_TOKEN` | secret | token từ @BotFather |
| `TELEGRAM_CHAT_ID` | variable | ID nhóm nhận tin (nhớ thêm bot vào nhóm) |

### Lưu ý

- Ai push được `main` của 2 repo là đưa được code lên prod với quyền root trên VPS.
- Env vẫn gửi tay (mục 6 bước 1), sau đó bấm **Run workflow** để áp dụng.
- Biến env mới không được kiểm tra trước: thiếu biến có giá trị mặc định thì app vẫn chạy.
- Đổi tên project/volume/network trong compose → CI dừng, deploy tay theo mục 6.
- Rollback tự động chỉ quay code, không khôi phục dữ liệu. Sau đó phải sửa/revert commit lỗi trên `main`.
- App đang không chạy thì CI bỏ qua sao lưu (tin nhắn có cảnh báo) để vẫn deploy được bản sửa.
- Cần cả 2 app cùng đổi: push kế toán trước, đợi xong rồi push QTTC.
- Deploy tay (mục 6) phải `git pull` 2 repo trước, nếu không sẽ đè bản cũ lên bản CI vừa deploy.
- Sập sau khi deploy xong thì CI không báo.

---

## 9. Bản test QTTC (nhánh `test`)

Tính năng mới lên bản test trước, Chủ tịch duyệt rồi mới gộp vào `main`. Chi tiết: [HUONG-DAN-IT.md mục 11](Timori-Quan-tri-tai-chinh/trien-khai/HUONG-DAN-IT.md).

```
push test → test (như prod) → rsync code → /root/apps/test/Timori-Quan-tri-tai-chinh → scripts/deploy-test.sh → Telegram [BẢN TEST] ✅ / ❌
```

| | Prod | Test |
|---|---|---|
| Code | `/root/apps/vhs-apps/Timori-Quan-tri-tai-chinh` | `/root/apps/test/Timori-Quan-tri-tai-chinh` |
| Env | `/root/apps/vhs-apps/env/Timori-Quan-tri-tai-chinh/.env` | `/root/apps/test/env/Timori-Quan-tri-tai-chinh/.env.test` (script tự sinh) |
| Stack | `timori_qttc` | `timori_qttc_test` (không vào mạng `timori`) |
| Cổng | 10080 | `127.0.0.1:11080` |
| Domain | (domain prod) | `finance-test.erpunicore.vn` (Nginx → 127.0.0.1:11080, = `APP_URL` trong `.env.test`) |

- Dùng chung secrets/variables của mục 8, không cần thêm biến.
- Dữ liệu: `…/scripts/deploy-test.sh lam-moi` (chép DB prod → ẩn danh → mới mở). Chưa chạy thì chưa ai đăng nhập được.
- Không sao lưu, không rollback: bản test dựng lại được từ prod; prod không bị đụng tới.
- Không sync env bản test từ máy local (mục 6 bước 1 chỉ gửi `vhs-apps/env/`).

---

## 10. Deploy tay bản test lên VPS

Bình thường push nhánh `test` là đủ (mục 9). Chỉ deploy tay khi CI lỗi hoặc cần thử code chưa push. Chạy ở gốc repo trên máy local.

```sh
VPS=root@103.176.179.125; T=/root/apps/test; A=Timori-Quan-tri-tai-chinh

# 1. Lấy code nhánh test
git -C $A switch test && git -C $A pull

# 2. Gửi code (KHÔNG gửi env: env bản test do VPS tự sinh ở $T/env/$A/.env.test)
ssh $VPS "mkdir -p $T/$A"
rsync -az --delete --exclude data/ --exclude __pycache__/ --exclude /.env --exclude test.log $A/ $VPS:$T/$A/

# 3. Deploy (lần đầu tự sinh khóa riêng; dữ liệu cũ của bản test giữ nguyên)
ssh $VPS "$T/$A/scripts/deploy-test.sh"

# 4. Lần đầu, hoặc khi cần dữ liệu mới: chép DB prod → ẩn danh → mới mở
ssh $VPS "$T/$A/scripts/deploy-test.sh lam-moi"

# 5. Kiểm tra → {"status":"ok"} và "Dữ liệu ẩn danh lúc: …"
ssh $VPS "curl -s localhost:11080/api/health; echo; $T/$A/scripts/deploy-test.sh trang-thai"
```

- Không cần sao lưu trước như mục 6: bản test không đụng tới prod, `lam-moi` chỉ **đọc** DB prod.
- Bản lỗi → quay về bản cũ: `git -C $A switch --detach <commit cũ>` rồi chạy lại bước 2–3.
- Gỡ bản test: `ssh -t $VPS "$T/$A/scripts/deploy-test.sh xoa"` (gõ `XOA BAN TEST`; xóa cả dữ liệu bản test, prod giữ nguyên).
- Push nhánh `test` sau đó sẽ đè bản deploy tay bằng code trên GitHub.

---

## Lưu ý chung

- `docker compose down -v` sẽ **xoá luôn dữ liệu** (volume). Chỉ dùng khi muốn mất hết dữ liệu.
- Xem log: chạy `docker compose --env-file ../env/<app>/.env logs -f` trong thư mục của app.
