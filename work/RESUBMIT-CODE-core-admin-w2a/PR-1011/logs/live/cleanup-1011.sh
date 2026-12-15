#!/bin/bash
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib.sh
for vm in $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep '|e2e-w2a-dvm$' | cut -d'|' -f1); do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
for vm in e2e-w2a-b e2e-w2a-x2 e2e-w2a-x3 e2e-w2a-a e2e-w2a-dvm e2e-w2a-x e2e-w2a-y e2e-w2a-fw e2e-w2a-net; do
  qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1
done
rm -f $HD/qubes.xml.before
echo "qubes of this lane left: $(qvm-ls --raw-list | grep -c '^e2e-w2a')"
rpm -q qubes-core-dom0; rpm -V qubes-core-dom0 | head -5; echo "[rpm -V end]"
echo "$(ts) $LANE END: qubes e2e-w2a-* removed, $(rpm -q qubes-core-dom0)" >> /root/e2e/SWAP.log
