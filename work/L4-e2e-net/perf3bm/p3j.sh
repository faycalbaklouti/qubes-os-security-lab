#!/bin/bash
cd /root/e2e/L4
rm -rf /var/tmp/e2e-l4-bk2 /var/tmp/e2e-l4-bk2.pass
exec 8>/root/e2e/LOCK; flock 8
mv logs/s1000br.log logs/s1000br-v2-glob.log
echo "$(date -u +%FT%TZ) L4 START swap qubes-core-dom0 -> l4pr1000 (backup/restore regression, rerun 2)" >> /root/e2e/SWAP.log
./s1000br.sh stock > logs/s1000br.log 2>&1
./admin-swap.sh rpms/rpm-admin-pr1000/qubes-core-dom0-*.rpm >> logs/s1000br.log 2>&1
./s1000br.sh pr1000 >> logs/s1000br.log 2>&1
./admin-swap.sh rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm >> logs/s1000br.log 2>&1
echo "$(date -u +%FT%TZ) L4 END restored $(rpm -q qubes-core-dom0), rpm -V: [$(rpm -V qubes-core-dom0 | tr '\n' ' ')]" >> /root/e2e/SWAP.log
echo "p3j end $(date -u +%FT%TZ)"
