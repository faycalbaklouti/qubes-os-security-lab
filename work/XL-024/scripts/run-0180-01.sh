#!/bin/sh
set -eu
echo "=== META ==="
echo "hostname: $(hostname)"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "ksm: $(cat /sys/kernel/mm/ksm/run)"
echo "uname: $(uname -a)"
echo "=== XL INFO ==="
xl info
echo "=== XEN VERSION / CMDLINE ==="
xl dmesg | grep -iE 'Xen version|Command line|XPTI|PCID|INVPCID' | head -n 10

cd /opt/xtf
for run in 1 2 3; do
    echo "=== RUN $run ==="
    xl debug-keys l
    sleep 0.1
    ./xtf-runner --results-mode=logfile test-pv64-xl024-memcycle > /dev/null 2>&1 &
    bg1=$!
    sleep 0.25
    ./xtf-runner --results-mode=logfile test-pv64-pv-fsgsbase
    wait "$bg1" || true
    xl debug-keys L
    sleep 0.2
    xl dmesg | grep 'XL024-0180-01' | tail -n 10
done

echo "=== NORMAL-USE CHECK ==="
./xtf-runner --results-mode=logfile test-pv64-example
./xtf-runner --results-mode=logfile test-hvm64-example
./xtf-runner --results-mode=logfile test-pv64-pv-fsgsbase
