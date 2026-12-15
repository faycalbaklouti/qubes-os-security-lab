#!/bin/bash
# EXP-U7 finding-01: lasting cost after the qube's request (dom0, perf3bm).
Q="$1"
echo "== $(date -u +%FT%TZ) qubes.xml bytes $(stat -c %s /var/lib/qubes/qubes.xml); supported-rpc.* on $Q: $(qvm-features "$Q" </dev/null | grep -c '^supported-rpc\.')"
for i in 1 2 3; do
  s=$(date +%s.%N)
  qvm-features "$Q" u7probe "$i" </dev/null
  e=$(date +%s.%N)
  echo "save-triggering call #$i (qvm-features $Q u7probe $i): $(echo "$e - $s" | bc)s"
done
qvm-features --unset "$Q" u7probe </dev/null
s=$(date +%s.%N); qvm-ls --raw-data --fields NAME </dev/null >/dev/null; e=$(date +%s.%N)
echo "qvm-ls: $(echo "$e - $s" | bc)s"
ps -o rss=,cmd= -C qubesd | head -2
