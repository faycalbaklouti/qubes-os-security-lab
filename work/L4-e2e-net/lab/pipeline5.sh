#!/bin/bash
# #704 reruns with the timestamped observables (stock, then PR), under the dom0 swap lock
cd /root/completion-20261212/L4
while [ ! -f logs/trackB.done ]; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8
./s704.sh stock-v3 fedora-44-xfce e2e-l4-fws > logs/s704-stock-v3.log 2>&1
./s704.sh pr704-v3 e2e-l4-t704 e2e-l4-f704 > logs/s704-pr704-v3.log 2>&1
echo "p5 end $(date -u +%FT%TZ)"
