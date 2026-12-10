#!/usr/bin/env bash
# Run Zensical on this site: `scripts/zensical.sh build --strict`, or `serve`.
#
# With DOCS_LIBRARY set to a library checkout, that checkout takes the place of
# the library's pinned submodule for this run only, or is added if the site
# does not have the library yet. The run reads a temporary copy of
# zensical.toml, which is deleted when it stops, so the working tree is left as
# it was. `serve` listens on localhost, port DOCS_PORT (default 8000).
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=scripts/lib/supervise.sh
source scripts/lib/supervise.sh

config=zensical.toml
if [[ -n "${DOCS_LIBRARY:-}" ]]; then
  config=zensical.with-library.toml
  trap 'rm -f "$config"' EXIT
  uv run --locked python scripts/site_config.py with-library "$DOCS_LIBRARY" "$config"
fi

port_is_taken() {
  (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null
}

serve() {
  local port="${DOCS_PORT:-8000}"
  if port_is_taken "$port"; then
    echo "error: port $port is in use; set DOCS_PORT to use another" >&2
    return 1
  fi
  # Zensical 0.1.6 exits with status 1 ("Address already in use") on the
  # first rebuild after a Python source file changes, so it is restarted.
  # Remove SUPERVISE_RESTART_ON once a Zensical release fixes it.
  SUPERVISE_RESTART_ON=1 supervise \
    uv run --locked zensical serve --dev-addr "localhost:$port" --config-file "$config"
}

if [[ "${1:-}" == serve ]]; then
  serve
else
  uv run --locked zensical "$@" --config-file "$config"
fi
