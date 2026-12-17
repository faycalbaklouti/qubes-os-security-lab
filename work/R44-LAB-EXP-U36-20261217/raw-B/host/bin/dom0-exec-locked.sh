#!/bin/bash
set -euo pipefail
LAB="${1:?lab required}"
CMD="${2:?command required}"
TIMEOUT="${3:-60}"
exec flock -w "$((TIMEOUT + 30))" "/srv/e2e/$LAB/vm/hvc1.lock" python3 /srv/e2e/u36v/bin/dom0-exec.py "$LAB" "$CMD" "$TIMEOUT"
