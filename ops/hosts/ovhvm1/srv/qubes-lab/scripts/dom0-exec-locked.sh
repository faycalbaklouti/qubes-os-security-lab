#!/bin/bash
set -euo pipefail
CMD="${1:?command required}"
TIMEOUT="${2:-60}"
exec flock -w "$((TIMEOUT + 30))" /srv/qubes-lab/vm/hvc1.lock \
  python3 /srv/qubes-lab/scripts/dom0-exec.py "$CMD" "$TIMEOUT"
