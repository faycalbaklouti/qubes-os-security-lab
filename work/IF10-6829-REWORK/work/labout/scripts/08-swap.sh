#!/bin/bash
# IF10-6829-REWORK: install one qubes-core-dom0 build under /root/e2e/LOCK and restart qubesd
MODE=${1:?stock|fix|revert|held}
. /root/completion-20261212/IF10-6829-REWORK/scripts/common.sh
case $MODE in
  stock)  f=$D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm ;;
  fix)    f=$D/rpms/qubes-core-dom0-4.3.53-2.if10rwfix.fc41.noarch.rpm ;;
  revert) f=$D/rpms/qubes-core-dom0-4.3.53-3.if10rwrevert.fc41.noarch.rpm ;;
  held)   f=$D/rpms/qubes-core-dom0-4.3.53-4.if10rwheld.fc41.noarch.rpm ;;
  *) echo "unknown mode $MODE"; exit 2 ;;
esac
mkdir -p $D/logs /root/e2e
exec > >(tee -a $D/logs/swap.log) 2>&1
exec 9>/root/e2e/LOCK; flock 9
echo "== swap to $MODE $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "$(date -u +%FT%TZ) IF10-6829-REWORK qubes-core-dom0 swap to $MODE: start (from $(rpm -q qubes-core-dom0))" >> /root/e2e/SWAP.log
echo "before: $(rpm -q qubes-core-dom0)"
sha256sum $f
if [ $MODE = stock ]; then rpm -K $f; fi
rpm -Uvh --oldpackage --replacepkgs $f
echo "rpm exit $?"
systemctl restart qubesd
for i in $(seq 1 60); do qvm-ls >/dev/null 2>&1 && break; sleep 2; done
echo "qubesd $(systemctl is-active qubesd); after: $(rpm -q qubes-core-dom0)"
echo "installed net.py: $(grep -c 'def check_netvm_change' $NETPY) check_netvm_change, $(grep -c 'network card would stay' $NETPY) emulated-card refusal; app.py first pass: $(grep -c 'vm.check_netvm_change(newvalue)' ${NETPY%vm/mix/net.py}app.py)"
rpm -V qubes-core-dom0 > $D/logs/rpmV-$MODE.txt
echo "rpm -V: $(grep -vc __pycache__ $D/logs/rpmV-$MODE.txt) lines outside __pycache__: $(grep -v __pycache__ $D/logs/rpmV-$MODE.txt | tr '\n' ' ')"
echo "$(date -u +%FT%TZ) IF10-6829-REWORK qubes-core-dom0 swap to $MODE: done ($(rpm -q qubes-core-dom0))" >> /root/e2e/SWAP.log
echo "== swap end $(date -u +%FT%TZ)"
