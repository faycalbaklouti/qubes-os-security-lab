#!/bin/bash
set -euo pipefail

trap 'xl vcpu-pin Domain-0 all all >/dev/null 2>&1 || true' EXIT

echo "=== ENVIRONMENT ==="
date -u
hostname
echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run)"
xl info
echo "=== INITIAL XL014 COUNTERS ==="
xl debug-keys L
sleep 0.2
xl dmesg | grep -E "XL014" || true

echo ""
echo "=== SCENARIO A: UNMODIFIED UPSTREAM XTF (3 RUNS, NORMAL-USE + DEFERRED-PATH CHECK) ==="
for r in 1 2 3; do
    echo "--- Scenario A run $r ---"
    /opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
    xl debug-keys L
    sleep 0.2
    xl dmesg | grep -E "XL014" | tail -n 8
done

echo ""
echo "=== SCENARIO B: LIVE BENIGN PV64 BALLOONING ON DEDICATED pCPU 1 + CONCURRENT HVM64 CREATE + POST-CREATION NORMAL PATH (3 RUNS) ==="
xl vcpu-pin Domain-0 all 0,2,3
xl vcpu-list
cp /opt/xtf/tests/xl014-balloon/test-pv64-xl014-balloon.cfg /tmp/xl014-pv-pinned.cfg
echo 'cpus = "1"' >> /tmp/xl014-pv-pinned.cfg

for r in 1 2 3; do
    echo "--- Scenario B run $r ---"
    rm -f /var/log/xen/console/guest-test-pv64-xl014-balloon.log
    xl create -F /tmp/xl014-pv-pinned.cfg >/tmp/pv-run-$r.out 2>&1 &
    PV_PID=$!
    for _ in $(seq 1 60); do
        if grep -q "XL014-PV: decrease_reservation" /var/log/xen/console/guest-test-pv64-xl014-balloon.log 2>/dev/null; then
            break
        fi
        sleep 0.05
    done
    grep -a "XL014-PV:" /var/log/xen/console/guest-test-pv64-xl014-balloon.log || true
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
    wait "$PV_PID" || true
    cat /var/log/xen/console/guest-test-pv64-xl014-balloon.log
    xl debug-keys L
    sleep 0.2
    xl dmesg | grep -E "XL014" | grep -E "filter_mask=0x[1-9a-f]|pop_normal|XL014 SUMMARY" | tail -n 12
done

xl vcpu-pin Domain-0 all all

echo ""
echo "=== SCENARIO C: UNPINNED CREDIT2 VARIATION (NO CPU PINNING) ==="
rm -f /var/log/xen/console/guest-test-pv64-xl014-balloon.log
xl create -F /opt/xtf/tests/xl014-balloon/test-pv64-xl014-balloon.cfg >/tmp/pv-unpinned.out 2>&1 &
PV_PID=$!
for _ in $(seq 1 60); do
    if grep -q "XL014-PV: decrease_reservation" /var/log/xen/console/guest-test-pv64-xl014-balloon.log 2>/dev/null; then
        break
    fi
    sleep 0.05
done
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
wait "$PV_PID" || true
cat /var/log/xen/console/guest-test-pv64-xl014-balloon.log
xl debug-keys L
sleep 0.2

echo ""
echo "=== FULL XL014 DMESG SUMMARY & PENDING LINES ==="
xl dmesg | grep -E "XL014 (SUMMARY|pop_normal)|filter_mask=0x[1-9a-f]"
echo "=== LAST 25 XL014 LINES ==="
xl dmesg | grep -E "XL014" | tail -n 25
