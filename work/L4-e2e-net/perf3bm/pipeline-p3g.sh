#!/bin/bash
cd /root/e2e/L4
while ! grep -q "p3f end" pipeline-p3f.log 2>/dev/null; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8
mv logs/s65-base.log logs/s65-base-v1-noattach.log; mv logs/s65-pr65.log logs/s65-pr65-v1.log 2>/dev/null
echo "$(date -u +%FT%TZ) L4 START swap qubes-usb-proxy-dom0 -> main 4591e95 / #65 builds (rerun)" >> /root/e2e/SWAP.log
./s65.sh base-main-4591e95 rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4base65.fc41.noarch.rpm > logs/s65-base.log 2>&1
./s65.sh pr65 rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41.noarch.rpm > logs/s65-pr65.log 2>&1
source ./lib.sh
( flock -x 9; rpm -Uvh --oldpackage --replacepkgs --quiet rpms/stock/qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch.rpm; systemctl restart qubesd ) 9>/root/e2e/L4/.qubesd.lock
waitqubesd
echo "$(date -u +%FT%TZ) L4 END restored $(rpm -q qubes-usb-proxy-dom0), rpm -V: [$(rpm -V qubes-usb-proxy-dom0 | tr '\n' ' ')]" >> /root/e2e/SWAP.log
for vm in e2e-l4-uf e2e-l4-ub; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
echo "p3g end $(date -u +%FT%TZ)"
