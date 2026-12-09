#!/usr/bin/env bash
# Serve the site with a local library checkout in place of its pinned release.
#   scripts/dev-with.sh <path to the library checkout>
# The other libraries' submodules are fetched first, because a library's pages
# can link to theirs.
set -euo pipefail

library_dir="$(realpath "${1:?usage: $0 <path to a library checkout>}")"
[[ -d "$library_dir/src" ]] || { echo "error: $library_dir has no src/ folder" >&2; exit 1; }

cd "$(dirname "$0")/.."
git submodule update --init --quiet
DOCS_LIBRARY="$library_dir" exec scripts/zensical.sh serve
