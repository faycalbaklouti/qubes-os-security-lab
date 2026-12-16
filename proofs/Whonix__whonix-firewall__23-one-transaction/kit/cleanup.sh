#!/bin/bash
## dom0, root: remove everything the run created.
set -u
qvm-kill test-ws 2>/dev/null; qvm-kill test-gw 2>/dev/null; sleep 3
qvm-remove -f test-ws; qvm-remove -f test-gw
rm -f /etc/qubes/policy.d/09-test.policy
for vm in sys-firewall sys-net; do qvm-run --no-gui -p -u root $vm 'pkill -f "tcpdump.*run/kit" ; rm -rf /run/kit; echo "kit removed in $(hostname)"' < /dev/null; done
left=$(qvm-ls --raw-list | grep -c -E "^test-(gw|ws)$")
rm -rf /root/kit
echo "$(date -u +%FT%TZ) END: throwaway qubes test-gw and test-ws removed (left: $left), /etc/qubes/policy.d/09-test.policy and /root/kit removed, /run/kit removed in sys-firewall and sys-net; templates and dom0 packages unchanged (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
tail -1 /root/e2e/SWAP.log
