#!/bin/bash
set -euo pipefail

BASE=/srv/e2e/XL-042
VM_SH=$BASE/scripts/run_vm.sh
QMP_PY=$BASE/scripts/qmp_read_xen_spec_ctrl.py
LOGS=$BASE/logs

run_one() {
    local tag=$1
    local image=$2
    local build=$3
    local port=$4
    local syms=$5
    local log=$LOGS/${tag}.log

    {
    echo "=== TAG: $tag image=$image build=$build ==="
    echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "aws_host=$(hostname) aws_boot_id=$(cat /proc/sys/kernel/random/boot_id) aws_ksm=$(cat /sys/kernel/mm/ksm/run)"

    "$VM_SH" start "$tag" "$image" "$build" "$port"
    "$VM_SH" copy "$tag" "$BASE/scripts/get_xen_syms.py" /root/get_xen_syms.py

    echo "=== dom0 identity ==="
    "$VM_SH" ssh "$tag" "hostname; cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run" < /dev/null
    echo "=== xl info ==="
    "$VM_SH" ssh "$tag" "xl info" < /dev/null
    echo "=== xl dmesg (spec_ctrl) ==="
    "$VM_SH" ssh "$tag" "xl dmesg" < /dev/null | grep -E "Xen version|Built-in|Command line|CPU Vendor|microcode|Speculative|Hardware|Compiled-in|Xen settings|Support for|XPTI|PV L1TF|Brought up"
    "$VM_SH" ssh "$tag" "xl dmesg" < /dev/null > "$LOGS/${tag}-xl-dmesg.log"

    local syms_vals
    syms_vals=$("$VM_SH" ssh "$tag" "python3 /root/get_xen_syms.py $syms" < /dev/null)
    echo "=== symbols ($syms) ==="
    echo "$syms_vals"
    read -r A_DXSC A_DSCF A_SB CI_SZ OFF_PID OFF_SHAD OFF_XSC OFF_LAST OFF_SCF <<< "$syms_vals"

    echo "=== QMP memory read BEFORE XTF guests ==="
    python3 "$QMP_PY" "$BASE/run/$tag/qmp.sock" "$A_DXSC" "$A_DSCF" "$A_SB" 4 \
        "$CI_SZ" "$OFF_PID" "$OFF_SHAD" "$OFF_XSC" "$OFF_LAST" "$OFF_SCF"

    echo "=== Normal-use XTF guests pinned to CPU 0 and CPU 1 (HVM64 + PV64 + PVH64) ==="
    "$VM_SH" ssh "$tag" "bash -s" <<'DOM0EOF'
set -euo pipefail
for cpu in 0 1; do
    cat > /tmp/hvm64-cpu${cpu}.cfg <<EOF
name = "xl042-norm-hvm64-cpu${cpu}"
type = "hvm"
vcpus = 1
cpus = "${cpu}"
memory = 128
firmware_override = "/opt/xtf/tests/example/test-hvm64-example"
on_reboot = "destroy"
EOF
    rm -f /var/log/xen/console/guest-xl042-norm-hvm64-cpu${cpu}.log
    xl create -F /tmp/hvm64-cpu${cpu}.cfg >/dev/null
    echo "--- hvm64 cpu${cpu} ---"
    cat /var/log/xen/console/guest-xl042-norm-hvm64-cpu${cpu}.log

    cat > /tmp/pvh64-cpu${cpu}.cfg <<EOF
name = "xl042-norm-pvh64-cpu${cpu}"
type = "pvh"
vcpus = 1
cpus = "${cpu}"
memory = 128
kernel = "/opt/xtf/tests/example/test-hvm64-example"
on_reboot = "destroy"
EOF
    rm -f /var/log/xen/console/guest-xl042-norm-pvh64-cpu${cpu}.log
    xl create -F /tmp/pvh64-cpu${cpu}.cfg >/dev/null
    echo "--- pvh64 cpu${cpu} ---"
    cat /var/log/xen/console/guest-xl042-norm-pvh64-cpu${cpu}.log

    cat > /tmp/pv64-cpu${cpu}.cfg <<EOF
name = "xl042-norm-pv64-cpu${cpu}"
type = "pv"
vcpus = 1
cpus = "${cpu}"
memory = 128
kernel = "/opt/xtf/tests/example/test-pv64-example"
on_reboot = "destroy"
EOF
    rm -f /var/log/xen/console/guest-xl042-norm-pv64-cpu${cpu}.log
    xl create -F /tmp/pv64-cpu${cpu}.cfg >/dev/null
    echo "--- pv64 cpu${cpu} ---"
    cat /var/log/xen/console/guest-xl042-norm-pv64-cpu${cpu}.log
done
DOM0EOF

    echo "=== QMP memory read AFTER XTF guests ==="
    python3 "$QMP_PY" "$BASE/run/$tag/qmp.sock" "$A_DXSC" "$A_DSCF" "$A_SB" 4 \
        "$CI_SZ" "$OFF_PID" "$OFF_SHAD" "$OFF_XSC" "$OFF_LAST" "$OFF_SCF"

    cp "$BASE/run/$tag/serial.log" "$LOGS/${tag}-serial.log"
    "$VM_SH" stop "$tag"
    } 2>&1 | tee "$log"
}

"$VM_SH" stop bhi-r1 || true
run_one unmod-xen44-rel-1 xen44 release 22471 /usr/lib/debug/xen-syms-4.22.0
run_one unmod-xen44-rel-2 xen44 release 22471 /usr/lib/debug/xen-syms-4.22.0
run_one unmod-xen44-rel-3 xen44 release 22471 /usr/lib/debug/xen-syms-4.22.0
run_one unmod-xen44-dbg-1 xen44 debug   22471 /usr/lib/debug/xen-syms-4.22.0~debug
run_one unmod-xen43-rel-1 xen43 release 22471 /usr/lib/debug/xen-syms-4.19.6
