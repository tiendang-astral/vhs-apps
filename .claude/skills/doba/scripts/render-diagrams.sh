#!/usr/bin/env bash
# Render swimlane PlantUML trong tài liệu nghiệp vụ ra <thư-mục-tài-liệu>/diagrams/<CODE>.png
# Dùng: render-diagrams.sh <file.md>...   (không truyền file = render mọi .md trong repo có @startuml)
set -euo pipefail
command -v plantuml >/dev/null || { echo "Chưa cài PlantUML: brew install plantuml" >&2; exit 1; }

if [ $# -eq 0 ]; then
  root="$(git rev-parse --show-toplevel)"
  files=()
  while IFS= read -r f; do files+=("$f"); done < <(grep -rl --include='*.md' --exclude-dir=.git --exclude-dir=.claude --exclude-dir=node_modules '@startuml' "$root" || true)
  [ ${#files[@]} -eq 0 ] && { echo "Chưa có tài liệu nào chứa @startuml"; exit 0; }
  set -- "${files[@]}"
fi

for f in "$@"; do
  plantuml -tpng -charset UTF-8 -o diagrams "$f"
  echo "OK $f → $(dirname "$f")/diagrams/"
done
