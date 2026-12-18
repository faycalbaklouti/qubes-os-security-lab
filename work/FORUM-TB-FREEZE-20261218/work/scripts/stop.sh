#!/bin/bash
# usage: stop.sh LABEL DVM [now]   (stops a running batch after its current run)
cd /root/e2e/FORUM-TB-FREEZE-20261218
LABEL=$1; DVM=$2
if [ "${3:-}" != now ]; then
  n0=$(wc -l < logs/$LABEL.jsonl)
  for i in $(seq 400); do [ "$(wc -l < logs/$LABEL.jsonl)" -gt "$n0" ] && break; sleep 1; done
fi
pkill -TERM -f "[t]bf_run.py .*--label $LABEL "
for i in $(seq 120); do pgrep -f "[t]bf_run.py .*--label $LABEL " >/dev/null || break; sleep 1; done
for i in $(seq 60); do pgrep -f "[b]atch.sh $LABEL " >/dev/null || break; sleep 1; done
for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' -v t="$DVM" '$2=="DispVM" && $3==t {print $1}'); do qvm-kill $d >/dev/null 2>&1; done
qvm-features $DVM preload-dispvm-max 0
for i in $(seq 60); do qvm-ls --raw-data --fields class,template | grep -q "^DispVM|$DVM$" || break; sleep 1; done
echo "stopped $LABEL: $(wc -l < logs/$LABEL.jsonl) runs; disposables left: $(qvm-ls --raw-data --fields class,template | grep -c "^DispVM|$DVM$")"
