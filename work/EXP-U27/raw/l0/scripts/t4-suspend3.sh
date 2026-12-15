#!/bin/bash
# EXP-U27 t4 driver v3 on L0 (Whonix pair stopped): temporary rule, S3, QMP wake, observe. usage: NAME EXP PRE SLP POST [WA]
set -u
NAME=$1; EXP=$2; PRE=$3; SLP=$4; POST=$5; WA=${6:-}
[ -f /srv/qubes-lab/runs/EXP-U27/t4/override-$NAME ] && . /srv/qubes-lab/runs/EXP-U27/t4/override-$NAME
D0=/srv/e2e/u27/d0; QMP="python3 /srv/e2e/scripts/qmp.py u27"
OUT=/srv/qubes-lab/runs/EXP-U27/t4; mkdir -p $OUT; LOG=$OUT/t4-$NAME-L0.log
exec >> $LOG 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0) test=$NAME expire=+$EXP pre=$PRE suspend_for=$SLP post=$POST wa=$WA"
SRC=". /root/completion-20261212/EXP-U27/tools/lib.sh; . /root/completion-20261212/EXP-U27/tools/tests.sh; . /root/completion-20261212/EXP-U27/tools/tests2.sh; . /root/completion-20261212/EXP-U27/tools/tests3.sh; . /root/completion-20261212/EXP-U27/tools/tests4.sh"
echo "$SRC; t4b_prep $NAME $EXP" | timeout 900 $D0 'bash -s'
sleep $PRE
echo "$SRC; t4_mark $NAME 'systemctl suspend requested'" | timeout 120 $D0 'bash -s'
timeout 30 $D0 'setsid nohup bash -c "sleep 3; systemctl suspend" >/dev/null 2>&1 < /dev/null & echo suspend-requested' < /dev/null
T0=$(date +%s)
for i in $(seq 1 200); do st=$($QMP cmd '{"execute":"query-status"}'); echo "$(date -u +%T) $st"; echo "$st" | grep -q '"suspended"' && break; sleep 2; done
TS=$(date +%s); echo "$(date -u +%FT%TZ) L0: lab in S3 $((TS-T0)) s after the request"
sleep $SLP
echo "$(date -u +%FT%TZ) L0: QMP system_wakeup after $(( $(date +%s) - TS )) s in S3"; $QMP cmd '{"execute":"system_wakeup"}'
for i in $(seq 1 80); do timeout 15 $D0 true </dev/null && break; [ $i = 2 ] && { echo "$(date -u +%FT%TZ) L0: restarting the u27 mux master (its ssh died during S3)"; pkill -f "^ssh -F /srv/e2e/u27/vm/mux/ssh_config -o ControlPersist=no -M -N dom0-master"; }; sleep 3; done
echo "$(date -u +%FT%TZ) L0: dom0 reachable again"
echo "$SRC; t4b_post $NAME $POST $WA" | timeout $((POST + 900)) $D0 'bash -s'
echo "$(date -u +%FT%TZ) L0: T4 DONE $NAME"
