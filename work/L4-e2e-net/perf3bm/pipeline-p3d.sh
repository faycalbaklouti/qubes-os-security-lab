#!/bin/bash
cd /root/e2e/L4
while ! grep -q "p3c end" pipeline-p3c.log 2>/dev/null; do sleep 60; done
mv logs/s709-stock.log logs/s709-stock-v1.log; mv logs/s709-pr709.log logs/s709-pr709-v1.log
./s709.sh stock fedora-44-xfce > logs/s709-stock.log 2>&1
./s709.sh pr709 e2e-l4-t709 > logs/s709-pr709.log 2>&1
for c in A B; do echo "== unit states, boot $c: diff stock vs pr709 (dev-disk-by* left out)"; diff logs/units-stock-$c.txt logs/units-pr709-$c.txt && echo "(identical)"; done > logs/s709-unit-diff.txt 2>&1
echo "p3d end $(date -u +%FT%TZ)"
