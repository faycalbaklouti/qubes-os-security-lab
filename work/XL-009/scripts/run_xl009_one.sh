#!/usr/bin/env bash
set -euo pipefail

VM="$1"
IMAGE="$2"
BUILD="$3"
MODE="$4"
PREFIX="$5"

LANE_DIR="/srv/qubes-lab/runs/completion-20261212/XL-009"
LOG_DIR="$LANE_DIR/logs"
TEST_SRC="$LANE_DIR/scripts/xl009-fpu-ptwr"
LOG_FILE="$LOG_DIR/${PREFIX}.log"
SERIAL_OUT="$LOG_DIR/${PREFIX}.serial.log"

mkdir -p "$LOG_DIR"

cleanup() {
    if [ -f "/srv/qubes-lab/xenlab/run/$VM/serial.log" ]; then
        cp "/srv/qubes-lab/xenlab/run/$VM/serial.log" "$SERIAL_OUT" || true
    fi
    xenlab stop "$VM" >/dev/null 2>&1 || true
}
trap cleanup EXIT

{
    echo "=== XL-009 RUN: VM=$VM IMAGE=$IMAGE BUILD=$BUILD MODE=$MODE ==="
    echo "UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "aws_host: $(hostname)"
    echo "aws_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
    echo "aws_ksm: $(cat /sys/kernel/mm/ksm/run)"
    sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12

    echo "--- xenlab start ---"
    PORT="$(xenlab start "$VM" "$IMAGE" "$BUILD")"
    echo "started $VM on ssh port $PORT"

    echo "--- dom0 identity, versions, KSM, CPU features ---"
    xenlab ssh "$VM" '
        echo "dom0_host: $(hostname)"
        echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
        echo "dom0_ksm: $(cat /sys/kernel/mm/ksm/run)"
        echo "dom0_uname: $(uname -a)"
        if command -v rpm >/dev/null 2>&1; then rpm -q xen-hypervisor || true; else echo "rpm: not installed (Debian xenlab dom0)"; fi
        echo "--- xl info ---"
        xl info
        echo "--- xl dmesg boot header & CPU features (SMEP/SMAP/IBT/CET/HVM) ---"
        xl dmesg | grep -E "Xen version|Command line|CPU|SMEP|SMAP|IBT|CET|Supervisor|HVM:|VMX|microcode|Shadow|Paging|XSTATE" | head -n 60
        echo "--- xen-cpuid ---"
        xen-cpuid | head -n 40 || true
    ' < /dev/null

    echo "--- copy and build xl009-fpu-ptwr ---"
    xenlab ssh "$VM" 'rm -rf /opt/xtf/tests/xl009-fpu-ptwr' < /dev/null
    xenlab copy "$VM" "$TEST_SRC" /opt/xtf/tests/xl009-fpu-ptwr
    xenlab ssh "$VM" '
        make -C /opt/xtf -j4
        echo "--- objdump fsts/fnstcw ---"
        objdump -d /opt/xtf/tests/xl009-fpu-ptwr/test-pv64-xl009-fpu-ptwr | grep -B 1 -A 2 -E "fsts|fnstcw|fninit"
    ' < /dev/null

    echo "--- normal-use check 1: test-pv64-example ---"
    xenlab xtf "$VM" test-pv64-example

    echo "--- normal-use check 2: test-pv64-xl009-fpu-ptwr~normal ---"
    xenlab xtf "$VM" test-pv64-xl009-fpu-ptwr~normal
    echo "--- guest console log (normal) ---"
    xenlab ssh "$VM" 'cat /var/log/xen/console/guest-test-pv64-xl009-fpu-ptwr~normal.log' < /dev/null

    echo "--- trigger run: test-pv64-xl009-fpu-ptwr~$MODE ---"
    set +e
    timeout 15 xenlab xtf "$VM" "test-pv64-xl009-fpu-ptwr~$MODE"
    TRIG_RC=$?
    set -e
    echo "trigger_exit_code=$TRIG_RC"

    sleep 2
    echo "--- xenlab dmesg (post-trigger) ---"
    xenlab dmesg "$VM" || true

    echo "--- serial.log tail (last 120 lines) ---"
    tail -n 120 "/srv/qubes-lab/xenlab/run/$VM/serial.log" || true
} 2>&1 | tee "$LOG_FILE"
