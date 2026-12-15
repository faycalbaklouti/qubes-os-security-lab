#!/bin/bash
# EXP-U27-ver: remove lab u27w from aws4 (host load 100; its three finished stock runs are saved). Touches only my own processes and /srv/e2e/u27w.
set -u
W=/srv/qubes-lab/runs/EXP-U27-ver
exec >> $W/logs/remove-lab-u27w-aws4.log 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) load $(cut -d' ' -f1-3 /proc/loadavg): removing lab u27w"
pkill -f "$W/scripts/f2-stopper.sh"; pkill -f "$W/f2-seq.sh"; pkill -f "$W/scripts/f2-launch.sh"
systemctl --user stop dom0-mux@u27w 2>/dev/null
PID=$(cat /srv/e2e/u27w/vm/qemu.pid 2>/dev/null)
if [ -n "$PID" ] && grep -q "qubes-u27w" /proc/$PID/cmdline 2>/dev/null; then kill $PID; for i in $(seq 1 30); do kill -0 $PID 2>/dev/null || break; sleep 1; done; kill -0 $PID 2>/dev/null && kill -9 $PID; echo "qemu $PID stopped"; else echo "no qemu for u27w (pid '$PID')"; fi
[ -d /srv/e2e/u27w ] && rm -rf /srv/e2e/u27w && echo "removed /srv/e2e/u27w"
pgrep -af "qubes-u27[vw]" | grep -v pgrep | cut -c1-80
ls /srv/e2e | tr '\n' ' '; echo; echo REMOVE_DONE
