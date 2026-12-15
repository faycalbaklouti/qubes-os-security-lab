#!/bin/bash
cd /root/e2e/L4
while ! grep -q "p3d end" pipeline-p3d.log 2>/dev/null; do sleep 60; done
export LOCALDNS=1 SNET=
mv logs/s703-wg.log logs/s703-wg-v1-input-dropped.log
./s703.sh wg-stockdom0 e2e-l4-t703 > logs/s703-wg.log 2>&1
for vm in e2e-l4-uc e2e-l4-us; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
exec 8>/root/e2e/LOCK; flock 8
mv logs/s1000br.log logs/s1000br-v1-restore-flag.log
echo "$(date -u +%FT%TZ) L4 START swap qubes-core-dom0 -> l4pr1000 (backup/restore regression, rerun)" >> /root/e2e/SWAP.log
./s1000br.sh stock > logs/s1000br.log 2>&1
./admin-swap.sh rpms/rpm-admin-pr1000/qubes-core-dom0-*.rpm >> logs/s1000br.log 2>&1
./s1000br.sh pr1000 >> logs/s1000br.log 2>&1
./admin-swap.sh rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm >> logs/s1000br.log 2>&1
echo "$(date -u +%FT%TZ) L4 END restored $(rpm -q qubes-core-dom0), rpm -V: [$(rpm -V qubes-core-dom0 | tr '\n' ' ')]" >> /root/e2e/SWAP.log
echo "p3h end $(date -u +%FT%TZ)"
