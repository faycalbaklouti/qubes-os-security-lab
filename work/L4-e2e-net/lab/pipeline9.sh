#!/bin/bash
cd /root/completion-20261212/L4
while ! grep -q "p8 end" pipeline8.log 2>/dev/null; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8
mv logs/s709-stock.log logs/run1/s709-stock-INVALID-script.log; mv logs/s709-pr709.log logs/run1/s709-pr709-aborted.log
./s709.sh stock-v2 fedora-44-xfce > logs/s709-stock.log 2>&1
./s709.sh pr709-v2 e2e-l4-t709 > logs/s709-pr709.log 2>&1
echo "p9 end $(date -u +%FT%TZ)"
