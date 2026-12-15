#!/bin/bash
# EXP-U27-ver: remove this lane's work directory on a lab host after everything was copied to the lane dir on aws
set -u
D=/srv/qubes-lab/runs/EXP-U27-ver
echo "== $(date -u +%FT%TZ) $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
n=$(pgrep -f "$D/" | wc -l); echo "processes using $D: $n"
[ "$n" != 0 ] && { pgrep -af "$D/" | cut -c1-120; echo "not removing"; exit 1; }
ls -d /srv/e2e/u27v /srv/e2e/u27w 2>/dev/null && { echo "a lab of this lane still exists, not removing"; exit 1; }
[ -d "$D" ] && rm -rf "$D" && echo "removed $D"
ls -d "$D" 2>&1 | cut -c1-80
