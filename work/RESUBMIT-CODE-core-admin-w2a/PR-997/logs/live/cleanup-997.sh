#!/bin/bash
# Remove this lane's qubes and policy files. usage: cleanup-997.sh
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib.sh
for vm in e2e-w2a-uc e2e-w2a-us e2e-w2a-t703; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
rm -f /etc/qubes/policy.d/30-e2e-w2a-udp.policy /etc/qubes/policy.d/95-e2e-w2a-wildcard.policy
echo "qubes of this lane left: $(qvm-ls --raw-list | grep -c '^e2e-w2a')"; echo "policy files of this lane left: $(ls /etc/qubes/policy.d/ | grep -c e2e-w2a)"
rpm -q qubes-core-dom0; rpm -V qubes-core-dom0 | grep -v "^.......T" | head -5; echo "[rpm -V end]"
echo "$(ts) $LANE END: qubes e2e-w2a-* removed, $(rpm -q qubes-core-dom0)" >> /root/e2e/SWAP.log
