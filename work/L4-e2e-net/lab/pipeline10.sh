#!/bin/bash
# remaining L4 runs, one at a time (the nested lab saturates its vCPUs when many qubes run)
cd /root/completion-20261212/L4
while ! grep -q "p9 end" pipeline9.log 2>/dev/null; do sleep 60; done
exec 8>/root/e2e/LOCK; flock 8
idle() { for v in e2e-l4-f704 e2e-l4-f710 e2e-l4-f711 e2e-l4-n711s e2e-l4-fws e2e-l4-cl e2e-l4-up e2e-l4-m; do qvm-kill $v >/dev/null 2>&1; done; }
idle
echo "p10 705 $(date -u +%FT%TZ)"
./mktpl.sh e2e-l4-t705 rpms/rpm-pr705 > logs/mktpl-t705.log 2>&1; tail -n 1 logs/mktpl-t705.log
grep -q MKTPL_DONE logs/mktpl-t705.log && ./s705.sh pr705 e2e-l4-t705 > logs/s705-pr705.log 2>&1
idle
echo "p10 706 $(date -u +%FT%TZ)"
./s706.sh stock fedora-44-xfce > logs/s706-stock.log 2>&1
./s706.sh pr706 e2e-l4-t706 > logs/s706-pr706.log 2>&1
echo "p10 703 $(date -u +%FT%TZ)"
./s703.sh stock-dom0 e2e-l4-t703 > logs/s703-stockdom0.log 2>&1
./admin-swap.sh rpms/rpm-admin-pr997/qubes-core-dom0-*.rpm > logs/s703-swap997.log 2>&1
./s703.sh pr997-dom0 e2e-l4-t703 > logs/s703-pr997dom0.log 2>&1
./admin-swap.sh rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm >> logs/s703-swap997.log 2>&1
for vm in e2e-l4-uc e2e-l4-us; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
echo "p10 65 $(date -u +%FT%TZ)"
./s65.sh base-main-4591e95 rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4base65.fc41.noarch.rpm > logs/s65-base.log 2>&1
./s65.sh pr65 rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41.noarch.rpm > logs/s65-pr65.log 2>&1
source ./lib.sh
( flock -x 9; rpm -Uvh --oldpackage --replacepkgs --quiet rpms/stock/qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch.rpm; systemctl restart qubesd ) 9>/root/completion-20261212/L4/.qubesd.lock
echo "$(date -u +%FT%TZ) L4 restored $(rpm -q qubes-usb-proxy-dom0)" >> /root/e2e/SWAP.log
for vm in e2e-l4-uf e2e-l4-ub; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
echo "p10 end $(date -u +%FT%TZ)"
