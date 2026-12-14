#!/bin/sh
# Chạy hub + các app trên máy này. Tắt hết: ./scripts/down.sh
# Chỉ deploy 1 app: ./scripts/deploy.sh <tên thư mục app> (CI dùng cách này).
# Mỗi app dùng env/<app>/.env (vd env/hub/.env, env/Timori-Quan-tri-tai-chinh/.env).
set -e
cd "$(dirname "$0")/.."
# Chạy trong vhs-app → hiện nút nổi về hub (dùng riêng src Timori thì mặc định ẩn)
export SHOW_HUB_BUTTON=true
# Mạng Docker chung để Quản trị tài chính ↔ Kế toán gọi nhau (http://qttc:8000, http://ketoan:8770)
docker network inspect timori >/dev/null 2>&1 || docker network create timori

# Kế toán trước, Quản trị tài chính sau (yêu cầu của Timori: QTTC đọc dữ liệu mới từ kế toán)
APPS="Timori-ke-toan-app Timori-Quan-tri-tai-chinh vhs-task hub"
if [ -n "$1" ] && [ "$1" != down ]; then
  case " $APPS " in *" $1 "*) APPS=$1 ;; *) echo "Không có app $1 (chọn: $APPS)"; exit 1 ;; esac
fi
for d in $APPS; do
  echo "== $d"
  if [ "$1" = down ]; then
    (cd "$d" && docker compose --env-file "../env/$d/.env" down)
    continue
  fi

  [ -f "env/$d/.env" ] || { echo "Thiếu env/$d/.env"; exit 1; }

  # Quản trị tài chính: lần đầu chép dữ liệu FINANCE cũ (vhs-soquy) sang, đã có dữ liệu thì tự bỏ qua
  [ -x "$d/scripts/migrate-from-soquy.sh" ] && ENV_FILE="../env/$d/.env" "$d/scripts/migrate-from-soquy.sh"

  # --force-recreate cho hub để sinh lại apps.txt từ .env
  (cd "$d" && ENV_FILE="../env/$d/.env" docker compose --env-file "../env/$d/.env" up -d --build $([ "$d" = hub ] && echo --force-recreate))
done
# Chỉ hiện container chạy từ các thư mục của project này
docker ps --format '{{.Label "com.docker.compose.project.working_dir"}}\t{{.Names}}\t{{.Ports}}\t{{.Status}}' \
  | grep "^$PWD/" | cut -f2- || echo "(không có container nào đang chạy)"

# Commit đang chạy sau deploy
[ "$1" = down ] || {
  printf '\n%-28s %s\n' "Src" "Commit"
  for s in .:hub Timori-Quan-tri-tai-chinh:Timori-Quan-tri-tai-chinh Timori-ke-toan-app:Timori-ke-toan-app; do
    printf '%-28s %s\n' "${s#*:}" "$(TZ=Asia/Ho_Chi_Minh git -c safe.directory="*" -C "${s%%:*}" log -1 --format='%h %cd' --date=format-local:'%d/%m %H:%M' 2>/dev/null || echo '?')"
  done
}
