#!/usr/bin/env bash
set -euo pipefail
MODE="${1:-defect}"
RUN_TAG="${2:-run1}"
LOG="/root/xl058-0003-02-${MODE}-${RUN_TAG}.log"

if [ "$MODE" = "normal" ]; then
    TEST_NAME="test-pv64-xl058-0003-02-normal"
    CFG="/opt/xtf/tests/xl058-0003-02-normal/${TEST_NAME}.cfg"
else
    TEST_NAME="test-pv64-xl058-0003-02"
    CFG="/opt/xtf/tests/xl058-0003-02/${TEST_NAME}.cfg"
fi
GLOG="/var/log/xen/console/guest-${TEST_NAME}.log"

rm -f "$GLOG" "$LOG"
{
    echo "=== X44-0003-02 ${MODE} ${RUN_TAG} ==="
    date -u +"%Y-%m-%dT%H:%M:%SZ"
    echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
    xl create -p "$CFG"
    DOMID="$(xl domid "$TEST_NAME")"
    echo "DOMID=$DOMID"
    xl unpause "$DOMID"
    for _ in $(seq 1 100); do
        if ! xl domid "$TEST_NAME" >/dev/null 2>&1; then
            break
        fi
        sleep 0.1
    done
    sleep 1
    echo "=== GUEST CONSOLE LOG ==="
    cat "$GLOG"
    echo "=== XL LIST AFTER EXIT ==="
    xl list
    echo "=== XL DEBUG-KEYS Q ==="
    xl dmesg -c >/dev/null
    xl debug-keys q
    sleep 0.3
    xl dmesg
} | tee "$LOG"
