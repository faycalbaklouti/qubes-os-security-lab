#!/bin/bash
cd /root/e2e/L4
export BASET=fedora-44-xfce
while ! grep -q "p3h end" pipeline-p3h.log 2>/dev/null; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8     # no dom0 swap of ours (or anyone's) during these runs
for v in e2e-l4-cl e2e-l4-n711s e2e-l4-f711 e2e-l4-f704 e2e-l4-fws e2e-l4-up; do qvm-kill $v >/dev/null 2>&1; qvm-remove -f $v >/dev/null 2>&1; done
mkdir -p logs/v1; mv logs/s704-*.log logs/s711-*.log logs/v1/ 2>/dev/null
./s704.sh stock fedora-44-xfce e2e-l4-fws > logs/s704-stock.log 2>&1
./s704.sh pr704 e2e-l4-t704 e2e-l4-f704 > logs/s704-pr704.log 2>&1
qvm-kill e2e-l4-f704 e2e-l4-fws >/dev/null 2>&1
./s71x.sh stock fedora-44-xfce e2e-l4-n711s 711 > logs/s711-stock.log 2>&1
./s71x.sh pr711 e2e-l4-t711 e2e-l4-f711 711 > logs/s711-pr711.log 2>&1
for v in e2e-l4-cl e2e-l4-n711s e2e-l4-f711 e2e-l4-f704 e2e-l4-fws e2e-l4-up; do qvm-kill $v >/dev/null 2>&1; done
echo "p3i end $(date -u +%FT%TZ)"
