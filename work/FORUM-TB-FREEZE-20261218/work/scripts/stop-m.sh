#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
pkill -TERM -f '[c]hain8.sh'; pkill -TERM -f '[c]hain7.sh'
L=$(pgrep -af '[t]bf_run.py' | grep -o 'label [^ ]*' | cut -d' ' -f2 | head -1)
[ -n "$L" ] && pkill -TERM -f "[t]bf_run.py .*--label $L "
for i in $(seq 60); do pgrep -f '[b]atch.sh' >/dev/null || break; sleep 1; done
for t in e2e-tbf-dbg-dvm e2e-tbf-dbg-dvm-nl e2e-tbf-dvm e2e-tbf-dvm-nl e2e-tbf-dvm-net; do
  for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' -v t=$t '$2=="DispVM" && $3==t {print $1}'); do qvm-kill $d >/dev/null 2>&1; done
  qvm-features $t preload-dispvm-max 0 >/dev/null 2>&1
done
sleep 5
mkdir -p logs/superseded-empty-layout
for f in logs/M1-net-mm logs/M3-nonet-mm logs/M7-onecall-mm logs/M8-onecall-nomm logs/M4-mmdelay-*; do [ -e "$f.jsonl" ] && mv "$f.jsonl" logs/superseded-empty-layout/; [ -e "$f.out" ] && mv "$f.out" logs/superseded-empty-layout/; done
ls logs/superseded-empty-layout/
echo "$(date -u +%FT%TZ) note: M1/M3/M4/M7/M8 superseded: their extra layout calls used qvm-run without --pass-io, so qubes-set-monitor-layout got empty input and turned all outputs off (64x64 screen, no monitor); logs moved to logs/superseded-empty-layout" >> logs/notes.txt
pgrep -af '[c]hain|[b]atch.sh|[t]bf_run' | cut -c1-100; qvm-ls --raw-data --fields name,class,state | grep DispVM; tail -2 /root/e2e/SWAP.log | cut -c1-160
