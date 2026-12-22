#!/bin/bash
set -euo pipefail
V=/srv/e2e/XL-015N/vm_iommu.sh
R=/srv/qubes-lab/runs/completion-20261212/XL-015N

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
$V start amd-r44-v2 amd xen44 release 22552 "iommu=force loglvl=info guest_loglvl=none/warning smap=0"
$V copy amd-r44-v2 "$R/scripts/apply_diag_amd.py" /root/apply_diag_amd.py
$V ssh amd-r44-v2 "rm -rf /opt/xtf/tests/xl015n-amd-flush" < /dev/null
$V copy amd-r44-v2 "$R/scripts/xl015n-amd-flush" /opt/xtf/tests/

$V ssh amd-r44-v2 bash -s << 'EOF'
set -euo pipefail
python3 /root/apply_diag_amd.py /usr/src/xen-4.22.0
make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/release -j4
cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz
cp /usr/src/xen-build/release/xen-syms /usr/lib/debug/xen-syms-4.22.0
cp /usr/src/xen-build/release/xen-syms.map /usr/lib/debug/xen-syms-4.22.0.map
make -C /opt/xtf -j4 TESTS=tests/xl015n-amd-flush
EOF

$V reboot amd-r44-v2 release

$V ssh amd-r44-v2 bash -s << 'EOF' | tee "$R/logs/x44-0153-01-amd-r44-v2-3x.log"
set -euo pipefail

echo "=== ENVIRONMENT (zero-MMIO diagnostic xen44 release) ==="
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "^(host|release|nr_cpus|virt_caps|xen_version|xen_extra|xen_commandline|cc_compiler|cc_compile_date|build_id)"

modprobe xen-pciback
xl pci-assignable-add 0000:00:04.0 2>/dev/null || true

cat > /tmp/assign_dev.c << 'CEOF'
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <xenctrl.h>

int main(int argc, char **argv)
{
    if (argc != 4) return 2;
    uint32_t domid = (uint32_t)strtoul(argv[1], NULL, 0);
    uint32_t sbdf = (uint32_t)strtoul(argv[2], NULL, 0);
    int mode = atoi(argv[3]);
    xc_interface *xch = xc_interface_open(NULL, NULL, 0);
    if (!xch) return 1;
    int rc = mode ? xc_assign_device(xch, domid, sbdf, 0) : xc_deassign_device(xch, domid, sbdf);
    printf("dev_op mode=%d dom=%u sbdf=%#x rc=%d\n", mode, domid, sbdf, rc);
    xc_interface_close(xch);
    return rc ? 1 : 0;
}
CEOF
gcc -O2 /tmp/assign_dev.c -lxenctrl -o /tmp/assign_dev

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
    for _ in $(seq 1 1800); do
        xl list "$dom" >/dev/null 2>&1 || break
        sleep 0.1
    done
    if xl list "$dom" >/dev/null 2>&1; then
        /tmp/assign_dev "$dom" 0x00000020 0 || true
        xl destroy "$dom" || true
    fi
    grep -E "AMD_FLUSH_LOOP_OK|Test result:|Fail" /var/log/xen/console/guest-xl015n-amd-flush.log | tr -d '\r'
}

echo "=== BASELINE BEFORE NORMAL-USE ==="
xl debug-keys X; sleep 0.2
xl dmesg | grep "XL015N-0153-STATS" | tail -n 1

echo "=== NORMAL-USE CHECK 2: 2000-iter flush loop WITHOUT IRQ affinity migration ==="
run_flush_guest 2000
xl debug-keys X; sleep 0.2
xl dmesg | grep "XL015N-0153-STATS" | tail -n 1

for run in 1 2 3; do
    echo "=== REENTRANCY TRIAL $run/3 (80000 iters on pCPU 1 + 2x direct dd + virtio1-req affinity toggle CPU 1<->2) ==="
    STOPF="/tmp/stop_v2_$run"
    rm -f "$STOPF"
    (
        while [ ! -f "$STOPF" ]; do
            dd if=/dev/vda of=/dev/null bs=4096 count=512 iflag=direct status=none 2>/dev/null || true
        done
    ) &
    PID_DD1=$!
    (
        while [ ! -f "$STOPF" ]; do
            dd if=/dev/vda of=/dev/null bs=4096 skip=1024 count=512 iflag=direct status=none 2>/dev/null || true
        done
    ) &
    PID_DD2=$!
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

    run_flush_guest 80000

    touch "$STOPF"
    wait "$PID_DD1" 2>/dev/null || true
    wait "$PID_DD2" 2>/dev/null || true
    wait "$PID_AFF" 2>/dev/null || true
    rm -f "$STOPF"

    xl debug-keys X; sleep 0.2
    echo "--- STATS AFTER TRIAL $run/3 ---"
    xl dmesg | grep "XL015N-0153-STATS" | tail -n 1
done

echo "=== NESTED HITS & CALL TRACES ==="
xl dmesg | grep -E "XL015N-0153-NESTED|Xen WARN|Xen call trace|flush_command_buffer|send_iommu_command|_spin_unlock_irqrestore|amd_iommu_|move_native_irq|move_masked_irq|set_msi_affinity|write_msi_msg|ack_maskable_msi_irq|do_IRQ|common_interrupt|iommu_iotlb_flush|iommu_legacy_|do_memory_op|get_s_time|read_hpet" || true

echo "=== DISASM OF flush_command_buffer AROUND INTERRUPTED RIP ==="
objdump -d --disassemble=flush_command_buffer /usr/lib/debug/xen-syms-4.22.0 > /tmp/fc_v2.dis
objdump -d --disassemble=send_iommu_command /usr/lib/debug/xen-syms-4.22.0 > /tmp/sc_v2.dis
cat /tmp/fc_v2.dis
echo "--- send_iommu_command ---"
cat /tmp/sc_v2.dis
echo "RUN_V2_0153_DONE"
EOF

cp /srv/e2e/XL-015N/amd-r44-v2/serial.log "$R/logs/x44-0153-01-amd-r44-v2-serial.log"
$V stop amd-r44-v2
echo "STOPPED_AMD_R44_V2"
