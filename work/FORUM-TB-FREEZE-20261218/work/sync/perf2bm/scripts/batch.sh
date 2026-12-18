#!/bin/bash
# usage: batch.sh LABEL MODE RUNS PAUSE [extra runner args]
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218
LABEL=$1; MODE=$2; RUNS=$3; PAUSE=$4; shift 4
BID=$(cat /proc/sys/kernel/random/boot_id)
exec 8>/root/e2e/LOCK.display
flock -w 1800 8 || { echo DISPLAYLOCKFAIL; exit 3; }
SCREEN=${SCREEN:-}
if [ -n "$SCREEN" ]; then
  trap 'bash scripts/screen.sh restore >> logs/screen.log 2>&1' EXIT
  bash scripts/screen.sh set "$SCREEN" >> logs/screen.log 2>&1 || { echo "$LABEL SCREENFAIL" | tee -a logs/all.out; exit 4; }
  sleep 5
fi
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START ($LABEL): Tor Browser launches in throwaway disposables from e2e-tbf-dvm, mode=$MODE runs=$RUNS pause=$PAUSE, windows on :0, dom0 screen=${SCREEN:-1024x768 (stock)}, holding LOCK.display, no dom0 package change (boot_id $BID, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
python3 scripts/tbf_run.py --mode $MODE --runs $RUNS --pause $PAUSE --label $LABEL --log logs/$LABEL.jsonl "$@" 2>&1 | sed -u "s/^/$LABEL /" | tee -a logs/all.out
left=$(qvm-ls --raw-data --fields name,class,template | grep -c '|DispVM|e2e-tbf' || true)
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 END ($LABEL): batch done, disposables left: $left, preload-dispvm-max reset to 0, dom0 screen restored to 1024x768 if changed, LOCK.display released (boot_id $BID)" >> /root/e2e/SWAP.log
echo "$LABEL BATCHDONE" | tee -a logs/all.out
