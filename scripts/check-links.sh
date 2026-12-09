#!/usr/bin/env bash
# Check every link, #anchor and image in the built site (site/) with lychee.
#
# Links that start with / resolve against site/, because the site is served at
# the root of its address. Full URLs into the site's own address (site_url in
# zensical.toml) are checked against site/ too, instead of being skipped.
# Links to other sites are skipped (--offline).
set -euo pipefail
cd "$(dirname "$0")/.."

site_dir="$PWD/site"
[[ -d "$site_dir" ]] || { echo "error: no site/ folder; run \`mise run build\` first" >&2; exit 1; }
site_url="$(uv run --locked python scripts/site_config.py site-url)"

lychee \
  --offline \
  --no-progress \
  --root-dir "$site_dir" \
  --include-fragments \
  --index-files index.html \
  --remap "$site_url file://$site_dir/" \
  "$site_dir/**/*.html"
