#!/bin/bash
cd /root/completion-20261212/L4
while [ ! -f logs/trackB.done ]; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8
mv logs/s711-stock.log logs/run1/s711-stock-INVALID-no-dns-replies.log
mv logs/s711-pr711.log logs/run1/s711-pr711-first.log
./s71x.sh stock-v2 fedora-44-xfce e2e-l4-n711s 711 > logs/s711-stock.log 2>&1
./s71x.sh pr711-v2 e2e-l4-t711 e2e-l4-f711 711 > logs/s711-pr711.log 2>&1
qvm-shutdown -q --force e2e-l4-n711s e2e-l4-f711 2>/dev/null
./s710v6.sh stock-v6 fedora-44-xfce e2e-l4-n711s > logs/s710v6-stock.log 2>&1
./s710v6.sh pr710-v6 e2e-l4-t710 e2e-l4-f710 > logs/s710v6-pr710.log 2>&1
echo "p8 end $(date -u +%FT%TZ)"
