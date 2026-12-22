#!/usr/bin/env bash
set -euo pipefail
RUN_TAG="${1:-run1}"
LOG="/root/xl058-0004-01-${RUN_TAG}.log"
VNAME="test-hvm64-xl058-0004-01-victim"
SNAME="test-hvm64-xl058-0004-01-sender"
VLOG="/var/log/xen/console/guest-${VNAME}.log"
SLOG="/var/log/xen/console/guest-${SNAME}.log"

rm -f "$VLOG" "$SLOG" "$LOG"
{
    echo "=== X44-0004-01 ${RUN_TAG} ==="
    date -u +"%Y-%m-%dT%H:%M:%SZ"
    echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"

    xl create -p "/opt/xtf/tests/xl058-0004-01-victim/${VNAME}.cfg"
    VDOM="$(xl domid "$VNAME")"
    echo "VICTIM_DOMID=$VDOM"
    xenstore-write "/local/domain/${VDOM}/data/phase" 0
    xl unpause "$VDOM"

    for _ in $(seq 1 150); do
        if grep -q "PHASE0_BEFORE_A" "$VLOG" 2>/dev/null; then
            break
        fi
        sleep 0.1
    done
    grep -q "PHASE0_BEFORE_A" "$VLOG"

    echo "=== DEBUG-KEYS Q BEFORE DOMAIN A (VICTIM VCPU32) ==="
    xl dmesg -c >/dev/null
    xl debug-keys q
    sleep 0.3
    xl dmesg | grep -E "General information for domain ${VDOM}:|VCPU32:" || true

    xl create -p "/opt/xtf/tests/xl058-0004-01-sender/${SNAME}.cfg"
    SDOM="$(xl domid "$SNAME")"
    echo "SENDER_DOMID=$SDOM"
    xl unpause "$SDOM"
    for _ in $(seq 1 100); do
        if ! xl domid "$SNAME" >/dev/null 2>&1; then
            break
        fi
        sleep 0.1
    done
    if xl domid "$SNAME" >/dev/null 2>&1; then
        xl destroy "$SDOM" || true
    fi

    echo "=== DOMAIN A CONSOLE LOG ==="
    cat "$SLOG"

    echo "=== DEBUG-KEYS Q AFTER DOMAIN A (VICTIM VCPU32) ==="
    xl dmesg -c >/dev/null
    xl debug-keys q
    sleep 0.3
    xl dmesg | grep -E "General information for domain ${VDOM}:|VCPU32:" || true

    xenstore-write "/local/domain/${VDOM}/data/phase" 1
    for _ in $(seq 1 150); do
        if ! xl domid "$VNAME" >/dev/null 2>&1; then
            break
        fi
        sleep 0.1
    done
    if xl domid "$VNAME" >/dev/null 2>&1; then
        xl destroy "$VDOM" || true
    fi

    echo "=== DOMAIN B CONSOLE LOG ==="
    cat "$VLOG"
} | tee "$LOG"
