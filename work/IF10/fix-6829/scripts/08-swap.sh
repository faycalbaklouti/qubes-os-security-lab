#!/bin/bash
# IF10: swap qubes-core-dom0 between the patched build and the signed stock package, under /root/e2e/LOCK
MODE=${1:?patched|stock}
D=/root/completion-20261212/IF10
exec > >(tee -a $D/swap-$MODE.log) 2>&1
mkdir -p /root/e2e; exec 9>/root/e2e/LOCK; flock 9
echo "== swap to $MODE $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "$(date -u +%FT%TZ) IF10 qubes-core-dom0 swap to $MODE: start (from $(rpm -q qubes-core-dom0))" >> /root/e2e/SWAP.log
echo "before: $(rpm -q qubes-core-dom0)"
case $MODE in
  patched) f=$D/rpms/qubes-core-dom0-4.3.53-2.if10.fc41.noarch.rpm; sha256sum $f; rpm -Uvh $f ;;
  stock)   f=$D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm; sha256sum $f; rpm -K $f && rpm -Uvh --oldpackage $f ;;
esac
echo "rpm exit $?"
systemctl restart qubesd; sleep 3
for i in $(seq 1 30); do qvm-ls >/dev/null 2>&1 && break; sleep 2; done
echo "qubesd: $(systemctl is-active qubesd); after: $(rpm -q qubes-core-dom0)"
echo "guard lines in the installed net.py: $(grep -c 'network card would stay' /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py)"
rpm -V qubes-core-dom0 > $D/rpmV-after-$MODE.txt; echo "rpm -V: $(wc -l < $D/rpmV-after-$MODE.txt) lines, non-pycache: $(grep -v __pycache__ $D/rpmV-after-$MODE.txt | tr '\n' ' ')"
echo "$(date -u +%FT%TZ) IF10 qubes-core-dom0 swap to $MODE: done ($(rpm -q qubes-core-dom0))" >> /root/e2e/SWAP.log
echo "== swap end $(date -u +%FT%TZ)"
