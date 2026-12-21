#!/bin/bash
set -euo pipefail

BASE=/srv/e2e/XL-042
VM_SH=$BASE/scripts/run_vm.sh
LOGS=$BASE/logs
TAG=probe-xen44-rel

"$VM_SH" stop "$TAG" 2>/dev/null || true
"$VM_SH" start "$TAG" xen44 release 22472

"$VM_SH" copy "$TAG" "$BASE/scripts/probe_rdmsr_spec_ctrl.patch" /root/probe_rdmsr_spec_ctrl.patch
"$VM_SH" copy "$TAG" "$BASE/scripts/xtf-xl042-bhi-probe" /opt/xtf/tests/xl042-bhi-probe

"$VM_SH" ssh "$TAG" "bash -s" <<'BUILDEOF' > "$LOGS/${TAG}-build.log" 2>&1
set -euo pipefail
cd /usr/src/xen-4.22.0
patch -p1 < /root/probe_rdmsr_spec_ctrl.patch
make -C xen O=/usr/src/xen-build/release -j4
cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz
make -C /opt/xtf -j4
BUILDEOF

for run in 1 2 3; do
    {
        echo "=== PROBE RUN $run ==="
        echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
        echo "aws_host=$(hostname) aws_boot_id=$(cat /proc/sys/kernel/random/boot_id) aws_ksm=$(cat /sys/kernel/mm/ksm/run)"
        "$VM_SH" reboot "$TAG" release
        echo "=== dom0 identity ==="
        "$VM_SH" ssh "$TAG" "hostname; cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run" < /dev/null
        echo "=== xl info ==="
        "$VM_SH" ssh "$TAG" "xl info" < /dev/null
        echo "=== xl dmesg (spec_ctrl) ==="
        "$VM_SH" ssh "$TAG" "xl dmesg" < /dev/null | grep -E "Xen version|Built-in|Command line|CPU Vendor|microcode|Speculative|Hardware|Compiled-in|Xen settings|Support for|XPTI|PV L1TF|Brought up"

        echo "=== Running xl042-bhi-probe (HVM64, PVH64, PV64) pinned to CPUs 0..3 ==="
        "$VM_SH" ssh "$TAG" "bash -s" <<'RUNEOF'
set -euo pipefail
for cpu in 0 1 2 3; do
    cat > /tmp/probe-hvm64-cpu${cpu}.cfg <<EOF
name = "xl042-probe-hvm64-cpu${cpu}"
type = "hvm"
vcpus = 1
cpus = "${cpu}"
memory = 128
firmware_override = "/opt/xtf/tests/xl042-bhi-probe/test-hvm64-xl042-bhi-probe"
on_reboot = "destroy"
EOF
    rm -f /var/log/xen/console/guest-xl042-probe-hvm64-cpu${cpu}.log
    xl create -F /tmp/probe-hvm64-cpu${cpu}.cfg >/dev/null
    echo "--- hvm64 cpu${cpu} ---"
    cat /var/log/xen/console/guest-xl042-probe-hvm64-cpu${cpu}.log

    cat > /tmp/probe-pvh64-cpu${cpu}.cfg <<EOF
name = "xl042-probe-pvh64-cpu${cpu}"
type = "pvh"
vcpus = 1
cpus = "${cpu}"
memory = 128
kernel = "/opt/xtf/tests/xl042-bhi-probe/test-hvm64-xl042-bhi-probe"
on_reboot = "destroy"
EOF
    rm -f /var/log/xen/console/guest-xl042-probe-pvh64-cpu${cpu}.log
    xl create -F /tmp/probe-pvh64-cpu${cpu}.cfg >/dev/null
    echo "--- pvh64 cpu${cpu} ---"
    cat /var/log/xen/console/guest-xl042-probe-pvh64-cpu${cpu}.log

    cat > /tmp/probe-pv64-cpu${cpu}.cfg <<EOF
name = "xl042-probe-pv64-cpu${cpu}"
type = "pv"
vcpus = 1
cpus = "${cpu}"
memory = 128
kernel = "/opt/xtf/tests/xl042-bhi-probe/test-pv64-xl042-bhi-probe"
on_reboot = "destroy"
EOF
    rm -f /var/log/xen/console/guest-xl042-probe-pv64-cpu${cpu}.log
    xl create -F /tmp/probe-pv64-cpu${cpu}.cfg >/dev/null
    echo "--- pv64 cpu${cpu} ---"
    cat /var/log/xen/console/guest-xl042-probe-pv64-cpu${cpu}.log
done
RUNEOF

        echo "=== xl dmesg XL042_RDMSR lines ==="
        "$VM_SH" ssh "$TAG" "xl dmesg" < /dev/null | grep "XL042_RDMSR"
        "$VM_SH" ssh "$TAG" "xl dmesg" < /dev/null > "$LOGS/${TAG}-run${run}-xl-dmesg.log"
    } 2>&1 | tee "$LOGS/${TAG}-run${run}.log"
done

cp "$BASE/run/$TAG/serial.log" "$LOGS/${TAG}-serial.log"
"$VM_SH" stop "$TAG"
