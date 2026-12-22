#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_0226_04_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

gcc -O2 -g -Wall -Wextra -o /root/libxl_suspend_harness /root/libxl_suspend_harness.c \
    -lxenlight -lxentoollog -lpthread
gcc -O2 -g -Wall -Wextra -o /root/libxl_softreset_harness /root/libxl_softreset_harness.c \
    -lxenlight -lxentoollog -lxenstore -lpthread

make -C /opt/xtf -j4

dump_dom0_interdomain_evtchns() {
    local target_domid="$1"
    local label="$2"
    xl debug-keys e
    sleep 0.3
    local dom0_block
    dom0_block=$(xl dmesg | awk '
        /Event channel information for domain 0:/ {buf=""; in0=1; next}
        /Event channel information for domain / {in0=0}
        in0 {buf = buf $0 "\n"}
        END {printf "%s", buf}
    ')
    local matches total_ports s2_count
    matches=$(printf '%s\n' "$dom0_block" | grep -E "s=3 .* d=${target_domid} p=[0-9]+" || true)
    total_ports=$(printf '%s\n' "$dom0_block" | grep -cE "s=[0-9]+ " || true)
    s2_count=$(printf '%s\n' "$dom0_block" | grep -cE "s=2 " || true)
    local cnt
    if [ -z "$matches" ]; then
        cnt=0
    else
        cnt=$(printf '%s\n' "$matches" | wc -l)
    fi
    echo "EVTCHN_CHECK label=${label} target_domid=${target_domid} dom0_s3_target=${cnt} dom0_s2_unbound=${s2_count} dom0_total_ports=${total_ports}"
    if [ -n "$matches" ]; then
        printf '%s\n' "$matches"
    fi
}

wait_xs_state() {
    local domid="$1"
    local prefix="$2"
    for _ in $(seq 1 150); do
        local st
        st=$(xenstore-read "/local/domain/$domid/data/state" 2>/dev/null || true)
        case "$st" in
            ${prefix}*) echo "$st"; return 0 ;;
        esac
        sleep 0.1
    done
    echo "TIMEOUT"
    return 1
}

for run in 1 2 3; do
    echo "=== PART A SUSPEND/RESUME CYCLES run${run} (5 cycles) ==="
    NAME="xl029b-04-sus${run}"
    xl destroy "$NAME" 2>/dev/null || true
    rm -f /tmp/xl029b_hold_sus /var/run/xen/suspend-evtchn-*.lock
    cat > "/tmp/${NAME}.cfg" <<EOF
name = "${NAME}"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/xl029b/test-hvm64-xl029b"
device_model_version = "qemu-xen"
EOF
    xl create -p "/tmp/${NAME}.cfg" >/dev/null
    DOMID=$(xl domid "$NAME")
    xenstore-write "/local/domain/$DOMID/data/mode" "evtchn-suspend-cycles"
    xenstore-write "/local/domain/$DOMID/data/cycles" "5"
    xl unpause "$DOMID"
    ST=$(wait_xs_state "$DOMID" "ready:1:")
    echo "guest_domid=$DOMID init_state=$ST"

    dump_dom0_interdomain_evtchns "$DOMID" "sus_run${run}_before"

    /root/libxl_suspend_harness cycles "$DOMID" 5 0 /tmp/xl029b_hold_sus \
        > "$OUTDIR/sus_run${run}.out" 2> "$OUTDIR/sus_run${run}.err" &
    HPID=$!

    for _ in $(seq 1 200); do
        [ -f /tmp/xl029b_hold_sus ] && break
        sleep 0.1
    done

    echo "--- /proc/$HPID/fd suspend-evtchn lock FDs ---"
    ls -l "/proc/$HPID/fd" | grep "suspend-evtchn-" || true
    dump_dom0_interdomain_evtchns "$DOMID" "sus_run${run}_after5_while_alive"

    if [ "$run" -eq 1 ]; then
        echo "--- Second-process lock contention test while harness holds leaked F_WRLCK ---"
        /root/libxl_suspend_harness locktest "$DOMID" \
            > "$OUTDIR/sus_run1_locktest.out" 2> "$OUTDIR/sus_run1_locktest.err" || true
        cat "$OUTDIR/sus_run1_locktest.out"
        grep -E "fcntl|lock|Suspend event channel|complete, rc=" "$OUTDIR/sus_run1_locktest.err" || true
    fi

    rm -f /tmp/xl029b_hold_sus
    wait "$HPID" || true
    cat "$OUTDIR/sus_run${run}.out"
    dump_dom0_interdomain_evtchns "$DOMID" "sus_run${run}_after_exit"
    xl destroy "$DOMID" 2>/dev/null || true
done

echo "=== PART A2 REUSED-PORT SUSPEND CHECK (suspend_cancel=1) ==="
NAME="xl029b-04-reuse"
xl destroy "$NAME" 2>/dev/null || true
rm -f /var/run/xen/suspend-evtchn-*.lock
cat > "/tmp/${NAME}.cfg" <<EOF
name = "${NAME}"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/xl029b/test-hvm64-xl029b"
device_model_version = "qemu-xen"
EOF
xl create -p "/tmp/${NAME}.cfg" >/dev/null
DOMID=$(xl domid "$NAME")
xenstore-write "/local/domain/$DOMID/data/mode" "evtchn-reuse-port"
xenstore-write "/local/domain/$DOMID/data/cycles" "2"
xl unpause "$DOMID"
wait_xs_state "$DOMID" "ready:1:" >/dev/null
/root/libxl_suspend_harness cycles "$DOMID" 2 1 \
    > "$OUTDIR/reuse_port.out" 2> "$OUTDIR/reuse_port.err" || true
cat "$OUTDIR/reuse_port.out"
grep -E "failed to bind|Suspend event channel|complete, rc=" "$OUTDIR/reuse_port.err" || true
xl destroy "$DOMID" 2>/dev/null || true

for run in 1 2 3; do
    echo "=== PART B GUEST-INITIATED SOFT RESET CYCLES run${run} (10 cycles) ==="
    NAME="xl029b-04-sr${run}"
    xl destroy "$NAME" 2>/dev/null || true
    rm -f /tmp/xl029b_hold_sr /var/run/xen/suspend-evtchn-*.lock
    cat > "/tmp/${NAME}.cfg" <<EOF
name = "${NAME}"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/xl029b/test-hvm64-xl029b"
device_model_version = "qemu-xen"
on_soft_reset = "soft-reset"
EOF
    xl create -p "/tmp/${NAME}.cfg" >/dev/null
    DOMID=$(xl domid "$NAME")
    xenstore-write "/local/domain/$DOMID/data/mode" "soft-reset"
    xenstore-write "/local/domain/$DOMID/data/cycles" "10"

    dump_dom0_interdomain_evtchns "$DOMID" "sr_run${run}_before"

    /root/libxl_softreset_harness "$DOMID" 10 /tmp/xl029b_hold_sr \
        > "$OUTDIR/sr_run${run}.out" 2> "$OUTDIR/sr_run${run}.err" &
    HPID=$!
    sleep 0.5
    xl unpause "$DOMID"

    for _ in $(seq 1 600); do
        [ -f /tmp/xl029b_hold_sr ] && break
        kill -0 "$HPID" 2>/dev/null || break
        sleep 0.2
    done

    if kill -0 "$HPID" 2>/dev/null; then
        echo "--- /proc/$HPID/fd suspend-evtchn lock FDs ---"
        ls -l "/proc/$HPID/fd" | grep "suspend-evtchn-" || true
        dump_dom0_interdomain_evtchns "$DOMID" "sr_run${run}_after10_while_alive"
    fi

    rm -f /tmp/xl029b_hold_sr
    wait "$HPID" || true
    cat "$OUTDIR/sr_run${run}.out"
    tail -n 20 "$OUTDIR/sr_run${run}.err" || true
    xl destroy "$DOMID" 2>/dev/null || true
done

echo "=== PART C CONTROL: NORMAL-USE SUSPEND WITHOUT device/suspend/event-channel (0 leaked FDs) ==="
NAME="xl029b-04-ctrl"
xl destroy "$NAME" 2>/dev/null || true
cat > "/tmp/${NAME}.cfg" <<EOF
name = "${NAME}"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/xl029b/test-hvm64-xl029b"
device_model_version = "qemu-xen"
EOF
xl create -p "/tmp/${NAME}.cfg" >/dev/null
DOMID=$(xl domid "$NAME")
xenstore-write "/local/domain/$DOMID/data/mode" "xs-normal-ack"
xl unpause "$DOMID"
wait_xs_state "$DOMID" "ready" >/dev/null
/root/libxl_suspend_harness suspend "$DOMID" 0.05 \
    > "$OUTDIR/ctrl_no_evtchn.out" 2> "$OUTDIR/ctrl_no_evtchn.err"
cat "$OUTDIR/ctrl_no_evtchn.out"
xl destroy "$DOMID" 2>/dev/null || true

echo "=== X44-0226-04 DONE ($TAG) ==="
