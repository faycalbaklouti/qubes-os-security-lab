#!/bin/bash
set -euo pipefail

TAG="${1:?tag required}"
OUTDIR="${2:?outdir required}"
mkdir -p "$OUTDIR"

MAIN_LOG="$OUTDIR/${TAG}.log"
DMESG_LOG="$OUTDIR/${TAG}-xl-dmesg.log"
CPUID_LOG="$OUTDIR/${TAG}-xen-cpuid.log"

cleanup() {
    rm -f /tmp/xl042-*.cfg
    sudo rm -f /var/log/xen/console/guest-xl042-*.log 2>/dev/null || true
}
trap cleanup EXIT

run_xtf_cfg() {
    local name="$1"
    local cfg="$2"
    local glog="/var/log/xen/console/guest-${name}.log"
    sudo rm -f "$glog"
    sudo xl create -F "$cfg" >/dev/null
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        if [ -s "$glog" ] && grep -q "Test result:" "$glog" 2>/dev/null; then
            break
        fi
        sleep 0.2
    done
    echo "--- guest ${name} ---"
    sudo cat "$glog"
}

{
    echo "=== TAG: ${TAG} ==="
    echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "hostname=$(hostname)"
    echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
    echo "uname=$(uname -a)"
    echo "dom0_cmdline=$(cat /proc/cmdline)"
    echo "hypervisor=$(cat /sys/hypervisor/type 2>/dev/null || echo none)"
    echo "ksm=$(cat /sys/kernel/mm/ksm/run)"
    echo "xen_gz_sha256=$(sha256sum /boot/xen-4.22.0.gz | awk '{print $1}')"
    echo "=== grubenv ==="
    sudo grub-editenv list

    echo "=== xl info ==="
    sudo xl info

    echo "=== xl list (initial) ==="
    sudo xl list

    sudo xl dmesg > "$DMESG_LOG"
    echo "=== xl dmesg (decisive lines) ==="
    grep -E "Built-in command line|Command line:|Xen version|CPU Vendor:|BSP microcode|Speculative mitigation facilities|Hardware hints:|Hardware features:|Compiled-in support:|Xen settings:|Support for HVM VMs:|Support for PV VMs:|XPTI |PV L1TF|Brought up|Parked |TSX|TAA|RTM" "$DMESG_LOG" || true

    sudo xen-cpuid -v > "$CPUID_LOG"
    echo "=== xen-cpuid (compact) ==="
    sudo xen-cpuid
    echo "=== xen-cpuid -v (Dynamic sets: CPUID 7.0 EBX/EDX and MSR_ARCH_CAPS) ==="
    awk '
        /^Dynamic sets:/ { dyn=1; next }
        dyn && /^(Raw|Host|PV Default|HVM Default|PV Max|HVM Max) / { sec=$0; print sec; next }
        dyn && sec != "" && /CPUID 0x00000007:0\.ebx|CPUID 0x00000007:0\.edx|MSR_ARCH_CAPS\.lo|MSR_ARCH_CAPS\.hi/ { print "  " $0 }
    ' "$CPUID_LOG"

    echo "=== Verify non-passthrough domain configuration (xl list -l on paused PVH64) ==="
    cat > /tmp/xl042-pvh-inspect.cfg <<'EOF'
name = "xl042-pvh-inspect"
type = "pvh"
vcpus = 1
memory = 128
kernel = "/opt/xtf/tests/rtm-check/test-hvm64-rtm-check"
on_reboot = "destroy"
EOF
    sudo xl create -p /tmp/xl042-pvh-inspect.cfg >/dev/null
    sudo xl list -l xl042-pvh-inspect | grep -E '"name"|"type"|"passthrough"|"pcidevs"' || true
    sudo xl destroy xl042-pvh-inspect

    echo "=== XTF rtm-check: PVH64 (3 runs, no passthrough / no IOMMU) ==="
    for i in 1 2 3; do
        cat > "/tmp/xl042-rtm-pvh64-${i}.cfg" <<EOF
name = "xl042-rtm-pvh64-${i}"
type = "pvh"
vcpus = 1
memory = 128
kernel = "/opt/xtf/tests/rtm-check/test-hvm64-rtm-check"
on_reboot = "destroy"
EOF
        run_xtf_cfg "xl042-rtm-pvh64-${i}" "/tmp/xl042-rtm-pvh64-${i}.cfg"
    done

    echo "=== XTF rtm-check: HVM64 (3 runs, no passthrough / no IOMMU) ==="
    for i in 1 2 3; do
        cat > "/tmp/xl042-rtm-hvm64-${i}.cfg" <<EOF
name = "xl042-rtm-hvm64-${i}"
type = "hvm"
vcpus = 1
memory = 128
firmware_override = "/opt/xtf/tests/rtm-check/test-hvm64-rtm-check"
on_reboot = "destroy"
EOF
        run_xtf_cfg "xl042-rtm-hvm64-${i}" "/tmp/xl042-rtm-hvm64-${i}.cfg"
    done

    echo "=== XTF rtm-check: PV64 (3 runs, no passthrough / no IOMMU) ==="
    for i in 1 2 3; do
        cat > "/tmp/xl042-rtm-pv64-${i}.cfg" <<EOF
name = "xl042-rtm-pv64-${i}"
type = "pv"
vcpus = 1
memory = 128
kernel = "/opt/xtf/tests/rtm-check/test-pv64-rtm-check"
on_reboot = "destroy"
EOF
        run_xtf_cfg "xl042-rtm-pv64-${i}" "/tmp/xl042-rtm-pv64-${i}.cfg"
    done

    echo "=== Normal-use XTF example checks (PVH64, HVM64, PV64) ==="
    cat > /tmp/xl042-norm-pvh64.cfg <<'EOF'
name = "xl042-norm-pvh64"
type = "pvh"
vcpus = 1
memory = 128
kernel = "/opt/xtf/tests/example/test-hvm64-example"
on_reboot = "destroy"
EOF
    run_xtf_cfg "xl042-norm-pvh64" /tmp/xl042-norm-pvh64.cfg

    cat > /tmp/xl042-norm-hvm64.cfg <<'EOF'
name = "xl042-norm-hvm64"
type = "hvm"
vcpus = 1
memory = 128
firmware_override = "/opt/xtf/tests/example/test-hvm64-example"
on_reboot = "destroy"
EOF
    run_xtf_cfg "xl042-norm-hvm64" /tmp/xl042-norm-hvm64.cfg

    cat > /tmp/xl042-norm-pv64.cfg <<'EOF'
name = "xl042-norm-pv64"
type = "pv"
vcpus = 1
memory = 128
kernel = "/opt/xtf/tests/example/test-pv64-example"
on_reboot = "destroy"
EOF
    run_xtf_cfg "xl042-norm-pv64" /tmp/xl042-norm-pv64.cfg

    echo "=== Xen services and failed units ==="
    systemctl is-active xenstored xenconsoled xen-init-dom0 xen-qemu-dom0-disk-backend
    echo "failed_units=$(systemctl --failed --no-legend --no-pager | wc -l)"
    echo "=== xl list (final) ==="
    sudo xl list
    echo "=== DONE TAG: ${TAG} utc=$(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
} 2>&1 | tee "$MAIN_LOG"
