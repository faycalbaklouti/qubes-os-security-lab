
date -u +%T
ps -eo pid,etimes,args | grep -E "call.sh|qvm-run|journalctl|tcpdump|stamp.py" | grep -v grep | cut -c1-170
tail -n 3 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-stock-1/events.log
ls -la /root/completion-20261212/EXP-U27-ver/runs/f1-s3-stock-1/ | tail -n 12
qvm-ls --raw-data --fields NAME,STATE | grep -v Halted | tr '\n' ' '
