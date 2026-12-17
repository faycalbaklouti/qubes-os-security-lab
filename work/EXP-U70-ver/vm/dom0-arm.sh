#!/bin/bash
set -u
ARM=${1:-stock}
MODTAG=${2:-stock}
EXTRA=${3:-0}
echo "=== EXP-U70-ver arm=$ARM mod=$MODTAG date=$(date -u +%FT%TZ)"
echo "dom0_kernel=$(uname -r) build=\"$(uname -v)\" boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E '^(xen_version|xen_extra|total_memory|free_memory|nr_cpus)'
rpm -q xen-hypervisor
insmod "/root/ver_probe-${MODTAG}.ko"

if [ "$EXTRA" = "1" ]; then
	echo "--- FINDING-02 LIVE KERNEL CHECK (vring_transport_features) ---"
	cat /sys/kernel/debug/ver_virtio
fi

echo "--- FINDING-01 SCAN BEFORE ---"
grep -E 'xen_p2m_size|present=|MISMATCH' /sys/kernel/debug/ver_scan

sed -e "s/e2e-ver-idle/e2e-ver-filler/" -e "s/^memory = .*/memory = 256/" /root/guest-idle.cfg > /root/guest-filler.cfg
xl create -p /root/guest-filler.cfg > /dev/null 2>&1
xl create -p /root/guest-mmio.cfg > /dev/null 2>&1
DOMID=$(xl domid e2e-ver-mmio)
echo "guest e2e-ver-mmio domid=$DOMID (PVH, paused with 256 MiB filler)"

rm -f /tmp/vi.in
mkfifo /tmp/vi.in
VER_PAUSE=1 /root/ver_ioreq "$DOMID" 2 3 < /tmp/vi.in > /tmp/vi.out 2>&1 &
VP=$!
exec 3> /tmp/vi.in
for i in $(seq 1 50); do grep -q -E 'MAPPED_PAUSED|FAIL' /tmp/vi.out && break; sleep 0.2; done
echo "--- BEFORE ASSIGN ---"
dmesg | grep ver_user | tail -1
TARGET=$(dmesg | grep ver_user | tail -1 | grep -o 'user_pte_mfn=0x[0-9a-f]*' | cut -d= -f2)
echo "TARGET_MFN=$TARGET"
echo "$TARGET" > /sys/kernel/debug/ver_fill && dmesg | grep ver_fill | tail -1

echo go > /proc/self/fd/3
for i in $(seq 1 50); do grep -q -E '^ASSIGNED|FAIL' /tmp/vi.out && break; sleep 0.2; done
xl unpause "$DOMID"
for i in $(seq 1 800); do grep -q -E 'WAITING_FOR_ENTER|FAIL' /tmp/vi.out && break; sleep 0.25; done
cat /tmp/vi.out
echo "--- GUEST CONSOLE ---"
grep -a -E 'VER_GUEST|NOTIFY_WRITTEN|GUEST_WROTE_PAYLOAD' /var/log/xen/console/guest-e2e-ver-mmio.log 2>/dev/null | head -10

echo "--- AFTER ASSIGN + GUEST MMIO PAYLOAD (0xdeadc0de) ---"
echo "$TARGET" > /sys/kernel/debug/ver_pfn && dmesg | grep ver_pfn | tail -1
grep -E 'present=|MISMATCH' /sys/kernel/debug/ver_scan

echo "--- ALLOCATE ANONYMOUS PAGE AT TARGET PFN ---"
/root/ver_alloc "$TARGET" 4500

echo "--- DIRECT-MAP ENTRY AFTER ALLOCATION ---"
echo "$TARGET" > /sys/kernel/debug/ver_pfn && dmesg | grep ver_pfn | tail -1

echo > /proc/self/fd/3
exec 3>&-
wait $VP
grep -E 'MARKER_AFTER|DEASSIGNED|CLEANED_UP|failed' /tmp/vi.out

echo "--- SCAN AFTER DEASSIGN AND SERVER DESTROY ---"
grep -E 'present=|MISMATCH' /sys/kernel/debug/ver_scan
echo "$TARGET" > /sys/kernel/debug/ver_pfn && dmesg | grep ver_pfn | tail -1

xl destroy "$DOMID"
xl destroy e2e-ver-filler
sleep 3
echo "--- XL LIST AFTER XL DESTROY ---"
xl list

echo "--- I_MMAP INTERVAL TREE CHECK (two privcmd MAP_SHARED VMAs + mmap_resource) ---"
sed -e "s/e2e-ver-idle/e2e-ver-immap/" /root/guest-idle.cfg > /root/guest-immap.cfg
xl create -p /root/guest-immap.cfg > /dev/null 2>&1
IDOM=$(xl domid e2e-ver-immap)
/root/ver_immap "$IDOM"
dmesg | grep -E 'ver_immap|DEBUG_VM|rb_subtree|WARNING|BUG:' | tail -25
xl destroy "$IDOM"

if [ "$EXTRA" = "1" ]; then
	echo "--- GNTDEV 32-BIT SHIFT OVERFLOW CHECK (commit 1abce737b99d) ---"
	echo "gntdev limit=$(cat /sys/module/xen_gntdev/parameters/limit 2>/dev/null || echo builtin)"
	/root/ver_gntdev_shift
	dmesg | grep -E 'UBSAN|shift|gntdev' | tail -25
fi

echo "--- KERNEL WARNINGS/UBSAN/BUGS SUMMARY ---"
dmesg | grep -E 'WARNING|BUG:|Oops|UBSAN|KFENCE|corruption|ver_immap_summary' | tail -30
echo "=== END arm=$ARM"
