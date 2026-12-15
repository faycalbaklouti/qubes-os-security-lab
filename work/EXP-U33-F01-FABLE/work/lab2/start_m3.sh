#!/usr/bin/env bash
D=/root/e2e/EXP-U33-F01-FABLE/v2
cd $D
for pid in $(pgrep -f "cmp_stock.sh"); do [ "$pid" != "$$" ] && kill "$pid" 2>/dev/null; done
for pid in $(pgrep -f "flock -w 2400 /root/e2e/LOCK"); do kill "$pid" 2>/dev/null; done
sleep 1
mkdir -p logs/first-verifier-attempt
mv -f logs/run-ref-verifier-attack.log logs/verifier-on.log logs/first-verifier-attempt/ 2>/dev/null
ls logs/first-verifier-attempt
(setsid nohup bash $D/matrix3.sh > logs/matrix3.stdout 2>&1 < /dev/null &)
sleep 2
tail -2 logs/matrix.log | cut -c1-160
pgrep -af "matrix3|arm.sh" | cut -c1-140
