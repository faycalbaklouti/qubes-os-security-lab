#!/bin/bash
# Remove the test's qubes and policy files. usage: cleanup-997.sh
source /root/test/lib.sh
for vm in client server test-template; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
rm -f /etc/qubes/policy.d/30-test-udp.policy /etc/qubes/policy.d/95-test-wildcard.policy
echo "qubes of the test left: $(qvm-ls --raw-list | grep -c '^test')"; echo "policy files of the test left: $(ls /etc/qubes/policy.d/ | grep -c test)"
rpm -q qubes-core-dom0; rpm -V qubes-core-dom0 | grep -v "^.......T" | head -5; echo "[rpm -V end]"
echo "$(ts) $LANE END: qubes test-* removed, $(rpm -q qubes-core-dom0)" >> /root/shared/SWAP.log
