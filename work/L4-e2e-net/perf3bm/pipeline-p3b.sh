#!/bin/bash
cd /root/e2e/L4
export BASET=fedora-44-xfce
while ! grep -q "p3 end" pipeline-p3.log 2>/dev/null; do sleep 60; done
for p in 704 711; do ./mktpl.sh e2e-l4-t$p rpms/rpm-pr$p > logs/mktpl-t$p.log 2>&1; tail -n 1 logs/mktpl-t$p.log; done
./s704.sh stock fedora-44-xfce e2e-l4-fws > logs/s704-stock.log 2>&1
./s704.sh pr704 e2e-l4-t704 e2e-l4-f704 > logs/s704-pr704.log 2>&1
qvm-shutdown -q --force e2e-l4-f704 e2e-l4-fws 2>/dev/null
./s71x.sh stock fedora-44-xfce e2e-l4-n711s 711 > logs/s711-stock.log 2>&1
./s71x.sh pr711 e2e-l4-t711 e2e-l4-f711 711 > logs/s711-pr711.log 2>&1
for v in e2e-l4-cl e2e-l4-n711s e2e-l4-f711 e2e-l4-f704 e2e-l4-fws e2e-l4-up; do qvm-kill $v >/dev/null 2>&1; done
echo "p3b end $(date -u +%FT%TZ)"
