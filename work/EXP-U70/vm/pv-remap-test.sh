#!/bin/bash
set -u
ARM=${1:-unknown}
echo "=== PV remap test arm=$ARM date=$(date -u +%FT%TZ)"
echo "dom0_kernel=$(uname -r) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E '^(xen_version|xen_extra|xen_changeset|total_memory|free_memory|nr_cpus)'
grep -E '^MemTotal' /proc/meminfo
lsmod | grep -q pvremap_probe || insmod /root/pvremap_probe.ko
echo "--- scan before (no ioeventfd)"
grep -E 'xen_p2m_size|present=|MISMATCH' /sys/kernel/debug/pvremap_scan
xl create -p /root/guest-idle.cfg > /dev/null 2>&1
DOMID=$(xl domid e2e-exp-u70-idle)
echo "guest e2e-exp-u70-idle domid=$DOMID (paused, PVH)"
rm -f /tmp/pvioreq.in
mkfifo /tmp/pvioreq.in
/root/pvioreq "$DOMID" 2 0 < /tmp/pvioreq.in > /tmp/pvioreq.out 2>&1 &
PV=$!
exec 3> /tmp/pvioreq.in
for i in $(seq 1 50); do grep -q -E 'WAITING_FOR_ENTER|FAIL' /tmp/pvioreq.out && break; sleep 0.2; done
cat /tmp/pvioreq.out
echo "--- probe of the ioreq mapping (machine frame behind the user mapping, and dom0's direct-map entry for the pseudo-physical frame with that number)"
dmesg | grep pvremap_user | tail -2
echo "--- scan after ioeventfd assign"
grep -E 'present=|MISMATCH' /sys/kernel/debug/pvremap_scan
echo > /proc/self/fd/3
exec 3>&-
wait $PV
cat /tmp/pvioreq.out | grep -E 'DEASSIGNED|CLEANED_UP|failed'
echo "--- scan after deassign and ioreq server destroy"
grep -E 'present=|MISMATCH' /sys/kernel/debug/pvremap_scan
xl destroy "$DOMID"
sleep 3
echo "--- xl list after xl destroy"
xl list
echo "--- dom0 kernel messages since boot (warnings, oops)"
dmesg | grep -E 'WARNING|BUG:|Oops|general protection|KFENCE|corruption|ODEBUG|circular|privcmd|ioeventfd' | tail -20
echo "=== end arm=$ARM"
