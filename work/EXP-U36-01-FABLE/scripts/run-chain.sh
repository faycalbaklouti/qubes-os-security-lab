#!/bin/bash
set -u
cd /srv/e2e/u36f
echo "CHAIN START $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
for rpm in qubes-core-dom0-4.4.1-1.main.fc41.noarch.rpm qubes-core-dom0-4.4.1-1.fix.fc41.noarch.rpm; do
  bash d0.sh put rpms/$rpm /root/deferred-template-test/$rpm || { echo "CHAIN FAILED put $rpm"; exit 1; }
done
sha256sum rpms/*.rpm
for step in "arm-1-stock.sh 1800" "swap-to-fix.sh 300" "arm-2-patched.sh 1800" "swap-to-main.sh 300" "arm-3-reverted.sh 1800"; do
  set -- $step
  bash run-step.sh $1 $2 || { echo "CHAIN FAILED $1"; exit 1; }
done
echo "CHAIN DONE $(date -u +%FT%TZ)"
