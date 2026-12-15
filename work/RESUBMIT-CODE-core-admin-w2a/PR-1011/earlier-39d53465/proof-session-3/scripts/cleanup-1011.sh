#!/bin/bash
source /root/test/lib.sh
for vm in $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep '|test-dvm$' | cut -d'|' -f1); do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
for vm in work-clone pair-a2 pair-a3 work test-dvm pair-a pair-b test-fw test-net; do
  qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1
done
rm -f $HD/qubes.xml.before
echo "qubes of the test left: $(qvm-ls --raw-list | grep -c '^test')"
rpm -q qubes-core-dom0; rpm -V qubes-core-dom0 | head -5; echo "[rpm -V end]"
echo "$(ts) $LANE END: qubes test-* removed, $(rpm -q qubes-core-dom0)" >> /root/shared/SWAP.log
