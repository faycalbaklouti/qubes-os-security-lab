#!/bin/sh
set -eu
echo "=== META ==="
echo "hostname: $(hostname)"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "ksm: $(cat /sys/kernel/mm/ksm/run)"
echo "uname: $(uname -a)"
echo "=== XL INFO ==="
xl info
echo "=== SPEC-CTRL BOOT LINES ==="
xl dmesg | grep -iE 'Xen version|Command line|Speculative|Hardware hints|Hardware features|Xen settings|XPTI|mwait-idle'
echo "=== BOOT SAMPLES ==="
xl dmesg | grep 'XL024-0180-02' | head -n 20
for run in 1 2 3; do
    echo "=== RUN $run ==="
    xl debug-keys j
    sleep 1
    xl debug-keys J
    sleep 0.2
    xl dmesg | grep 'XL024-0180-02' | tail -n 14
done
