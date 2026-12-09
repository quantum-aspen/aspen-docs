#!/usr/bin/env bash
# Run Zensical on this site: `scripts/zensical.sh build --strict`, or `serve`.
#
# With DOCS_LIBRARY set to a library checkout, that checkout takes the place of
# the library's pinned submodule for this run only, or is added if the site
# does not have the library yet. The run reads a temporary copy of
# zensical.toml, which is deleted when it stops, so the working tree is left as
# it was.
set -euo pipefail
cd "$(dirname "$0")/.."

config=zensical.toml
if [[ -n "${DOCS_LIBRARY:-}" ]]; then
  config=zensical.with-library.toml
  trap 'rm -f "$config"' EXIT
  trap 'exit 130' INT TERM
  uv run --locked python scripts/site_config.py with-library "$DOCS_LIBRARY" "$config"
fi

uv run --locked zensical "$@" --config-file "$config"
