#!/usr/bin/env bash
# Upload the built site (site/) as a Cloudflare Workers Preview, or delete one.
#   scripts/preview.sh create <name>   prints the Preview's address
#   scripts/preview.sh delete <name>
# Needs CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID in the environment.
# In GitHub Actions, create also writes the address to the step's outputs as
# `url`, because mise may prefix the task's printed lines.
set -euo pipefail
cd "$(dirname "$0")/.."

create() {
  local name="$1" output url
  [[ -d site ]] || { echo "error: no site/ folder; run \`mise run build\` first" >&2; exit 1; }
  # With --json, wrangler reports errors on standard output too, so print what
  # it said before stopping; otherwise a failure leaves no message in the log.
  if ! output="$(pnpm exec wrangler preview --name "$name" --json)"; then
    printf '%s\n' "$output" >&2
    exit 1
  fi
  printf '%s\n' "$output" >&2
  # wrangler prints its asset upload progress before the JSON, so read from
  # the first line that opens the JSON object.
  url="$(printf '%s\n' "$output" | sed -n '/^{/,$p' | jq -er '.preview.urls[0]')"
  echo "$url"
  if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    echo "url=$url" >>"$GITHUB_OUTPUT"
  fi
}

delete() {
  local name="$1" output
  if output="$(pnpm exec wrangler preview delete --name "$name" --skip-confirmation 2>&1)"; then
    printf '%s\n' "$output"
  elif grep -q 'code: 10025' <<<"$output"; then
    # 10025 is "Preview not found": the pull request never got a Preview, for
    # example because its build failed. There is nothing to delete.
    echo "No Preview named $name, so there is nothing to delete."
  else
    printf '%s\n' "$output" >&2
    exit 1
  fi
}

case "${1:-}" in
  create) create "$2" ;;
  delete) delete "$2" ;;
  *) echo "usage: $0 create|delete <name>" >&2; exit 2 ;;
esac
