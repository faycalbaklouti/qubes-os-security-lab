#!/bin/bash
# Lane RESUBMIT-V3-unman-shaker-2: unman/shaker#38 revision d516f94, three arms (stock, fixed, reverted) end to end.
D=/root/e2e/RV3SG2; S=e2e-rv3sg2-git; FC=e2e-rv3sg2-fc; cd $D
qsd() { systemctl show qubesd -p ActiveEnterTimestamp; }
{ echo "\$ rpm -q qubes-core-dom0 qubes-core-qrexec qubes-mgmt-salt-dom0 salt"; rpm -q qubes-core-dom0 qubes-core-qrexec qubes-mgmt-salt-dom0 salt
  echo "\$ xl info | grep -E xen_version|xen_extra|sharing"; xl info | grep -E 'xen_version|xen_extra|sharing'
  echo "\$ uname -r"; uname -r; cat /etc/qubes-release; echo "qubesd: $(qsd)"
  echo "\$ sha256sum xfer/*/git-qrexec"; sha256sum xfer/*/git-qrexec; } > env.log 2>&1
./sg.sh setup > setup.log 2>&1
for q in $S $FC e2e-rv3sg2-deb; do echo "\$ qvm-prefs $q (template netvm memory maxmem vcpus)"; for p in template netvm memory maxmem vcpus; do echo "  $p=$(qvm-prefs $q $p)"; done; done >> env.log
./sg.sh apply stock > apply-stock.log 2>&1
./sg.sh repos > repos.log 2>&1
for arm in stock fixed reverted; do
  [ $arm = stock ] || ./sg.sh apply $arm > apply-$arm.log 2>&1
  echo "qubesd before $arm: $(qsd)" >> qubesd.log
  ./sg.sh test $arm > test-$arm.log 2>&1
  qvm-run -q --pass-io --no-gui -u user $FC "cat > /tmp/loop.sh" < loop.sh
  qvm-run -q --pass-io --no-gui -u user $FC "bash /tmp/loop.sh $S 15" > loop-$arm.log 2>&1
  echo "=== [$arm] $FC $(date -u +%T) UTC" | cat - loop-$arm.log > l.tmp && mv l.tmp loop-$arm.log
  qvm-run -q --pass-io --no-gui -u user $FC "cat > /tmp/anatomy.sh" < anatomy.sh
  qvm-run -q --pass-io --no-gui -u user $FC "bash /tmp/anatomy.sh $S" > anatomy-$arm.log 2>&1
  echo "qubesd after $arm: $(qsd)" >> qubesd.log
done
echo ALL-DONE > done.flag
