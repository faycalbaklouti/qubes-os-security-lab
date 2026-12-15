#!/bin/bash
# L4 lane pipeline part 2 (after pipeline.sh): #706 and #703/#997.
cd /root/completion-20261212/L4
waittpl() { while ! grep -q "MKTPL_DONE" logs/mktpl-$1.log 2>/dev/null; do [ -f logs/trackA.done ] && return 1; sleep 30; done; }
while [ ! -f logs/trackB.done ]; do sleep 60; done
echo "p2 start $(date -u +%FT%TZ)"
./s706.sh stock fedora-44-xfce > logs/s706-stock.log 2>&1
waittpl t706 && ./s706.sh pr706 e2e-l4-t706 > logs/s706-pr706.log 2>&1
if waittpl t703; then
  exec 8>/root/e2e/LOCK; flock 8
  ./s703.sh stock-dom0 e2e-l4-t703 > logs/s703-stockdom0.log 2>&1
  ./admin-swap.sh rpms/rpm-admin-pr997/qubes-core-dom0-*.rpm > logs/s703-swap997.log 2>&1
  ./s703.sh pr997-dom0 e2e-l4-t703 > logs/s703-pr997dom0.log 2>&1
  ./admin-swap.sh rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm >> logs/s703-swap997.log 2>&1
  flock -u 8
  for vm in e2e-l4-uc e2e-l4-us; do qvm-kill $vm; qvm-remove -f $vm; done >/dev/null 2>&1
fi
echo "p2 end $(date -u +%FT%TZ)"
