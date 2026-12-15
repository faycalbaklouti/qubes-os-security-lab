#!/bin/bash
# EXP-U27-ver: stop the patched arm on aws3 and remove lab u27v there (host load 100; the S3 arms move to e2e1). Touches only my own processes and /srv/e2e/u27v.
set -u
W=/srv/qubes-lab/runs/EXP-U27-ver; LOG=$W/logs/remove-lab-u27v-aws3.log
exec >> $LOG 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) load $(cut -d' ' -f1-3 /proc/loadavg): stop arm, remove lab u27v (S3 arms move to e2e1 because of host load)"
pkill -f "$W/scripts/arm.sh" ; pkill -f "$W/scripts/swap.sh"; pkill -f "$W/scripts/reboot-bringup.sh"; pkill -f "$W/f1-run.sh"; pkill -f "$W/f1-plain.sh"
sleep 1; pgrep -af "EXP-U27-ver/(scripts/arm|scripts/swap|scripts/reboot|f1-)" | grep -v pgrep | cut -c1-100
tail -n 4 $W/logs/arm-patched.log | cut -c1-200
mv $W/logs/arm-patched.log $W/logs/arm-patched-aws3-aborted.log
ls $W/out/
systemctl --user stop dom0-mux@u27v; systemctl --user is-active dom0-mux@u27v
PID=$(cat /srv/e2e/u27v/vm/qemu.pid 2>/dev/null)
if [ -n "$PID" ] && grep -q "qubes-u27v" /proc/$PID/cmdline 2>/dev/null; then kill $PID; for i in $(seq 1 30); do kill -0 $PID 2>/dev/null || break; sleep 1; done; kill -0 $PID 2>/dev/null && kill -9 $PID; echo "qemu $PID stopped"; else echo "no qemu for u27v (pid '$PID')"; fi
[ -d /srv/e2e/u27v ] && rm -rf /srv/e2e/u27v && echo "removed /srv/e2e/u27v"
ls /srv/e2e | tr '\n' ' '; echo
echo REMOVE_DONE
