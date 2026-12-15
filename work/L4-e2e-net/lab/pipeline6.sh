#!/bin/bash
cd /root/completion-20261212/L4
while ! grep -q "p5 end" pipeline5.log 2>/dev/null; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8
./admin-swap.sh rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm > logs/s1000br.log 2>&1
./s1000br.sh stock >> logs/s1000br.log 2>&1
./admin-swap.sh rpms/rpm-admin-pr1000/qubes-core-dom0-*.rpm >> logs/s1000br.log 2>&1
./s1000br.sh pr1000 >> logs/s1000br.log 2>&1
./admin-swap.sh rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm >> logs/s1000br.log 2>&1
echo "p6 end $(date -u +%FT%TZ)"
