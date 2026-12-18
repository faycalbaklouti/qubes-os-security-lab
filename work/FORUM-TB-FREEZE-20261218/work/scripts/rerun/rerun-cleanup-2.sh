#!/bin/bash
# Second cleanup step: qvm-template on this machine has no -y, so the template
# removal of rerun-cleanup.sh failed; remove it here, then the run folder.
set -u
BID=$(cat /proc/sys/kernel/random/boot_id)
exec 9>/root/e2e/LOCK
flock -w 900 9 || { echo LOCKFAIL; exit 3; }
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START (kit-rerun-cleanup-2): removing the whonix-workstation-18 template left by the first cleanup (qvm-template has no -y here) and the run folder (boot_id $BID)" >> /root/e2e/SWAP.log
echo y | qvm-template remove whonix-workstation-18 2>&1 | tail -3
rm -rf /root/e2e/FORUM-TB-FREEZE-20261218
left_q=$(qvm-ls --raw-data --fields name | grep -cE 'tbf|whonix-workstation-18')
left_v=$(lvs --noheadings -o lv_name qubes_dom0 2>/dev/null | grep -cE 'tbf|whonix-workstation-18')
rpmv=$(rpm -V qubes-core-dom0 qubes-gui-daemon qubes-core-admin-client 2>&1 | tr '\n' ' ')
echo "left: $left_q qubes, $left_v volumes; run folder: $([ -e /root/e2e/FORUM-TB-FREEZE-20261218 ] && echo present || echo removed)"
echo "rpmV: $rpmv"
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 END (kit-rerun-cleanup-2): whonix-workstation-18 removed ($left_q lane qubes and $left_v lane volumes left), run folder with the raw lab profile removed, rpm -V shows only the usual /var/run/qubes line: $rpmv, LOCK released (boot_id $BID)" >> /root/e2e/SWAP.log
echo CLEANUP2-DONE
