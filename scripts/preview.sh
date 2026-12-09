#!/usr/bin/env bash
# Upload the built site (site/) as a Cloudflare Workers Preview, or delete one.
#   scripts/preview.sh create <name>   prints the Preview's address on stdout
#   scripts/preview.sh delete <name>
# Needs CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID in the environment.
set -euo pipefail
cd "$(dirname "$0")/.."

create() {
  local name="$1" output
  [[ -d site ]] || { echo "error: no site/ folder; run \`mise run build\` first" >&2; exit 1; }
  output="$(pnpm exec wrangler preview --name "$name" --json)"
  printf '%s\n' "$output" >&2
  printf '%s' "$output" | jq -er '.preview.urls[0]'
}

delete() {
  pnpm exec wrangler preview delete --name "$1" --skip-confirmation
}

case "${1:-}" in
  create) create "$2" ;;
  delete) delete "$2" ;;
  *) echo "usage: $0 create|delete <name>" >&2; exit 2 ;;
esac
