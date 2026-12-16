#!/usr/bin/env bash
# CI gọi trên VPS sau khi rsync code mới vào thư mục tạm:
#   ./scripts/ci-deploy.sh <Timori-ke-toan-app|Timori-Quan-tri-tai-chinh> <thư mục code mới>
# check volume → sao lưu → chép code → deploy → health check; lỗi thì tự quay về code cũ (KHÔNG đụng dữ liệu).
# Phần sau dòng ::TELEGRAM:: là nội dung tin nhắn để CI gửi.
set -uo pipefail
cd "$(dirname "$0")/.."
APP=${1:-} NEW=${2:-}
case $APP in
  Timori-ke-toan-app)        TEN='kế toán'; DEF_PORT=10085; HEALTH=/api/bootstrap ;;
  Timori-Quan-tri-tai-chinh) TEN='QTTC';    DEF_PORT=10080; HEALTH=/api/health ;;
  *) echo "App không hợp lệ: $APP"; exit 2 ;;
esac
E=env/$APP/.env
PREV=$(dirname "$PWD")/ci/prev/$APP
LOG=$(mktemp); trap 'rm -f "$LOG"' EXIT

run() { "$@" 2>&1 | tee -a "$LOG"; }
copy() { rsync -a --checksum --delete --exclude /data/ --exclude /.env "$1/" "$2/"; }
commit() { git -c safe.directory="*" -C "$1" log -1 --format='%h %s' 2>/dev/null || echo '?'; }
# Tên project/volume/network khai trong compose. Đổi tên volume = app chạy với dữ liệu trống.
names() { cat "$1"/compose.yaml "$1"/docker-compose.yml 2>/dev/null | sed -n 's/^ *name: *\([^ #]*\).*/\1/p' | sort; }
# Bảng "Src / Commit" do scripts/deploy.sh in ra (lấy bảng cuối), viết lại cho dễ đọc trên điện thoại: tên repo, dòng dưới là giờ + mã commit
bang() {
  awk '/^Src +Commit$/{n=3;t="";next} n>0{
    t = t (t=="" ? "" : "\n") "▸ " $1 "\nUpdate: " ($3=="" ? "?" : $3 " " $4 " · " $2) "\n"; n--} END{printf "%s",t}' "$LOG"
}
tin() { echo '::TELEGRAM::'; printf '%s\n' "$@"; }

health() {
  local port
  port=$(grep '^APP_PORT=' "$E" | cut -d= -f2); port=${port:-$DEF_PORT}
  for _ in $(seq 1 45); do
    curl -fsS -m 5 -o /dev/null "http://127.0.0.1:$port$HEALTH" 2>/dev/null && return 0
    sleep 2
  done
  # deploy.sh không báo lỗi khi app không lên → tự kiểm tra, kèm log container để thấy nguyên nhân
  (cd "$APP" && ENV_FILE="../$E" docker compose --env-file "../$E" logs --no-color --tail 20)
  echo "Health check thất bại: http://127.0.0.1:$port$HEALTH"
  return 1
}

# Lỗi trước khi đụng vào code đang chạy
dung() {
  tin "❌ Deploy $TEN thất bại: $1 (prod giữ nguyên)" "$(commit "$NEW")" "---" "$(tail -n 20 "$LOG")"
  exit 1
}

# 2 repo có thể deploy cùng lúc
exec 9>/tmp/ci-deploy.lock
flock -w 900 9 || dung "chờ khoá deploy quá 15 phút"

[ -f "$E" ] || { run echo "Thiếu $E"; dung "thiếu env"; }
if [ "$(names "$APP")" != "$(names "$NEW")" ]; then
  run diff <(names "$APP") <(names "$NEW")
  dung "tên project/volume/network trong compose đã đổi, hãy deploy tay"
fi

# Sao lưu cần cả 2 app đang chạy. App đang sập thì vẫn cho deploy bản sửa, chỉ cảnh báo.
CANHBAO=
if [ "$(docker inspect -f '{{.State.Running}}' timori_qttc_db timori_ketoan_app 2>/dev/null | grep -c true)" = 2 ]; then
  run ./scripts/auto-backup-timori.sh || dung "sao lưu"
else
  CANHBAO='⚠ Bỏ qua sao lưu vì có app không chạy'
  run echo "$CANHBAO"
fi

mkdir -p "$PREV" && run copy "$APP" "$PREV" || dung "giữ lại code đang chạy"
CU=$(commit "$PREV")

BUOC='chép code'
if run copy "$NEW" "$APP" && BUOC=deploy && run ./scripts/deploy.sh "$APP" && BUOC='health check' && run health; then
  tin "✅ Deploy $TEN thành công" "$(commit "$APP")" $CANHBAO "" "$(bang)"
  exit 0
fi

LOI=$(tail -n 20 "$LOG")
MOI=$(commit "$NEW")
if run copy "$PREV" "$APP" && run ./scripts/deploy.sh "$APP" && run health; then
  tin "❌ Deploy $TEN thất bại: $BUOC" "Commit lỗi:" "$MOI" "✅ Đã rollback về:" "$CU" "$CANHBAO" "$(bang)" "---" "$LOI"
else
  tin "🚨 Deploy $TEN thất bại ($BUOC), rollback cũng thất bại" "App có thể đang DOWN, cần vào VPS kiểm tra" "Commit lỗi:" "$MOI" "Bản cũ:" "$CU" "---" "$LOI"
fi
exit 1
