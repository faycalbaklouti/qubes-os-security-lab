#!/bin/bash
set -u
ARM=${1:-unknown}
echo "=== PV alias harm test arm=$ARM date=$(date -u +%FT%TZ)"
echo "dom0_kernel=$(uname -r) build=\"$(uname -v)\" boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q xen-hypervisor
lsmod | grep -q pvremap_probe || insmod /root/pvremap_probe.ko
sed -e "s/e2e-exp-u70-idle/e2e-exp-u70-filler/" -e "s/^memory = .*/memory = 256/" /root/guest-idle.cfg > /root/guest-filler.cfg
xl create -p /root/guest-filler.cfg > /dev/null 2>&1
xl create -p /root/guest-mmio.cfg > /dev/null 2>&1
DOMID=$(xl domid e2e-exp-u70-mmio)
echo "guest e2e-exp-u70-mmio domid=$DOMID (PVH, paused); filler guest uses up Xen's free memory above 2 GiB"
rm -f /tmp/pvioreq.in
mkfifo /tmp/pvioreq.in
PVIOREQ_PAUSE=1 /root/pvioreq "$DOMID" 2 3 < /tmp/pvioreq.in > /tmp/pvioreq.out 2>&1 &
PV=$!
exec 3> /tmp/pvioreq.in
for i in $(seq 1 50); do grep -q -E 'MAPPED_WAITING_BEFORE_ASSIGN|FAIL' /tmp/pvioreq.out && break; sleep 0.2; done
TARGET=$(dmesg | grep 'pvremap_user: uva=' | tail -1 | grep -o 'user_pte_mfn=0x[0-9a-f]*' | cut -d= -f2)
echo "--- before assign: ioreq machine frame $TARGET; dom0's direct-map entry for pfn $TARGET"
dmesg | grep pvremap_user | tail -2
echo "$TARGET" > /sys/kernel/debug/pvremap_fill && dmesg | grep pvremap_fill | tail -1
echo go > /proc/self/fd/3
for i in $(seq 1 50); do grep -q -E '^ASSIGNED|FAIL' /tmp/pvioreq.out && break; sleep 0.2; done
xl unpause "$DOMID"
for i in $(seq 1 800); do grep -q -E 'WAITING_FOR_ENTER|FAIL' /tmp/pvioreq.out && break; sleep 0.25; done
grep -E '^ASSIGNED|KICKS_RECEIVED|USERSPACE_SERVED' /tmp/pvioreq.out
echo "--- after assign: dom0's direct-map entry for pfn $TARGET"
echo "$TARGET" > /sys/kernel/debug/pvremap_pfn && dmesg | grep pvremap_pfn | tail -1
echo "--- dom0 userspace allocates memory until the kernel hands it pfn $TARGET"
/root/memhog "$TARGET" 4500
echo "--- dom0's direct-map entry for pfn $TARGET after that allocation"
echo "$TARGET" > /sys/kernel/debug/pvremap_pfn && dmesg | grep pvremap_pfn | tail -1
echo > /proc/self/fd/3
exec 3>&-
wait $PV
grep -E 'MARKER_IN_IOREQ_PAGE_NOW|DEASSIGNED|CLEANED_UP' /tmp/pvioreq.out
xl destroy "$DOMID"
xl destroy e2e-exp-u70-filler
sleep 3
echo "--- xl list after xl destroy"
xl list
echo "--- dom0 kernel messages (warnings, oops) since boot"
dmesg | grep -E 'WARNING|BUG:|Oops|general protection|KFENCE|corruption|ODEBUG|circular' | tail -10
echo "=== end arm=$ARM"
