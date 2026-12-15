#!/bin/bash
cd /root/completion-20261212/L4
while ! grep -q "p2 end" pipeline2.log 2>/dev/null; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8
./s65.sh base-main-4591e95 rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4base65.fc41.noarch.rpm > logs/s65-base.log 2>&1
./s65.sh pr65 rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41.noarch.rpm > logs/s65-pr65.log 2>&1
rpm -Uvh --oldpackage --replacepkgs --quiet rpms/stock/qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch.rpm; source ./lib.sh; qrestart
echo "$(date -u +%FT%TZ) L4 restored $(rpm -q qubes-usb-proxy-dom0)" >> /root/e2e/SWAP.log
for vm in e2e-l4-uf e2e-l4-ub; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
echo "p4 end $(date -u +%FT%TZ)"
