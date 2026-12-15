#!/bin/bash
# EXP-U23 helper: stop the property run if still running and print the state of the scoped test qubes
D=/root/completion-20261212/EXP-U23
pkill -f '[p]roptest.py'; sleep 1; pkill -f '[u]23drv.py'; sleep 1
pgrep -af '[p]roptest' || echo "no proptest running"
cd $D; python3 progress.py calls-full.jsonl | tail -2
for v in e2e-u23-in1 e2e-u23-in2 e2e-u23-dvm sys-gui e2e-u23-rip; do
  echo "== $v"; qvm-prefs $v | grep -v ' D ' ; echo "-- features"; qvm-features $v; echo "-- tags: $(qvm-tags $v | tr '\n' ' ')"; echo "-- fw"; qvm-firewall $v list | tail -n +2 | head -3
  echo "-- state $(qvm-ls --raw-data -O STATE $v)"
done
tail -2 calls-full.jsonl | cut -c1-400
