#!/bin/bash
set -euo pipefail

cleanup() {
    xl vcpu-pin Domain-0 all all >/dev/null 2>&1 || true
    xl destroy test-pv64-xl057-balloon >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "=== ENVIRONMENT ==="
date -u
hostname
echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "xen_version|xen_extra|cc_compiler|build_id|virt_caps|xen_commandline"
xl dmesg | grep -E "Xen version|Speculative|Hardware hints|XPTI" || true

rm -rf /opt/xtf/tests/xl057-balloon
cp -r /root/x44-0137-02/xl057-balloon /opt/xtf/tests/xl057-balloon
make -C /opt/xtf TESTS=tests/xl057-balloon -j4
cd /opt/xtf

echo "=== INITIAL XL057_SUMMARY ==="
xl debug-keys 7
sleep 0.2
xl dmesg | grep "XL057_SUMMARY" | tail -n 2

echo ""
echo "=== SCENARIO 1: NORMAL-USE STOCK XTF (3 RUNS: PV64 + HVM64) ==="
for r in 1 2 3; do
    echo "--- Scenario 1 run $r ---"
    /opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
    xl debug-keys 7
    sleep 0.2
    xl dmesg | grep "XL057_SUMMARY" | tail -n 1
done

echo ""
echo "=== SCENARIO 2: LIVE PV64 BALLOON ON DEDICATED pCPU 1 + CONCURRENT HVM64 & PV64 CREATION (3 RUNS) ==="
xl vcpu-pin Domain-0 all 0,2,3
cp /opt/xtf/tests/xl057-balloon/test-pv64-xl057-balloon.cfg /tmp/xl057-balloon-pinned.cfg
echo 'cpus = "1"' >> /tmp/xl057-balloon-pinned.cfg

for r in 1 2 3; do
    echo "--- Scenario 2 run $r ---"
    rm -f /var/log/xen/console/guest-test-pv64-xl057-balloon.log
    xl create -F /tmp/xl057-balloon-pinned.cfg >/tmp/xl057-balloon-$r.out 2>&1 &
    B_PID=$!
    for _ in $(seq 1 100); do
        if grep -q "XL057-PV-BALLOON: decrease_reservation" /var/log/xen/console/guest-test-pv64-xl057-balloon.log 2>/dev/null; then
            break
        fi
        sleep 0.05
    done
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
    /opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
    wait "$B_PID"
    cat /var/log/xen/console/guest-test-pv64-xl057-balloon.log
    xl debug-keys 7
    sleep 0.2
    xl dmesg | grep "XL057" | tail -n 10
done

xl vcpu-pin Domain-0 all all

echo ""
echo "=== SCENARIO 3: UNPINNED CREDIT2 VARIATION ==="
rm -f /var/log/xen/console/guest-test-pv64-xl057-balloon.log
xl create -F /opt/xtf/tests/xl057-balloon/test-pv64-xl057-balloon.cfg >/tmp/xl057-balloon-unpinned.out 2>&1 &
B_PID=$!
for _ in $(seq 1 100); do
    if grep -q "XL057-PV-BALLOON: decrease_reservation" /var/log/xen/console/guest-test-pv64-xl057-balloon.log 2>/dev/null; then
        break
    fi
    sleep 0.05
done
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
wait "$B_PID"
cat /var/log/xen/console/guest-test-pv64-xl057-balloon.log
xl debug-keys 7
sleep 0.2

echo ""
echo "=== ALL XL057 XEN DMESG LINES ==="
xl dmesg | grep "XL057"
