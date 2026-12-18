#!/bin/bash
# Remove everything the capture-kit rerun created on this machine.
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218 || exit 1
BID=$(cat /proc/sys/kernel/random/boot_id)
exec 9>/root/e2e/LOCK
flock -w 900 9 || { echo LOCKFAIL; exit 3; }
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START (kit-rerun-cleanup): removing e2e-tbf-dvm, e2e-tbf-ws and the whonix-workstation-18 template, and the run folder (boot_id $BID)" >> /root/e2e/SWAP.log
for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dvm" {print $1}'); do qvm-kill "$d"; qvm-remove -f "$d"; done
qvm-shutdown --wait --timeout 120 e2e-tbf-ws whonix-workstation-18 2>/dev/null
qvm-remove -f e2e-tbf-dvm
qvm-remove -f e2e-tbf-ws
qvm-template remove -y whonix-workstation-18 2>&1 | tail -2
echo "left: $(qvm-ls --raw-data --fields name | grep -cE 'tbf|whonix') qubes, $(lvs --noheadings -o lv_name qubes_dom0 2>/dev/null | grep -cE 'tbf|whonix') volumes"
echo "rpmV: $(rpm -V qubes-core-dom0 qubes-gui-daemon qubes-core-admin-client qubes-core-admin-addon-whonix 2>&1 | tr '\n' ' ')"
echo "screen: $(DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority xrandr 2>/dev/null | grep -o 'current [0-9]* x [0-9]*')"
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 END (kit-rerun-cleanup): lane qubes and the whonix-workstation-18 template removed, run folder removed next, LOCK released (boot_id $BID)" >> /root/e2e/SWAP.log
echo CLEANUP-DONE
