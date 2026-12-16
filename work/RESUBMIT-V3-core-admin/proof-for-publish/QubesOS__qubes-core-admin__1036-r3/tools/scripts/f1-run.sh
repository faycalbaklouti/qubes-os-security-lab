#!/bin/bash
# RESUBMIT-V3-core-admin finding-01 driver (last patched run: dom0's log readers run in a system unit, CPU time is sampled): temporary firewall rules, an S3 sleep of the lab's dom0
# that outlasts rule A, wake-up, observation. usage: f1-run.sh NAME TA TB PRE GAP POST WA
set -u
NAME=$1; TA=$2; TB=$3; PRE=$4; GAP=$5; POST=$6; WA=$7
LAB=lab-rv3ca; D0=/srv/e2e/$LAB/d0; QMP="python3 /srv/e2e/scripts/qmp.py $LAB"
W=/srv/e2e/runs/RESUBMIT-V3-core-admin; OUT=$W/out/$NAME; mkdir -p $OUT; LOG=$OUT/L0.log
CALL="bash /root/completion-20261212/RESUBMIT-V3-core-admin/tools/call4.sh"
exec >> $LOG 2>&1
echo "== $(date -u +%FT%T.%3NZ) L0 boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0) test=$NAME TA=$TA TB=$TB PRE=$PRE GAP=$GAP POST=$POST WA=$WA load $(cut -d' ' -f1-3 /proc/loadavg)"
a=$(date +%s.%N); d=$(timeout 20 $D0 'date +%s.%N' < /dev/null); b=$(date +%s.%N)
OFF=$(python3 -c "print('%.3f' % ($d - ($a + $b) / 2))")
echo "clock: dom0 - L0 = $OFF s; dom0 boot_id $(timeout 20 $D0 'cat /proc/sys/kernel/random/boot_id' < /dev/null)"
timeout 600 $D0 "systemd-run --wait --collect -p KillMode=process --unit=rv3ca-prep-$NAME bash /root/completion-20261212/RESUBMIT-V3-core-admin/tools/call4.sh f1_prep $NAME $TA $TB $GAP" < /dev/null
timeout 300 $D0 "$CALL samplers_start $NAME" < /dev/null
WAKEAT=$(timeout 20 $D0 "cat /root/completion-20261212/RESUBMIT-V3-core-admin/runs/$NAME/wakeat" < /dev/null)
echo "planned wake-up: dom0 clock $WAKEAT = L0 clock $(python3 -c "print('%.3f' % ($WAKEAT - $OFF))")"
sleep $PRE
timeout 60 $D0 "$CALL f1_suspend $NAME" < /dev/null
T0=$(date +%s); ok=0; st=
for i in $(seq 1 300); do
  st=$($QMP cmd '{"execute":"query-status"}' 2>&1)
  case "$st" in *'"suspended"'*) ok=1; break;; esac
  sleep 1
done
TS=$(date +%s.%3N)
echo "$(date -u +%FT%T.%3NZ) L0: QEMU status suspended=$ok, $(( $(date +%s) - T0 )) s after the request: $st"
woke=self
while [ $ok = 1 ]; do
  now=$(date +%s.%3N)
  st=$($QMP cmd '{"execute":"query-status"}' 2>&1)
  case "$st" in
    *'"suspended"'*) : ;;
    *) echo "$(date -u +%FT%T.%3NZ) L0: lab no longer suspended, $(python3 -c "print('%.1f' % ($now - $TS))") s after entering S3: $st"; break;;
  esac
  if python3 -c "import sys; sys.exit(0 if $now + $OFF >= $WAKEAT + 20 else 1)"; then
    echo "$(date -u +%FT%T.%3NZ) L0: still suspended 20 s after the planned wake-up; sending QMP system_wakeup"
    $QMP cmd '{"execute":"system_wakeup"}'; woke=qmp; break
  fi
  sleep 2
done
TW=$(date +%s.%3N)
echo "$(date -u +%FT%T.%3NZ) L0: wake-up ($woke) seen at L0 $TW = dom0 clock $(python3 -c "print('%.3f' % ($TW + $OFF))"); suspended for $(python3 -c "print('%.1f' % ($TW - $TS))") s by the L0 clock"
for i in $(seq 1 80); do
  timeout 15 $D0 true < /dev/null && break
  [ $i = 4 ] && { echo "$(date -u +%FT%T.%3NZ) L0: dom0 not reachable yet; restarting the mux master"; systemctl --user restart dom0-mux@$LAB; }
  sleep 2
done
echo "$(date -u +%FT%T.%3NZ) L0: dom0 reachable again"
timeout $(( POST + 900 )) $D0 "$CALL f1_post_final $NAME $POST" < /dev/null
timeout 300 $D0 "tar -C /root/completion-20261212/RESUBMIT-V3-core-admin/runs -cf - $NAME" < /dev/null | tar -C $W/out -xf -
echo "$(date -u +%FT%T.%3NZ) L0: DONE $NAME; files: $(ls $OUT | wc -l)"
