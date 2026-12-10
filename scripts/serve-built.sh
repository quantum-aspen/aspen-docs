#!/usr/bin/env bash
# Serve the built site (site/) through `wrangler dev`, as Cloudflare serves it,
# at http://127.0.0.1:<DOCS_PORT, default 8787>/.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=scripts/lib/supervise.sh
source scripts/lib/supervise.sh

supervise pnpm exec wrangler dev --ip 127.0.0.1 --port "${DOCS_PORT:-8787}" \
  --show-interactive-dev-session=false
