#!/bin/bash
# EXP-U27-ver: remove my lab u27v from aws4 (moving to aws3 because of host load); touches only /srv/e2e/u27v
set -u
LOG=/srv/qubes-lab/runs/EXP-U27-ver/logs/remove-lab-aws4.log
exec >> $LOG 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) load $(cut -d' ' -f1-3 /proc/loadavg): removing lab u27v (moved to aws3, host load)"
systemctl --user stop dom0-mux@u27v; systemctl --user is-active dom0-mux@u27v
PID=$(cat /srv/e2e/u27v/vm/qemu.pid 2>/dev/null)
if [ -n "$PID" ] && grep -q "qubes-u27v" /proc/$PID/cmdline 2>/dev/null; then kill $PID; for i in $(seq 1 30); do kill -0 $PID 2>/dev/null || break; sleep 1; done; kill -0 $PID 2>/dev/null && kill -9 $PID; echo "qemu $PID stopped"; else echo "no qemu for u27v (pid '$PID')"; fi
pgrep -af "qubes-u27v" | grep -v pgrep | cut -c1-80
[ -d /srv/e2e/u27v ] && rm -rf /srv/e2e/u27v && echo "removed /srv/e2e/u27v"
ls /srv/e2e
echo REMOVE_DONE
