#!/bin/bash
# K4: run J4's cleanup inside the lock (J4's queued run3b waiter was stopped: its pdf after-run is superseded by K4 runP/runP3).
cd /root/e2e/J4
{
echo "lock taken $(date -u)"
./cleanup.sh
echo "verify: qubes $(qvm-ls --raw-list | grep -c '^e2e-j4'), LVs $(lvs --noheadings -o lv_name qubes_dom0 | grep -c 'e2e-j4'), policy file $(ls /etc/qubes/policy.d/30-e2e-j4-split-ssh.policy 2>/dev/null | wc -l)"
echo "lock released $(date -u)"
} > /root/e2e/K4/j4-cleanup.log 2>&1
[ "$(qvm-ls --raw-list | grep -c '^e2e-j4')" = 0 ] && date -u > /root/e2e/J4/DONE
