#!/usr/bin/env bash
# Usage: run.sh <securedrop-client tree> <securedrop-workstation tree>
# Runs the checks for the journalist reply database, the onion service
# configuration and the MIME handling files, and exits non-zero if one fails.
set -euo pipefail
CLIENT="$(cd "$1" && pwd)"
WORKSTATION="$(cd "$2" && pwd)"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
command -v bun >/dev/null || { echo "FAIL: bun is required to run the TypeScript checks"; exit 2; }

status=0
bun run "$HERE/check_reply_delete.ts" "$CLIENT" || status=1
python3 "$HERE/check_config.py" "$CLIENT" "$WORKSTATION" || status=1
exit $status
