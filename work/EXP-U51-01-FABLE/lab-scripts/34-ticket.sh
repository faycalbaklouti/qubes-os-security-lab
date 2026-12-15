#!/bin/bash
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
cd /root/gui-permissions-test
rpm -q qubes-mgmt-salt-dom0-virtual-machines
grep -c '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-rwx
qvm-check -q sys-gui 2>/dev/null && echo "sys-gui exists before the run" || echo "no sys-gui before the run"
bash ./ticket-steps.sh > ticket-steps.log 2>&1; echo "steps rc=$?"
bash ./ticket-steps.sh cleanup > ticket-cleanup-1.log 2>&1; tail -n 1 ticket-cleanup-1.log
bash ./ticket-steps.sh ro-first > ro-first.log 2>&1; echo "ro-first rc=$?"
bash ./ticket-steps.sh cleanup > ticket-cleanup-2.log 2>&1; tail -n 1 ticket-cleanup-2.log
diff orig/admin-global-rwx /etc/qubes/policy.d/include/admin-global-rwx && diff orig/admin-global-ro /etc/qubes/policy.d/include/admin-global-ro && diff orig/admin-local-rwx /etc/qubes/policy.d/include/admin-local-rwx && diff orig/sys-gui.sls /srv/pillar/base/qvm/sys-gui.sls && echo "policy and pillar as shipped"
qvm-ls --no-spinner --fields NAME,STATE | grep -E "sys-gui|^test " || echo "no sys-gui, no test qube"
echo TICKET_DONE
date -u +%FT%TZ
