#!/usr/bin/env bash
# Serve the site with a local library checkout in place of its pinned release.
#   scripts/dev-with.sh <path to the library checkout>
# The other libraries' submodules are fetched first, because a library's pages
# can link to theirs. DOCS_PORT sets the port (default 8000).
set -euo pipefail

library_dir="$(realpath "${1:?usage: $0 <path to a library checkout>}")"
[[ -d "$library_dir/src" ]] || { echo "error: $library_dir has no src/ folder" >&2; exit 1; }

cd "$(dirname "$0")/.."

# The submodule URLs are relative (../<repository>), so git resolves them
# against this checkout's origin. When that origin is a local folder (a test
# clone), the submodules are local folders too, which git refuses to clone
# unless file transport is allowed for this one command.
origin="$(git remote get-url origin 2>/dev/null || true)"
allow_local=()
if [[ -z "$origin" || "$origin" == /* || "$origin" == file://* ]]; then
  allow_local=(-c protocol.file.allow=always)
fi
git "${allow_local[@]}" submodule update --init --quiet

DOCS_LIBRARY="$library_dir" exec scripts/zensical.sh serve
