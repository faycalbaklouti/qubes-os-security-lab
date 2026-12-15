#!/bin/bash
set -u
D0=/srv/e2e/u27/d0; QMP="python3 /srv/e2e/scripts/qmp.py u27"; LOG=/srv/qubes-lab/runs/EXP-U27/t4/s3-holdcheck.log
exec >> $LOG 2>&1
echo "== $(date -u +%FT%TZ) S3 hold check"
timeout 30 $D0 'python3 -c "import time; print(\"before mono=%.1f boot=%.1f\" % (time.monotonic(), time.clock_gettime(time.CLOCK_BOOTTIME)))"; setsid nohup bash -c "sleep 3; systemctl suspend" >/dev/null 2>&1 < /dev/null &' < /dev/null
T0=$(date +%s); ok=0
for i in $(seq 1 150); do st=$($QMP cmd '{"execute":"query-status"}'); echo "$st" | grep -q '"suspended"' && { ok=1; break; }; sleep 2; done
echo "$(date -u +%FT%TZ) suspended=$ok after $(( $(date +%s)-T0 )) s"
held=0; if [ $ok = 1 ]; then held=1; for i in $(seq 1 15); do sleep 2; st=$($QMP cmd '{"execute":"query-status"}'); echo "$st" | grep -q '"suspended"' || { held=0; echo "woke by itself after $((i*2)) s"; break; }; done; fi
echo "$(date -u +%FT%TZ) held30=$held"; $QMP cmd '{"execute":"system_wakeup"}'
for i in $(seq 1 40); do timeout 15 $D0 true </dev/null && break; sleep 3; done
timeout 30 $D0 'python3 -c "import time; print(\"after mono=%.1f boot=%.1f\" % (time.monotonic(), time.clock_gettime(time.CLOCK_BOOTTIME)))"' < /dev/null
echo "HOLDCHECK_DONE"
