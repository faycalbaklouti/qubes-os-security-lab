#!/usr/bin/env bash
set -euo pipefail
RUN_TAG="${1:-run1}"
LOG="/root/xl058-v001b03-${RUN_TAG}.log"
GLOG="/var/log/xen/console/guest-test-hvm64-xl058-v001b03.log"

if [ -e /sys/bus/pci/devices/0000:00:01.0/driver/unbind ]; then
    echo 0000:00:01.0 > /sys/bus/pci/devices/0000:00:01.0/driver/unbind
fi

rm -f "$GLOG" "$LOG"
{
    echo "=== V-001B-03 ${RUN_TAG} ==="
    date -u +"%Y-%m-%dT%H:%M:%SZ"
    echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
    xl create -p /opt/xtf/tests/xl058-v001b03/test-hvm64-xl058-v001b03.cfg
    DOMID="$(xl domid test-hvm64-xl058-v001b03)"
    echo "DOMID=$DOMID"
    xenstore-write "/local/domain/${DOMID}/data/phase" 0
    xl unpause "$DOMID"
    /root/v001b03-driver "$DOMID" "$GLOG" fd800 f0000
    for _ in $(seq 1 100); do
        if ! xl domid test-hvm64-xl058-v001b03 >/dev/null 2>&1; then
            break
        fi
        sleep 0.1
    done
    if xl domid test-hvm64-xl058-v001b03 >/dev/null 2>&1; then
        xl destroy "$DOMID" || true
    fi
    echo "=== GUEST CONSOLE LOG ==="
    cat "$GLOG"
    echo "=== XL DMESG TAIL ==="
    xl dmesg | grep -E "memory_map|d${DOMID}|mmio" | tail -n 30 || true
} | tee "$LOG"
