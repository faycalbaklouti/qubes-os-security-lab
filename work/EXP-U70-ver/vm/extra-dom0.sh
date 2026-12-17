#!/bin/bash
set -u
echo "=== EXP-U70-ver targeted-stock date=$(date -u +%FT%TZ)"
echo "dom0_kernel=$(uname -r) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
insmod /root/ver_probe-stock.ko

echo "--- TEST A: GUEST 0xdeadc0de MMIO WRITE INTO ALIASED DOM0 RAM PAGE + 3/3 KICKS ---"
sed -e "s/e2e-ver-idle/e2e-ver-filler/" -e "s/^memory = .*/memory = 256/" /root/guest-idle.cfg > /root/guest-filler.cfg
xl create -p /root/guest-filler.cfg > /dev/null 2>&1
xl create -p /root/guest-mmio.cfg > /dev/null 2>&1
DOMID=$(xl domid e2e-ver-mmio)
rm -f /tmp/vi.in
mkfifo /tmp/vi.in
/root/ver_ioreq "$DOMID" 2 3 < /tmp/vi.in > /tmp/vi.out 2>&1 &
VP=$!
exec 3> /tmp/vi.in
for i in $(seq 1 50); do grep -q -E '^ASSIGNED|FAIL' /tmp/vi.out && break; sleep 0.2; done
TARGET=$(dmesg | grep ver_user | tail -1 | grep -o 'user_pte_mfn=0x[0-9a-f]*' | cut -d= -f2)
echo "TARGET_MFN=$TARGET"
xl unpause "$DOMID"
for i in $(seq 1 500); do grep -q -E 'WAITING_FOR_ENTER|FAIL' /tmp/vi.out && break; sleep 0.25; done
cat /tmp/vi.out
echo "--- GUEST CONSOLE (last 30 lines) ---"
tail -30 /var/log/xen/console/guest-e2e-ver-mmio.log 2>/dev/null || true
echo "--- DOM0 DIRECT-MAP PAGE CONTENTS AFTER GUEST 0xdeadc0de WRITE ---"
echo "$TARGET" > /sys/kernel/debug/ver_pfn && dmesg | grep ver_pfn | tail -1
grep -E 'present=|MISMATCH' /sys/kernel/debug/ver_scan
echo > /proc/self/fd/3
exec 3>&-
wait $VP
xl destroy "$DOMID"
xl destroy e2e-ver-filler
sleep 2

echo "--- TEST B: I_MMAP BST ORDER & SUBTREE_LAST CORRUPTION ---"
sed -e "s/e2e-ver-idle/e2e-ver-immap/" /root/guest-idle.cfg > /root/guest-immap.cfg
xl create -p /root/guest-immap.cfg > /dev/null 2>&1
IDOM=$(xl domid e2e-ver-immap)
/root/ver_immap "$IDOM"
dmesg | grep -E 'ver_immap' | tail -20
xl destroy "$IDOM"

echo "--- TEST C: GNTDEV 32-BIT SHIFT OVERFLOW (commit 1abce737b99d) ---"
echo "gntdev limit=$(cat /sys/module/xen_gntdev/parameters/limit 2>/dev/null || echo builtin)"
/root/ver_gntdev_shift
echo "=== END targeted-stock"
