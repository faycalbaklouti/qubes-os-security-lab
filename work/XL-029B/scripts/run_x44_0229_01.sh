#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_0229_01_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

gcc -O2 -g -Wall -Wextra -o /root/libxl_suspend_harness /root/libxl_suspend_harness.c \
    -lxenlight -lxentoollog -lpthread
gcc -O2 -g -Wall -Wextra -o /root/libxl_vif_harness /root/libxl_vif_harness.c \
    -lxenlight -lxentoollog -lpthread

make -C /opt/xtf -j4

wait_xs_state() {
    local domid="$1"
    local prefix="$2"
    for _ in $(seq 1 200); do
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

create_xtf_hvm() {
    local name="$1"
    local mode="$2"
    local spin_sec="$3"
    local expect_val="$4"
    xl destroy "$name" 2>/dev/null || true
    cat > "/tmp/${name}.cfg" <<EOF
name = "${name}"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/xl029b/test-hvm64-xl029b"
device_model_version = "qemu-xen"
EOF
    xl create -p "/tmp/${name}.cfg" >/dev/null
    local domid
    domid=$(xl domid "$name")
    xenstore-write "/local/domain/$domid/data/mode" "$mode"
    xenstore-write "/local/domain/$domid/data/spin_sec" "$spin_sec"
    xenstore-write "/local/domain/$domid/data/xs_expect" "$expect_val"
    xenstore-write "/local/domain/$domid/data/tsc_mhz" "3000"
    xl unpause "$domid"
    echo "$domid"
}

echo "=== PART A1: NORMAL-USE PV-CONTROL SUSPEND ACK ==="
DOMID=$(create_xtf_hvm "xl029b-29-norm" "xs-normal-ack" "10" "suspend")
wait_xs_state "$DOMID" "ready" >/dev/null
/root/libxl_suspend_harness suspend "$DOMID" 0.05 \
    > "$OUTDIR/ctrl_normal_ack.out" 2> "$OUTDIR/ctrl_normal_ack.err"
cat "$OUTDIR/ctrl_normal_ack.out"
xl destroy "$DOMID" 2>/dev/null || true

echo "=== PART A2: HVM XTF SYNC (1:1 XS_WRITE) FLOOD ON control/shutdown (75s) ==="
for run in 1 2 3; do
    echo "--- sync run${run} ---"
    DOMID=$(create_xtf_hvm "xl029b-29-sync${run}" "xs-flood-sync" "75" "suspend")
    wait_xs_state "$DOMID" "ready" >/dev/null
    /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
        > "$OUTDIR/hvm_sync_run${run}.out" 2> "$OUTDIR/hvm_sync_run${run}.err" &
    HPID=$!
    if [ "$run" -eq 1 ]; then
        sleep 65
        {
            echo "--- GDB SNAPSHOT at t=65s pid=$HPID ---"
            if kill -0 "$HPID" 2>/dev/null; then
                ps -p "$HPID" -o pid,pcpu,etime,stat,comm --no-headers || true
                grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$HPID/status" || true
                echo "xswait_timeout_lines_at_65s=$(grep -c 'xswait timeout' "$OUTDIR/hvm_sync_run${run}.err" || true)"
                gdb -batch -p "$HPID" -ex "thread apply all bt 15" || true
            else
                echo "harness exited before t=65s"
            fi
        } > "$OUTDIR/hvm_sync_run1.gdb.log" 2>&1
    fi
    wait "$HPID" || true
    cat "$OUTDIR/hvm_sync_run${run}.out"
    grep -E "xswait timeout|guest didn't acknowledge|complete, rc=" "$OUTDIR/hvm_sync_run${run}.err" | tail -n 10 || true
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/hvm_sync_run1.gdb.log"
    fi
    cat "/var/log/xen/console/guest-xl029b-29-sync${run}.log" 2>/dev/null | tail -n 10 || true
    xl destroy "$DOMID" 2>/dev/null || true
done

echo "=== PART A3: HVM XTF PIPELINED (8-INFLIGHT XS_WRITE) FLOOD ON control/shutdown (75s) ==="
for run in 1 2 3; do
    echo "--- pipe run${run} ---"
    DOMID=$(create_xtf_hvm "xl029b-29-pipe${run}" "xs-flood-pipe" "75" "suspend")
    wait_xs_state "$DOMID" "ready" >/dev/null
    /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
        > "$OUTDIR/hvm_pipe_run${run}.out" 2> "$OUTDIR/hvm_pipe_run${run}.err" &
    HPID=$!
    if [ "$run" -eq 1 ]; then
        sleep 65
        {
            echo "--- GDB SNAPSHOT at t=65s pid=$HPID ---"
            if kill -0 "$HPID" 2>/dev/null; then
                ps -p "$HPID" -o pid,pcpu,etime,stat,comm --no-headers || true
                grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$HPID/status" || true
                echo "xswait_timeout_lines_at_65s=$(grep -c 'xswait timeout' "$OUTDIR/hvm_pipe_run${run}.err" || true)"
                gdb -batch -p "$HPID" -ex "thread apply all bt 15" || true
            else
                echo "harness exited before t=65s"
            fi
        } > "$OUTDIR/hvm_pipe_run1.gdb.log" 2>&1
    fi
    wait "$HPID" || true
    cat "$OUTDIR/hvm_pipe_run${run}.out"
    grep -E "xswait timeout|guest didn't acknowledge|complete, rc=" "$OUTDIR/hvm_pipe_run${run}.err" | tail -n 10 || true
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/hvm_pipe_run1.gdb.log"
    fi
    cat "/var/log/xen/console/guest-xl029b-29-pipe${run}.log" 2>/dev/null | tail -n 10 || true
    xl destroy "$DOMID" 2>/dev/null || true
done

echo "=== X44-0229-01 HVM PART DONE ($TAG) ==="
