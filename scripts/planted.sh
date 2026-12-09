#!/usr/bin/env bash
# Plant one known error in the site, run `mise run check`, and report whether
# the check caught it. Every plant must fail the check. The working tree,
# including the library submodule, is restored afterwards.
#   scripts/planted.sh <name>   one plant
#   scripts/planted.sh all      every plant; exits non-zero if any passed
#   scripts/planted.sh list     the plant names
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"
HELLO_WORLD='libs/python/example-hello-world/src/hello_world'

site_url() {
  uv run --locked python scripts/site_config.py site-url
}

# Each plant: file | exact old text | new text (\n is a newline).
# shellcheck disable=SC2016  # the backticks are Markdown, not commands
declare -A PLANTS=(
  [relative-link]='docs/getting-started.md|(guides/greet-formally.md)|(guides/greet-formaly.md)'
  [anchor]='docs/guides/greet-formally.md|first-greeting.md#print-the-greeting|first-greeting.md#print-a-greeting'
  [object-reference]='docs/getting-started.md|[`greet`][hello_world.greet]|[`greet`][hello_world.gret]'
  [missing-image]='docs/guides/index.md|# Guides|# Guides\n\n![A greeting](../assets/greeting.png)'
  [url-link]="docs/guides/index.md|# Guides|# Guides\n\nSee [the tutorial]($(site_url)tutorials/first-greetng/)."
  [library-rename]="$HELLO_WORLD/formal.py|def greet_formally(|def greet_politely("
)
PLANT_NAMES=(relative-link anchor object-reference missing-image url-link library-rename)

replace_once() {
  local path="$1" old="$2" new="$3"
  OLD="$old" NEW="$new" python3 -I -c '
import os, sys
path = sys.argv[1]
text = open(path).read()
if os.environ["OLD"] not in text:
    sys.exit(f"plant text not found in {path}")
open(path, "w").write(text.replace(os.environ["OLD"], os.environ["NEW"], 1))
' "$path"
}

# Prints "caught" or "MISSED", and the check's last lines.
run_plant() {
  local name="$1" plant file old new log
  plant="${PLANTS[$name]:?unknown plant: $name (see: $0 list)}"
  IFS='|' read -r file old new <<<"$plant"
  cp "$file" "$file.planted-orig"
  trap 'mv "'"$file"'.planted-orig" "'"$file"'"' EXIT
  replace_once "$file" "$old" "$(printf '%b' "$new")"
  log="$(mise run check 2>&1)" && status=passed || status=failed
  mv "$file.planted-orig" "$file"
  trap - EXIT
  if [[ $status == failed ]]; then
    echo "caught  $name ($file)"
  else
    echo "MISSED  $name ($file)"
  fi
  rg -i 'error|warning|abort|\[ERROR\]|✗|🚫' <<<"$log" | rg -v '^\s*$' | tail -4 | sed 's/^/        /' || true
  [[ $status == failed ]]
}

case "${1:-}" in
  list) printf '%s\n' "${PLANT_NAMES[@]}" ;;
  all)
    missed=0
    for name in "${PLANT_NAMES[@]}"; do run_plant "$name" || missed=$((missed + 1)); done
    git -C "$REPO_ROOT" status --short --ignore-submodules=none
    exit "$missed"
    ;;
  "") echo "usage: $0 <name>|all|list" >&2; exit 2 ;;
  *) run_plant "$1" ;;
esac
