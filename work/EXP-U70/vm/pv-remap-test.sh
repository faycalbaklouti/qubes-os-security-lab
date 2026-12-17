#!/bin/bash
set -u
ARM=${1:-unknown}
FILLER_MB=${FILLER_MB:-256}
KICKS=${KICKS:-3}
echo "=== PV remap test arm=$ARM date=$(date -u +%FT%TZ)"
echo "dom0_kernel=$(uname -r) build=\"$(uname -v)\" boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E '^(xen_version|xen_extra|total_memory|free_memory|nr_cpus)'
rpm -q xen-hypervisor
lsmod | grep -q pvremap_probe || insmod /root/pvremap_probe.ko
if [ "$FILLER_MB" != 0 ]; then
	sed -e "s/e2e-exp-u70-idle/e2e-exp-u70-filler/" -e "s/^memory = .*/memory = $FILLER_MB/" /root/guest-idle.cfg > /root/guest-filler.cfg
	xl create -p /root/guest-filler.cfg > /dev/null 2>&1
	echo "filler guest created paused with ${FILLER_MB} MiB to use up Xen's free memory above 2 GiB"
	xl debug-keys H
	xl dmesg | grep -E 'heap\[node=0\]\[zone=(19|21|22)\]' | tail -3
fi
echo "--- scan before (no ioeventfd)"
grep -E 'xen_p2m_size|present=|MISMATCH' /sys/kernel/debug/pvremap_scan
xl create -p /root/guest-mmio.cfg > /dev/null 2>&1
DOMID=$(xl domid e2e-exp-u70-mmio)
echo "guest e2e-exp-u70-mmio domid=$DOMID (PVH, created paused)"
rm -f /tmp/pvioreq.in
mkfifo /tmp/pvioreq.in
/root/pvioreq "$DOMID" 2 "$KICKS" < /tmp/pvioreq.in > /tmp/pvioreq.out 2>&1 &
PV=$!
exec 3> /tmp/pvioreq.in
for i in $(seq 1 50); do grep -q -E 'ASSIGNED|FAIL' /tmp/pvioreq.out && break; sleep 0.2; done
xl unpause "$DOMID"
for i in $(seq 1 800); do grep -q -E 'WAITING_FOR_ENTER|FAIL' /tmp/pvioreq.out && break; sleep 0.25; done
cat /tmp/pvioreq.out
echo "--- guest console"
grep -a -E 'EXPU70_GUEST_UP|NOTIFY_WRITTEN' /var/log/xen/console/guest-e2e-exp-u70-mmio.log 2>/dev/null | head -5
echo "--- probe of the ioreq mapping"
dmesg | grep pvremap_user | tail -2
TARGET=$(dmesg | grep pvremap_user | tail -2 | grep -o 'user_pte_mfn=0x[0-9a-f]*' | tail -1 | cut -d= -f2)
echo "--- scan after ioeventfd assign"
grep -E 'present=|MISMATCH' /sys/kernel/debug/pvremap_scan
echo > /proc/self/fd/3
exec 3>&-
wait $PV
grep -E 'DEASSIGNED|CLEANED_UP|failed' /tmp/pvioreq.out
echo "--- scan after deassign and ioreq server destroy"
grep -E 'present=|MISMATCH' /sys/kernel/debug/pvremap_scan
if [ -n "$TARGET" ]; then
	echo "$TARGET" > /sys/kernel/debug/pvremap_pfn
	echo "--- direct-map entry for pfn $TARGET after cleanup"
	dmesg | grep pvremap_pfn | tail -1
fi
xl destroy "$DOMID"
[ "$FILLER_MB" != 0 ] && xl destroy e2e-exp-u70-filler
sleep 3
echo "--- xl list after xl destroy"
xl list
echo "--- dom0 kernel messages (warnings, oops) since boot"
dmesg | grep -E 'WARNING|BUG:|Oops|general protection|KFENCE|corruption|ODEBUG|circular|privcmd|ioeventfd' | tail -20
echo "=== end arm=$ARM"
