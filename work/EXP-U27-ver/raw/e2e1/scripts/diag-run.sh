#!/bin/bash
# EXP-U27-ver (L0, e2e1): one suspend cycle of lab lab-u27v with CPU sampling. usage: diag-run.sh none|stream
#   none:   no test tool runs anywhere; stream: the capture stream of the test runs is open (qvm-run -p ... | stamp.py,
#   started from the SSH session as in the runs) and the client sends its probe packets.
set -u
MODE=$1; W=/srv/e2e/runs/EXP-U27-ver; LAB=lab-u27v; D0=/srv/e2e/$LAB/d0; RD=/root/completion-20261212/EXP-U27-ver; NAME=diag-spin-$MODE
QMP="python3 /srv/e2e/scripts/qmp.py $LAB"
exec >> $W/logs/diag-spin.log 2>&1
echo "==== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0) load $(cut -d' ' -f1-3 /proc/loadavg) $NAME"
for f in diag-spin.sh diag-clean.sh; do timeout 60 $D0 "cat > $RD/tools/$f" < $W/tools5/$f; done
timeout 200 $D0 "rm -rf $RD/runs/$NAME; mkdir -p $RD/runs/$NAME; bash $RD/tools/diag-clean.sh" < /dev/null
if [ "$MODE" = stream ]; then
  timeout 120 $D0 "bash $RD/tools/call.sh start_capture $NAME; bash $RD/tools/call.sh start_probe $NAME; sleep 3; wc -l $RD/runs/$NAME/arrivals.log" < /dev/null
fi
timeout 60 $D0 "systemd-run --unit=u27v-$NAME --collect bash $RD/tools/diag-spin.sh $NAME" < /dev/null
T0=$(date +%s)
for i in $(seq 1 90); do
  sleep 10
  st=$($QMP cmd '{"execute":"query-status"}' 2>&1 | cut -c1-70)
  el=$(( $(date +%s) - T0 ))
  case "$st" in *'"suspended"'*) [ $el -gt 400 ] && { echo "$(date -u +%T) still suspended after $el s; QMP system_wakeup"; $QMP cmd '{"execute":"system_wakeup"}'; } ;; esac
  [ $(( i % 6 )) = 0 ] && echo "$(date -u +%T) +$el s: $st"
  timeout 20 $D0 "grep -q DIAG_DONE $RD/runs/$NAME/dom0.log" < /dev/null 2>/dev/null && { echo "$(date -u +%T) diag done after $el s"; break; }
  [ $i = 45 ] && systemctl --user restart dom0-mux@$LAB
done
timeout 300 $D0 "tar -C $RD/runs -cf - $NAME" < /dev/null | tar -C $W/out -xf -
timeout 200 $D0 "bash $RD/tools/diag-clean.sh" < /dev/null
echo "==== $(date -u +%FT%TZ) $NAME done; files: $(ls $W/out/$NAME 2>/dev/null | wc -l)"
