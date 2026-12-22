#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 3 ]; then
    echo "Usage: $0 <vm_name> <xen44|xen43> <xtf_test_src_dir>" >&2
    exit 2
fi

VM="$1"
IMAGE="$2"
TEST_SRC="$3"
PATH="/srv/qubes-lab/xenlab/bin:$PATH"

case "$IMAGE" in
    xen44) XEN_VER="4.22.0" ;;
    xen43) XEN_VER="4.19.6" ;;
    *) echo "Unknown image: $IMAGE" >&2; exit 2 ;;
esac

cleanup() {
    echo "=== CLEANUP $VM ==="
    xenlab stop "$VM" || true
}
trap cleanup EXIT

echo "=== HOST PRE-CHECK ==="
date -u +"%Y-%m-%dT%H:%M:%SZ"
hostname
cat /proc/sys/kernel/random/boot_id
echo "host_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12

echo "=== START $VM ($IMAGE release) ==="
xenlab start "$VM" "$IMAGE" release
cat "/srv/qubes-lab/xenlab/run/$VM/info"
cat "/srv/qubes-lab/xenlab/run/$VM/boot"

echo "=== COPY & BUILD XTF TEST xl010n-dr ==="
xenlab ssh "$VM" "rm -rf /opt/xtf/tests/xl010n-dr" < /dev/null
xenlab copy "$VM" "$TEST_SRC" /opt/xtf/tests/ < /dev/null
xenlab ssh "$VM" "make -C /opt/xtf TESTS=tests/xl010n-dr -j4" < /dev/null

inspect_boot() {
    local FLAVOR="$1"
    local SYMS="/usr/lib/debug/xen-syms-${XEN_VER}"
    if [ "$FLAVOR" = "debug" ]; then
        SYMS="/usr/lib/debug/xen-syms-${XEN_VER}~debug"
    fi

    echo "============================================================"
    echo "=== INSPECT $VM ($IMAGE $FLAVOR) SYMS=$SYMS ==="
    echo "============================================================"
    xenlab ssh "$VM" "
        set -euo pipefail
        echo 'dom0_hostname='\"\$(hostname)\"
        echo 'dom0_boot_id='\"\$(cat /proc/sys/kernel/random/boot_id)\"
        echo 'dom0_ksm_run='\"\$(cat /sys/kernel/mm/ksm/run)\"
        uname -a
        if command -v rpm >/dev/null 2>&1; then rpm -q xen-hypervisor || true; else echo 'rpm: N/A (Debian xenlab dom0)'; fi
        echo '--- xl info ---'
        xl info
        echo '--- xl dmesg banner & speculative mitigations ---'
        xl dmesg | grep -E 'Xen version|Command line|Speculative|XPTI|BHB|BRANCH_HARDEN' || true
        echo '--- xen-syms hashes & build-id ---'
        sha256sum '$SYMS'
        readelf -n '$SYMS' || true
        echo '--- DWARF struct vcpu / arch_vcpu dr layout ---'
        if command -v gdb >/dev/null 2>&1; then
            gdb -batch '$SYMS' \
                -ex 'printf \"sizeof(struct vcpu) = %lu (0x%lx)\\n\", sizeof(struct vcpu), sizeof(struct vcpu)' \
                -ex 'printf \"offsetof(vcpu, arch.dr) = %lu (0x%lx)\\n\", &((struct vcpu *)0)->arch.dr, &((struct vcpu *)0)->arch.dr' \
                -ex 'printf \"sizeof(v->arch.dr) = %lu (0x%lx)\\n\", sizeof(((struct vcpu *)0)->arch.dr), sizeof(((struct vcpu *)0)->arch.dr)' \
                -ex 'printf \"offsetof(vcpu, arch.dr6) = %lu (0x%lx)\\n\", &((struct vcpu *)0)->arch.dr6, &((struct vcpu *)0)->arch.dr6' \
                -ex 'printf \"offsetof(vcpu, arch.dr7) = %lu (0x%lx)\\n\", &((struct vcpu *)0)->arch.dr7, &((struct vcpu *)0)->arch.dr7' \
                -ex 'printf \"offsetof(vcpu, arch.pv) = %lu (0x%lx)\\n\", &((struct vcpu *)0)->arch.pv, &((struct vcpu *)0)->arch.pv'
        else
            echo 'gdb not installed in dom0; reading DWARF via readelf -wi'
            readelf -wi '$SYMS' | awk '/DW_AT_name.*:[[:space:]]*arch_vcpu\$/,/^ <1>/' | head -n 90
        fi
        echo '--- objdump do_set_debugreg / set_debugreg / do_get_debugreg / x86emul_read_dr / x86emul_write_dr / pv_do_multicall_call / do_multicall ---'
        for fn in do_set_debugreg set_debugreg do_get_debugreg x86emul_read_dr x86emul_write_dr pv_do_multicall_call do_multicall; do
            echo \"*** SYMBOL: \$fn ***\"
            objdump -d --disassemble=\"\$fn\" '$SYMS'
        done
    " < /dev/null

    echo "--- XTF baseline normal-use: test-pv64-example ($FLAVOR) ---"
    xenlab xtf "$VM" test-pv64-example < /dev/null

    for n in 1 2 3; do
        echo "--- XTF test-pv64-xl010n-dr ($FLAVOR run $n/3) ---"
        xenlab xtf "$VM" test-pv64-xl010n-dr < /dev/null
    done

    for n in 1 2 3; do
        echo "--- XTF test-hvm64-xl010n-dr ($FLAVOR run $n/3) ---"
        xenlab xtf "$VM" test-hvm64-xl010n-dr < /dev/null
    done

    echo "--- xl dmesg tail ($FLAVOR) ---"
    xenlab ssh "$VM" "xl dmesg | tail -n 25" < /dev/null
}

inspect_boot release

echo "=== REBOOT $VM INTO DEBUG HYPERVISOR ==="
xenlab reboot "$VM" debug
cat "/srv/qubes-lab/xenlab/run/$VM/boot"

inspect_boot debug
