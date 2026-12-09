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
trap 'exit 130' INT TERM

config=zensical.toml
if [[ -n "${DOCS_LIBRARY:-}" ]]; then
  config=zensical.with-library.toml
  trap 'rm -f "$config"' EXIT
  uv run --locked python scripts/site_config.py with-library "$DOCS_LIBRARY" "$config"
fi

port_is_taken() {
  (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null
}

# Zensical 0.1.6 exits with "Address already in use" on the first rebuild
# after a Python source file changes, so serve is restarted until Ctrl-C.
# Remove the loop once a Zensical release fixes it.
serve() {
  local port="${DOCS_PORT:-8000}" status
  while true; do
    if port_is_taken "$port"; then
      echo "error: port $port is in use; set DOCS_PORT to use another" >&2
      return 1
    fi
    uv run --locked zensical serve --dev-addr "localhost:$port" --config-file "$config" && return 0
    status=$?
    echo "zensical serve stopped (exit $status); restarting it" >&2
    sleep 1
  done
}

if [[ "${1:-}" == serve ]]; then
  serve
else
  uv run --locked zensical "$@" --config-file "$config"
fi
