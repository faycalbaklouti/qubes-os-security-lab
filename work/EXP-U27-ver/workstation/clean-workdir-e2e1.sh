#!/bin/bash
# EXP-U27-ver: remove this lane's work directory on e2e1 after the lab is gone and everything was copied to the lane dir on aws
set -u
D=/srv/e2e/runs/EXP-U27-ver
echo "== $(date -u +%FT%TZ) $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
[ -d /srv/e2e/lab-u27v ] && { echo "lab-u27v still exists, not removing the work directory"; exit 1; }
n=$(pgrep -f "$D/" | wc -l); echo "processes using $D: $n"
[ "$n" != 0 ] && { pgrep -af "$D/" | cut -c1-120; echo "not removing"; exit 1; }
[ -d "$D" ] && rm -rf "$D" && echo "removed $D"
ls -d "$D" 2>&1 | cut -c1-80
systemctl --user list-units --all 'dom0-mux@lab-u27v*' --no-legend 2>/dev/null | cut -c1-100
ls /srv/e2e | tr '\n' ' '; echo
