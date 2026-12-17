#!/bin/bash
set -uo pipefail
B=/srv/e2e/xcsver
echo "cleanup host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
if [ -f "$B/vm/qemu.pid" ] && kill -0 "$(cat "$B/vm/qemu.pid")" 2>/dev/null; then
  echo "lab VM still running, refusing to delete" >&2
  exit 1
fi
pgrep -af 'xcsver' | grep -v -E 'cleanup-lab|pgrep' || echo "no xcsver processes"
[ "$(cat /sys/block/nbd7/size 2>/dev/null || echo 0)" = 0 ] || { echo "nbd7 still attached" >&2; exit 1; }
du -sh "$B" 2>/dev/null
rm -rf "$B"
ls -la /srv/e2e/ | grep -c xcsver || true
df -h /srv | tail -1
echo CLEANUP_DONE
