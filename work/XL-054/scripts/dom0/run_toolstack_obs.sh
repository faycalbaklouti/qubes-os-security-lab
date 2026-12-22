#!/usr/bin/env bash
set -euo pipefail

WORKDIR=/root/xl054
OUTDIR=/root/xl054/out
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

TARGET_CFG=/opt/xtf/tests/xl054-target/test-hvm64-xl054-target.cfg
STUB_CFG=/opt/xtf/tests/xl054-stub/test-pv64-xl054-stub.cfg
TARGET_LOG=/var/log/xen/console/guest-test-hvm64-xl054-target.log
STUB_LOG=/var/log/xen/console/guest-test-pv64-xl054-stub.log

cleanup_guests() {
    xl destroy test-pv64-xl054-stub 2>/dev/null || true
    xl destroy test-hvm64-xl054-target 2>/dev/null || true
    pkill -f "qemu-system-.*test-hvm64-xl054-target" 2>/dev/null || true
}
trap cleanup_guests EXIT

wait_for_log() {
    local logfile="$1"
    local pattern="$2"
    local timeout_s="${3:-15}"
    local i=0
    while [ "$i" -lt $((timeout_s * 20)) ]; do
        if [ -f "$logfile" ] && grep -q "$pattern" "$logfile" 2>/dev/null; then
            return 0
        fi
        sleep 0.05
        i=$((i + 1))
    done
    echo "TIMEOUT waiting for '$pattern' in $logfile" >&2
    [ -f "$logfile" ] && tail -n 30 "$logfile" >&2
    return 1
}

wait_for_exit() {
    local name="$1"
    local timeout_s="${2:-15}"
    local i=0
    while [ "$i" -lt $((timeout_s * 20)) ]; do
        if ! xl domid "$name" >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.05
        i=$((i + 1))
    done
    echo "TIMEOUT waiting for domain '$name' to exit" >&2
    return 1
}

wait_for_domid_gone() {
    local domid="$1"
    local timeout_s="${2:-15}"
    local i=0
    while [ "$i" -lt $((timeout_s * 20)) ]; do
        if ! xl list "$domid" >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.05
        i=$((i + 1))
    done
    return 1
}

detach_dom0_qemu() {
    local tid="$1"
    local qpid
    qpid=$(xenstore-read "/local/domain/$tid/image/device-model-pid" 2>/dev/null || true)
    if [ -n "$qpid" ] && kill -0 "$qpid" 2>/dev/null; then
        kill "$qpid" 2>/dev/null || true
        sleep 0.05
    fi
}

echo "=== 0. Versions and KSM ===" | tee "$OUTDIR/00-versions.txt"
{
    hostname
    cat /proc/sys/kernel/random/boot_id
    echo -n "dom0 ksm/run: "
    cat /sys/kernel/mm/ksm/run 2>/dev/null || echo "n/a"
    uname -a
    xl info
} >> "$OUTDIR/00-versions.txt"

echo "=== 1. Normal-use baseline (stock XTF + FIFO target normal mode) ==="
{
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example test-pv64-example
    rm -f "$TARGET_LOG"
    xl create -p "$TARGET_CFG"
    tid=$(xl domid test-hvm64-xl054-target)
    xenstore-write "/local/domain/$tid/xl054/mode" "normal"
    xl unpause "$tid"
    wait_for_log "$TARGET_LOG" "Test result:" 15
    wait_for_exit test-hvm64-xl054-target 15 || xl destroy "$tid"
    echo "--- target normal console ---"
    cat "$TARGET_LOG"
} 2>&1 | tee "$OUTDIR/01-normal-baseline.txt"

echo "=== 2. Precondition verification (XSM_TARGET + controller_pause_count) ==="
{
    rm -f "$TARGET_LOG" "$STUB_LOG"
    xl create -p "$TARGET_CFG"
    tid=$(xl domid test-hvm64-xl054-target)
    xenstore-write "/local/domain/$tid/xl054/mode" "hold"
    xl unpause "$tid"
    wait_for_log "$TARGET_LOG" "XL054_TARGET_READY" 15
    echo "Target ready: domid=$tid"

    echo "--- 2a: Unlinked PV64 calling EVTCHNOP_reset on HVM target (expect -1 / -EPERM) ---"
    rm -f "$STUB_LOG"
    xl create -p "$STUB_CFG"
    sid=$(xl domid test-pv64-xl054-stub)
    xenstore-write "/local/domain/$sid/xl054/target" "$tid"
    xenstore-write "/local/domain/$sid/xl054/mode" "single"
    xl unpause "$sid"
    wait_for_log "$STUB_LOG" "XL054_STUB_SINGLE" 15
    wait_for_exit test-pv64-xl054-stub 15 || xl destroy "$sid"
    cat "$STUB_LOG"

    echo "--- 2b: Target-linked PV64 stubdom calling EVTCHNOP_reset on UNPAUSED HVM target (expect -22 / -EINVAL) ---"
    rm -f "$STUB_LOG"
    xl create -p "$STUB_CFG"
    sid=$(xl domid test-pv64-xl054-stub)
    "$WORKDIR/set_target" "$sid" "$tid"
    xenstore-write "/local/domain/$sid/xl054/target" "$tid"
    xenstore-write "/local/domain/$sid/xl054/mode" "single"
    xl unpause "$sid"
    wait_for_log "$STUB_LOG" "XL054_STUB_SINGLE" 15
    wait_for_exit test-pv64-xl054-stub 15 || xl destroy "$sid"
    cat "$STUB_LOG"

    echo "--- 2c: Target-linked PV64 stubdom calling EVTCHNOP_reset on PAUSED HVM target (expect 0) ---"
    xl pause "$tid"
    rm -f "$STUB_LOG"
    xl create -p "$STUB_CFG"
    sid=$(xl domid test-pv64-xl054-stub)
    "$WORKDIR/set_target" "$sid" "$tid"
    xenstore-write "/local/domain/$sid/xl054/target" "$tid"
    xenstore-write "/local/domain/$sid/xl054/mode" "single"
    xl unpause "$sid"
    wait_for_log "$STUB_LOG" "XL054_STUB_SINGLE" 15
    wait_for_exit test-pv64-xl054-stub 15 || xl destroy "$sid"
    cat "$STUB_LOG"

    xl destroy "$tid"
    wait_for_domid_gone "$tid" 10 || true
} 2>&1 | tee "$OUTDIR/02-preconditions.txt"

echo "=== 3. Variation A: Explicit xl -vvv destroy (unpaused target + looping stubdom, 5 trials) ==="
for trial in 1 2 3 4 5; do
    tlog="$OUTDIR/03-toolstack-trial${trial}.txt"
    trace="$OUTDIR/03-trace-trial${trial}.txt"
    rm -f "$TARGET_LOG" "$STUB_LOG" "$trace"
    {
        echo "--- Variation A Trial $trial (unpaused HVM target + looping PV64 stubdom -> xl -vvv destroy) ---"
        xl create -p "$TARGET_CFG"
        tid=$(xl domid test-hvm64-xl054-target)
        xenstore-write "/local/domain/$tid/xl054/mode" "hold"
        xl unpause "$tid"
        wait_for_log "$TARGET_LOG" "XL054_TARGET_READY" 15

        xl create -p "$STUB_CFG"
        sid=$(xl domid test-pv64-xl054-stub)
        "$WORKDIR/set_target" "$sid" "$tid"
        detach_dom0_qemu "$tid"
        xenstore-write "/local/domain/$tid/image/device-model-domid" "$sid"
        xenstore-write "/local/domain/$sid/target" "$tid"
        xenstore-write "/local/domain/$sid/xl054/target" "$tid"
        xenstore-write "/local/domain/$sid/xl054/mode" "loop"
        xl unpause "$sid"
        wait_for_log "$STUB_LOG" "XL054_STUB_RC_CHANGE" 15
        sleep 0.2

        echo "Before xl destroy: target=$tid stub=$sid"
        xl list
        echo "Running traced xl -vvv destroy $tid"
        LD_PRELOAD="$WORKDIR/libtrace_libxl.so" \
        XL054_TRACE_LOG="$trace" \
        XL054_TRACE_TARGET="$tid" \
        XL054_TRACE_STUB="$sid" \
        xl -vvv destroy "$tid" 2>&1 | tail -n 60

        wait_for_domid_gone "$tid" 5 || true
        echo "--- LD_PRELOAD trace ---"
        cat "$trace"
        echo "--- Stubdom console log ---"
        cat "$STUB_LOG"
        echo "--- Target console log ---"
        cat "$TARGET_LOG"
        echo "--- xl list after destroy ---"
        xl list
    } 2>&1 | tee "$tlog"
done

echo "=== 4. Variation B: Pre-paused HVM target + looping stubdom -> xl -vvv destroy (3 trials) ==="
for trial in 1 2 3; do
    tlog="$OUTDIR/04-prepaused-trial${trial}.txt"
    trace="$OUTDIR/04-prepaused-trace-trial${trial}.txt"
    rm -f "$TARGET_LOG" "$STUB_LOG" "$trace"
    {
        echo "--- Variation B Trial $trial (xl pause target, then xl -vvv destroy target) ---"
        xl create -p "$TARGET_CFG"
        tid=$(xl domid test-hvm64-xl054-target)
        xenstore-write "/local/domain/$tid/xl054/mode" "hold"
        xl unpause "$tid"
        wait_for_log "$TARGET_LOG" "XL054_TARGET_READY" 15

        xl create -p "$STUB_CFG"
        sid=$(xl domid test-pv64-xl054-stub)
        "$WORKDIR/set_target" "$sid" "$tid"
        detach_dom0_qemu "$tid"
        xenstore-write "/local/domain/$tid/image/device-model-domid" "$sid"
        xenstore-write "/local/domain/$sid/target" "$tid"
        xenstore-write "/local/domain/$sid/xl054/target" "$tid"
        xenstore-write "/local/domain/$sid/xl054/mode" "loop"
        xl unpause "$sid"
        wait_for_log "$STUB_LOG" "XL054_STUB_RC_CHANGE" 15

        echo "Pausing target $tid while stubdom $sid is looping..."
        xl pause "$tid"
        sleep 0.2
        echo "xl list after pause:"
        xl list
        echo "Running traced xl -vvv destroy $tid"
        LD_PRELOAD="$WORKDIR/libtrace_libxl.so" \
        XL054_TRACE_LOG="$trace" \
        XL054_TRACE_TARGET="$tid" \
        XL054_TRACE_STUB="$sid" \
        xl -vvv destroy "$tid" 2>&1 | tail -n 60

        wait_for_domid_gone "$tid" 5 || true
        echo "--- LD_PRELOAD trace ---"
        cat "$trace"
        echo "--- Stubdom console log ---"
        cat "$STUB_LOG"
        echo "--- xl list after destroy ---"
        xl list
    } 2>&1 | tee "$tlog"
done

echo "=== 5. Variation C: Guest-initiated poweroff -> xl automatic libxl_domain_destroy (3 trials) ==="
for trial in 1 2 3; do
    tlog="$OUTDIR/05-poweroff-trial${trial}.txt"
    trace="$OUTDIR/05-poweroff-trace-trial${trial}.txt"
    rm -f "$TARGET_LOG" "$STUB_LOG" "$trace"
    {
        echo "--- Variation C Trial $trial (guest self-poweroff -> traced xl -F destroy) ---"
        LD_PRELOAD="$WORKDIR/libtrace_libxl.so" \
        XL054_TRACE_LOG="$trace" \
        xl create -F -p "$TARGET_CFG" >"$OUTDIR/05-xl-fg-trial${trial}.log" 2>&1 &
        xlpid=$!
        for _ in $(seq 1 200); do
            tid=$(xl domid test-hvm64-xl054-target 2>/dev/null || true)
            if [ -n "$tid" ] && [ -S "/var/run/xen/qmp-libxl-$tid" ]; then
                break
            fi
            sleep 0.05
        done
        sleep 0.1
        xenstore-write "/local/domain/$tid/xl054/mode" "wait-exit"
        xenstore-write "/local/domain/$tid/xl054/exit" "0"
        xl unpause "$tid"
        wait_for_log "$TARGET_LOG" "XL054_TARGET_READY" 15

        xl create -p "$STUB_CFG"
        sid=$(xl domid test-pv64-xl054-stub)
        "$WORKDIR/set_target" "$sid" "$tid"
        detach_dom0_qemu "$tid"
        xenstore-write "/local/domain/$tid/image/device-model-domid" "$sid"
        xenstore-write "/local/domain/$sid/target" "$tid"
        xenstore-write "/local/domain/$sid/xl054/target" "$tid"
        xenstore-write "/local/domain/$sid/xl054/mode" "loop"
        xl unpause "$sid"
        wait_for_log "$STUB_LOG" "XL054_STUB_RC_CHANGE" 15
        sleep 0.2

        echo "Triggering guest self-poweroff for target=$tid stub=$sid (xlpid=$xlpid)"
        xenstore-write "/local/domain/$tid/xl054/exit" "1"
        wait "$xlpid" || true
        wait_for_domid_gone "$tid" 5 || true
        wait_for_domid_gone "$sid" 5 || true

        echo "--- LD_PRELOAD trace (domid=$tid, stub=$sid) ---"
        cat "$trace"
        echo "--- Stubdom console log ---"
        cat "$STUB_LOG"
        echo "--- Target console log ---"
        cat "$TARGET_LOG"
        echo "--- xl list after poweroff ---"
        xl list
    } 2>&1 | tee "$tlog"
done

echo "=== 6. xl dmesg tail ==="
xl dmesg | tail -n 80 | tee "$OUTDIR/06-xl-dmesg-tail.txt"
echo "ALL_TOOLSTACK_CHECKS_DONE"
