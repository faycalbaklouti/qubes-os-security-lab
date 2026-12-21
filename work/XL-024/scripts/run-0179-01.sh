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
xl dmesg | grep -iE 'Xen version|Command line' | head -n 5

cd /opt/xtf
for run in 1 2 3; do
    echo "=== RUN $run ==="
    xl debug-keys k
    sleep 0.2
    (
        for _ in $(seq 1 1500); do
            /bin/true
        done
    ) &
    p1=$!
    (
        for _ in $(seq 1 1500); do
            /bin/true
        done
    ) &
    p2=$!
    ./xtf-runner --results-mode=logfile test-pv64-xl024-memcycle
    wait "$p1" "$p2" || true
    xl debug-keys K
    sleep 0.2
    xl dmesg | grep 'XL024-0179-01' | tail -n 12
done

echo "=== NORMAL-USE CHECK ==="
./xtf-runner --results-mode=logfile test-pv64-example
./xtf-runner --results-mode=logfile test-hvm64-example
