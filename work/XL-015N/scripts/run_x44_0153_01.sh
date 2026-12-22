#!/bin/bash
set -euo pipefail
V=/srv/e2e/XL-015N/vm_iommu.sh
R=/srv/qubes-lab/runs/completion-20261212/XL-015N

$V ssh amd-r44 "rm -rf /opt/xtf/tests/xl015n-amd-flush" < /dev/null
$V copy amd-r44 "$R/scripts/xl015n-amd-flush" /opt/xtf/tests/

$V ssh amd-r44 bash -s << 'EOF' | tee "$R/logs/x44-0153-01-amd-r44.log"
set -euo pipefail

echo "=== ENVIRONMENT ==="
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "^(host|release|nr_cpus|virt_caps|xen_version|xen_extra|xen_commandline|cc_compiler|cc_compile_date|build_id)"
xenhypfs cat /params/loglvl; echo
xenhypfs cat /params/guest_loglvl; echo

echo "=== BUILD xl015n-amd-flush ==="
make -C /opt/xtf -j4 TESTS=tests/xl015n-amd-flush >/dev/null

VIRTIO_IRQS=$(awk '/virtio1-req\./ {gsub(/:/, "", $1); print $1}' /proc/interrupts)
echo "virtio1-req IRQs: $VIRTIO_IRQS"

echo "=== NORMAL-USE CHECK 1: stock test-pv64-example ==="
cd /opt/xtf
./xtf-runner --results-mode=logfile test-pv64-example

run_flush_guest() {
    local iters=$1
    xl destroy xl015n-amd-flush 2>/dev/null || true
    rm -f /var/log/xen/console/guest-xl015n-amd-flush.log
    cat > /tmp/xl015n-amd-flush.cfg << CFG
name = "xl015n-amd-flush"
type = "pv"
memory = 64
maxmem = 80
vcpus = 1
cpus = ["1"]
passthrough = "sync_pt"
kernel = "/opt/xtf/tests/xl015n-amd-flush/test-pv64-xl015n-amd-flush"
extra = "$iters"
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
CFG
    xl create -p /tmp/xl015n-amd-flush.cfg >/dev/null
    local dom=$(xl domid xl015n-amd-flush)
    /tmp/assign_dev "$dom" 0x00000020 1
    xl unpause "$dom"
    for _ in $(seq 1 900); do
        xl list "$dom" >/dev/null 2>&1 || break
        sleep 0.1
    done
    if xl list "$dom" >/dev/null 2>&1; then
        /tmp/assign_dev "$dom" 0x00000020 0 || true
        xl destroy "$dom" || true
    fi
    grep -E "AMD_FLUSH_LOOP_OK|Test result:|Fail" /var/log/xen/console/guest-xl015n-amd-flush.log | tr -d '\r'
}

echo "=== BASELINE BEFORE NORMAL-USE FLUSH ==="
xl debug-keys X; sleep 0.2
xl dmesg | grep "XL015N-0153-STATS" | tail -n 1

echo "=== NORMAL-USE CHECK 2: 1000-iter flush loop WITHOUT IRQ affinity migration ==="
run_flush_guest 1000
xl debug-keys X; sleep 0.2
xl dmesg | grep "XL015N-0153-STATS" | tail -n 1

for run in 1 2 3; do
    echo "=== REENTRANCY RUN $run/3 (15000 iters on pCPU 1 + concurrent virtio1-req MSI-X affinity migration CPU 1<->2) ==="
    STOPF="/tmp/stop_bg_$run"
    rm -f "$STOPF"
    (
        while [ ! -f "$STOPF" ]; do
            dd if=/dev/vda of=/dev/null bs=4096 count=256 iflag=direct status=none 2>/dev/null || true
        done
    ) &
    PID_DD=$!
    (
        i=0
        while [ ! -f "$STOPF" ]; do
            if [ $((i & 1)) -eq 0 ]; then mask=2; else mask=4; fi
            for irq in $VIRTIO_IRQS; do
                echo "$mask" > "/proc/irq/$irq/smp_affinity" 2>/dev/null || true
            done
            i=$((i + 1))
        done
    ) &
    PID_AFF=$!

    run_flush_guest 15000

    touch "$STOPF"
    wait "$PID_DD" 2>/dev/null || true
    wait "$PID_AFF" 2>/dev/null || true
    rm -f "$STOPF"

    xl debug-keys X; sleep 0.2
    echo "--- STATS AFTER RUN $run/3 ---"
    xl dmesg | grep "XL015N-0153-STATS" | tail -n 1
done

echo "=== ALL XL015N-0153-NESTED LINES AND XEN CALL TRACES ==="
xl dmesg | grep -E "XL015N-0153-|Xen WARN|Xen call trace|flush_command_buffer|amd_iommu_|update_intremap|move_native_irq|move_masked_irq|set_msi_affinity|write_msi_msg|ack_maskable_msi_irq|do_IRQ|common_interrupt|iommu_iotlb_flush|iommu_legacy_|do_memory_op|do_mmu|do_update_va|_spin_unlock_irqrestore|send_iommu_command" || true
echo "RUN_0153_DONE"
EOF
