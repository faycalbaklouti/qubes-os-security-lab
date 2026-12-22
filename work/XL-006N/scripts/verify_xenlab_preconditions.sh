#!/usr/bin/env bash
set -euo pipefail

LANE_DIR="/srv/qubes-lab/runs/completion-20261212/XL-006N"
LOG_DIR="${LANE_DIR}/logs"
mkdir -p "${LOG_DIR}"

IMAGE="${1:?usage: $0 <xen44|xen43> <release|debug> <vm-name> <log-prefix>}"
BUILD="${2:?usage: $0 <xen44|xen43> <release|debug> <vm-name> <log-prefix>}"
VM="${3:?usage: $0 <xen44|xen43> <release|debug> <vm-name> <log-prefix>}"
PREFIX="${4:?usage: $0 <xen44|xen43> <release|debug> <vm-name> <log-prefix>}"

if [ "${IMAGE}" = "xen44" ]; then
    VER="4.22.0"
else
    VER="4.19.6"
fi

if [ "${BUILD}" = "debug" ]; then
    SYMS="/usr/lib/debug/xen-syms-${VER}~debug"
else
    SYMS="/usr/lib/debug/xen-syms-${VER}"
fi

cleanup() {
    xenlab stop "${VM}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12

echo "=== Starting ${VM} (${IMAGE} ${BUILD}) ==="
PORT="$(xenlab start "${VM}" "${IMAGE}" "${BUILD}")"
echo "VM=${VM} PORT=${PORT}"

{
    echo "=== HOST INFO ==="
    echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "host=$(hostname)"
    echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
    echo "host_ksm=$(cat /sys/kernel/mm/ksm/run)"
    echo "--- run/${VM}/info ---"
    cat "/srv/qubes-lab/xenlab/run/${VM}/info"
    echo "--- run/${VM}/boot ---"
    cat "/srv/qubes-lab/xenlab/run/${VM}/boot"

    echo "=== DOM0 ENV & VERSIONS ==="
    xenlab ssh "${VM}" '
        echo "dom0_hostname=$(hostname)"
        echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
        echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>&1 || echo missing)"
        uname -a
        echo "--- xl info ---"
        xl info
        echo "--- sha256sum hypervisors & syms ---"
        sha256sum /boot/xen-* /usr/lib/debug/xen-syms-* 2>/dev/null || true
        echo "--- xen config excerpts ---"
        grep -E "^(# )?CONFIG_(DEBUG|HVM|INTEL_VMX|SHADOW_PAGING|XSM|DEBUG_LOCKS|XMEM_POOL_POISON)" /usr/src/xenlab/qubes-xen.config || true
    ' < /dev/null

    echo "=== BENIGN NORMAL-USE XTF CHECKS ==="
    xenlab xtf "${VM}" test-hvm64-example
    xenlab xtf "${VM}" test-hvm32pae-example
    xenlab xtf "${VM}" test-pv64-example

    echo "=== BENIGN NORMAL-USE POD & 3-VCPU HVM CHECKS ==="
    xenlab ssh "${VM}" '
        set -e
        echo "--- running benign PoD HVM64 (memory=64, maxmem=128) ---"
        sed -e "s/^name=.*/name=\"xl006n-benign-pod-hvm64\"/" \
            -e "s/^memory=.*/memory=64\nmaxmem=128/" \
            /opt/xtf/tests/example/test-hvm64-example.cfg > /tmp/xl006n-pod-hvm64.cfg
        cat /tmp/xl006n-pod-hvm64.cfg
        rm -f /var/log/xen/console/guest-xl006n-benign-pod-hvm64.log
        xl create -p /tmp/xl006n-pod-hvm64.cfg
        xl list xl006n-benign-pod-hvm64
        xl debug-keys q || true
        sleep 0.2
        xl dmesg | tail -n 35
        xl unpause xl006n-benign-pod-hvm64
        for _ in $(seq 1 40); do
            if ! xl domid xl006n-benign-pod-hvm64 >/dev/null 2>&1; then break; fi
            sleep 0.25
        done
        xl destroy xl006n-benign-pod-hvm64 2>/dev/null || true
        cat /var/log/xen/console/guest-xl006n-benign-pod-hvm64.log || true

        echo "--- running benign PoD HVM32PAE (memory=64, maxmem=128) ---"
        sed -e "s/^name=.*/name=\"xl006n-benign-pod-hvm32pae\"/" \
            -e "s/^memory=.*/memory=64\nmaxmem=128/" \
            /opt/xtf/tests/example/test-hvm32pae-example.cfg > /tmp/xl006n-pod-hvm32pae.cfg
        rm -f /var/log/xen/console/guest-xl006n-benign-pod-hvm32pae.log
        xl create /tmp/xl006n-pod-hvm32pae.cfg
        for _ in $(seq 1 40); do
            if ! xl domid xl006n-benign-pod-hvm32pae >/dev/null 2>&1; then break; fi
            sleep 0.25
        done
        xl destroy xl006n-benign-pod-hvm32pae 2>/dev/null || true
        cat /var/log/xen/console/guest-xl006n-benign-pod-hvm32pae.log || true

        echo "--- running benign 3-vCPU HVM64 (vcpus=3) ---"
        sed -e "s/^name=.*/name=\"xl006n-benign-3vcpu-hvm64\"/" \
            -e "s/^vcpus=.*/vcpus=3/" \
            /opt/xtf/tests/example/test-hvm64-example.cfg > /tmp/xl006n-3vcpu-hvm64.cfg
        rm -f /var/log/xen/console/guest-xl006n-benign-3vcpu-hvm64.log
        xl create -p /tmp/xl006n-3vcpu-hvm64.cfg
        xl list xl006n-benign-3vcpu-hvm64
        xl unpause xl006n-benign-3vcpu-hvm64
        for _ in $(seq 1 40); do
            if ! xl domid xl006n-benign-3vcpu-hvm64 >/dev/null 2>&1; then break; fi
            sleep 0.25
        done
        xl destroy xl006n-benign-3vcpu-hvm64 2>/dev/null || true
        cat /var/log/xen/console/guest-xl006n-benign-3vcpu-hvm64.log || true
    ' < /dev/null
} > "${LOG_DIR}/${PREFIX}-xenlab.log" 2>&1

xenlab ssh "${VM}" "gdb -batch '${SYMS}' \
    -ex 'ptype /o struct hvm_domain' \
    -ex 'ptype /o struct hvm_hw_vpic' \
    -ex 'ptype /o struct periodic_time' \
    -ex 'ptype /o struct hvm_vcpu' \
    -ex 'ptype /o struct p2m_domain' \
    -ex 'ptype /o struct paging_domain' \
    -ex 'info address hap_update_paging_modes' \
    -ex 'info address vmx_load_pdptrs' \
    -ex 'info address p2m_pod_demand_populate' \
    -ex 'info address hvm_s3_suspend' \
    -ex 'info address vpic_reset' \
    -ex 'info address vpic_update_int_output' \
    -ex 'info address vpic_intack' \
    -ex 'info address destroy_periodic_time' \
    -ex 'info address create_periodic_time' \
    -ex 'info address pt_timer_fn' \
    -ex 'info address pt_resume' \
    -ex 'info address pt_may_unmask_irq' \
    -ex 'info address pt_update_irq'" < /dev/null > "${LOG_DIR}/${PREFIX}-syms-preconditions.log" 2>&1

xenlab ssh "${VM}" "
SYMS='${SYMS}'
for fn in \
    hap_update_paging_modes \
    vmx_load_pdptrs \
    vmx_update_guest_cr \
    p2m_get_page_from_gfn \
    ept_get_entry \
    p2m_pod_demand_populate \
    hvm_s3_suspend \
    vpic_reset \
    vpic_update_int_output \
    vpic_intack \
    vpic_irq_positive_edge \
    rtc_reset \
    pmtimer_reset \
    destroy_periodic_time \
    create_periodic_time \
    pt_timer_fn \
    pt_resume \
    pt_may_unmask_irq \
    pt_update_irq
do
    echo \"===== DISASM: \${fn} (\${SYMS}) =====\"
    objdump -d --disassemble=\"\${fn}\" \"\${SYMS}\" || true
done
echo '===== RODATA CHECK ====='
strings -t x \"\${SYMS}\" | grep -E 'mm locking order violation|vpic\.c|mm-locks\.h' || true
" < /dev/null > "${LOG_DIR}/${PREFIX}-objdump.log" 2>&1

xenlab dmesg "${VM}" > "${LOG_DIR}/${PREFIX}-dmesg.log" 2>&1 || true

xenlab stop "${VM}"
trap - EXIT
echo "=== Completed ${VM} -> ${LOG_DIR}/${PREFIX}-*.log ==="
