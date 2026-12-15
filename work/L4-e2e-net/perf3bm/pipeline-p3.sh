#!/bin/bash
# L4 lane on bare-metal perf3bm (KSM off): remaining agent PR runs + dom0 swaps for #997 and #65
cd /root/e2e/L4
export BASET=fedora-44-xfce
mkdir -p logs
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)" > logs/BOOT_ID
for p in 705 706 709 703; do
  echo "tpl $p $(date -u +%FT%TZ)"; ./mktpl.sh e2e-l4-t$p rpms/rpm-pr$p > logs/mktpl-t$p.log 2>&1; tail -n 1 logs/mktpl-t$p.log
done
echo "705 $(date -u +%FT%TZ)"
./s705.sh stock fedora-44-xfce > logs/s705-stock.log 2>&1
grep -q MKTPL_DONE logs/mktpl-t705.log && ./s705.sh pr705 e2e-l4-t705 > logs/s705-pr705.log 2>&1
echo "706 $(date -u +%FT%TZ)"
./s706.sh stock fedora-44-xfce > logs/s706-stock.log 2>&1
grep -q MKTPL_DONE logs/mktpl-t706.log && ./s706.sh pr706 e2e-l4-t706 > logs/s706-pr706.log 2>&1
echo "709 $(date -u +%FT%TZ)"
./s709.sh stock fedora-44-xfce > logs/s709-stock.log 2>&1
grep -q MKTPL_DONE logs/mktpl-t709.log && ./s709.sh pr709 e2e-l4-t709 > logs/s709-pr709.log 2>&1
echo "703/997 $(date -u +%FT%TZ)"
if grep -q MKTPL_DONE logs/mktpl-t703.log; then
  exec 8>/root/e2e/LOCK; flock 8
  export LOCALDNS=1 SNET=
  ./s703.sh stock-dom0 e2e-l4-t703 > logs/s703-stockdom0.log 2>&1
  echo "$(date -u +%FT%TZ) L4 START swap qubes-core-dom0 -> l4pr997 (90-default.policy only)" >> /root/e2e/SWAP.log
  ./admin-swap.sh rpms/rpm-admin-pr997/qubes-core-dom0-*.rpm > logs/s703-swap997.log 2>&1
  ./s703.sh pr997-dom0 e2e-l4-t703 > logs/s703-pr997dom0.log 2>&1
  ./admin-swap.sh rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm >> logs/s703-swap997.log 2>&1
  echo "$(date -u +%FT%TZ) L4 END restored $(rpm -q qubes-core-dom0), rpm -V: [$(rpm -V qubes-core-dom0 | tr '\n' ' ')]" >> /root/e2e/SWAP.log
  for vm in e2e-l4-uc e2e-l4-us; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
  echo "65 $(date -u +%FT%TZ)"
  echo "$(date -u +%FT%TZ) L4 START swap qubes-usb-proxy-dom0 -> main 4591e95 / #65 builds" >> /root/e2e/SWAP.log
  ./s65.sh base-main-4591e95 rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4base65.fc41.noarch.rpm > logs/s65-base.log 2>&1
  ./s65.sh pr65 rpms/usb/qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41.noarch.rpm > logs/s65-pr65.log 2>&1
  source ./lib.sh
  ( flock -x 9; rpm -Uvh --oldpackage --replacepkgs --quiet rpms/stock/qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch.rpm; systemctl restart qubesd ) 9>/root/e2e/L4/.qubesd.lock
  waitqubesd
  echo "$(date -u +%FT%TZ) L4 END restored $(rpm -q qubes-usb-proxy-dom0), rpm -V: [$(rpm -V qubes-usb-proxy-dom0 | tr '\n' ' ')]" >> /root/e2e/SWAP.log
  for vm in e2e-l4-uf e2e-l4-ub; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
  flock -u 8
fi
echo "p3 end $(date -u +%FT%TZ)"
