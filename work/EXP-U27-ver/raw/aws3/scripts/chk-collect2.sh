
date -u +%T
ps -eo pid,etimes,args | grep -E "call.sh|timeout 120 qvm-run" | grep -v grep | cut -c1-150
tail -n 2 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-stock-1/events.log
