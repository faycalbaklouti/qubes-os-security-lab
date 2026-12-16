#!/bin/bash
# RESUBMIT-V3-core-admin: remove lab lab-rv3ca from the lab host when all runs are copied. Touches only this lane's processes and /srv/e2e/lab-rv3ca.
set -u
W=/srv/e2e/runs/RESUBMIT-V3-core-admin; LAB=lab-rv3ca
exec >> $W/logs/remove-lab-rv3ca.log 2>&1
echo "== $(date -u +%FT%TZ) L0 boot_id $(cat /proc/sys/kernel/random/boot_id) load $(cut -d' ' -f1-3 /proc/loadavg): removing lab $LAB"
for p in $(pgrep -f "$W/(scripts/chain|f2-seq|f1-run)"); do echo "stopping leftover driver $p: $(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-100)"; kill $p; done
systemctl --user stop dom0-mux@$LAB 2>/dev/null; echo "mux unit: $(systemctl --user is-active dom0-mux@$LAB 2>&1)"
PID=$(cat /srv/e2e/$LAB/vm/qemu.pid 2>/dev/null)
if [ -n "$PID" ] && tr '\0' ' ' < /proc/$PID/cmdline 2>/dev/null | grep -q "/srv/e2e/$LAB/"; then
  kill $PID; for i in $(seq 1 30); do kill -0 $PID 2>/dev/null || break; sleep 1; done
  kill -0 $PID 2>/dev/null && kill -9 $PID
  echo "qemu $PID stopped"
else
  echo "no qemu for $LAB (pid '$PID')"
fi
[ -d /srv/e2e/$LAB ] && rm -rf /srv/e2e/$LAB && echo "removed /srv/e2e/$LAB"
pgrep -af "/srv/e2e/$LAB/" | cut -c1-80
ls /srv/e2e | tr '\n' ' '; echo; echo REMOVE_DONE
