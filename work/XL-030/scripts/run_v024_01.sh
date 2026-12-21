#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl030_logs_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

echo "=== BUILD HARNESS ($TAG) ==="
gcc -O2 -g -Wall -Wextra -o /root/test_qmp_ctxlock /root/test_qmp_ctxlock.c \
    -lxenlight -lxentoollog -lpthread

echo "=== META & VERSIONS ($TAG) ==="
{
    echo "hostname: $(hostname)"
    echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
    echo "ksm_run: $(cat /sys/kernel/mm/ksm/run)"
    echo "uname: $(uname -a)"
    echo "gcc: $(gcc --version | head -n 1)"
    echo "ldd_xl:"
    ldd "$(command -v xl)" | grep -E "xenlight|yajl|json" || true
    echo "ldd_harness:"
    ldd /root/test_qmp_ctxlock | grep -E "xenlight|yajl|json" || true
    echo "xl_info:"
    xl info
} | tee "$OUTDIR/versions.log"

echo "=== NORMAL-USE CHECK 1: XTF HVM64 GUEST ==="
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example 2>&1 | tee "$OUTDIR/normal-xtf-hvm64.log"

cat > /tmp/xl030-hvm.cfg <<'EOF'
name = "xl030-hvm"
type = "hvm"
memory = 128
vcpus = 1
kernel = "/opt/xtf/tests/example/test-hvm64-example"
device_model_version = "qemu-xen"
EOF

xl create -p /tmp/xl030-hvm.cfg
DOMID="$(xl domid xl030-hvm)"
QMP_SOCK="/var/run/xen/qmp-libxl-${DOMID}"
echo "Created paused HVM64 domain domid=$DOMID sock=$QMP_SOCK"

cleanup() {
    if [ -n "${DOMID:-}" ]; then
        xl destroy "$DOMID" 2>/dev/null || true
    fi
    rm -f /tmp/xl030-hvm.cfg /tmp/qmp_ready
}
trap cleanup EXIT

echo "=== NORMAL-USE CHECK 2: REAL QEMU QMP via xl list -l and harness ==="
{
    echo "--- real QEMU xl list -l ---"
    t0=$(date +%s.%N)
    xl list -l "$DOMID" > "$OUTDIR/normal-xl-list.json"
    t1=$(date +%s.%N)
    awk -v s="$t0" -v e="$t1" 'BEGIN{printf "normal_xl_list_elapsed_s=%.3f\n", e-s}'
    head -n 25 "$OUTDIR/normal-xl-list.json"
    echo "--- real QEMU test_qmp_ctxlock ---"
    /root/test_qmp_ctxlock "$DOMID"
} 2>&1 | tee "$OUTDIR/normal-real-qemu.log"

run_case() {
    local case_name="$1"
    local mode="$2"
    local duration="$3"
    local hold_after="$4"
    local client="$5"
    local take_gdb="$6"

    echo "=== CASE: $case_name (mode=$mode duration=$duration client=$client gdb=$take_gdb) ==="
    rm -f /tmp/qmp_ready
    python3 /root/mock_qmp_server.py \
        --socket "$QMP_SOCK" \
        --mode "$mode" \
        --duration "$duration" \
        --hold-after "$hold_after" \
        --sndbuf 4096 \
        --ready-file /tmp/qmp_ready \
        > "$OUTDIR/${case_name}.server.log" 2>&1 &
    local srv_pid=$!

    for _ in $(seq 1 50); do
        [ -f /tmp/qmp_ready ] && break
        sleep 0.1
    done

    if [ "$client" = "harness" ]; then
        /root/test_qmp_ctxlock "$DOMID" \
            > "$OUTDIR/${case_name}.client.out" \
            2> "$OUTDIR/${case_name}.client.err" &
        local cli_pid=$!
    else
        (
            t0=$(date +%s.%N)
            echo "XL_START pid=$$ domid=$DOMID"
            xl -vvv list -l "$DOMID"
            rc=$?
            t1=$(date +%s.%N)
            awk -v s="$t0" -v e="$t1" -v r="$rc" 'BEGIN{printf "XL_DONE rc=%d elapsed_s=%.3f\n", r, e-s}'
        ) > "$OUTDIR/${case_name}.client.out" 2> "$OUTDIR/${case_name}.client.err" &
        local cli_pid=$!
    fi

    if [ "$take_gdb" = "yes" ]; then
        sleep 13
        local target_pid="$cli_pid"
        if [ "$client" = "xl" ]; then
            target_pid="$(pgrep -P "$cli_pid" -x xl || pgrep -nx xl || echo "$cli_pid")"
        fi
        echo "--- GDB SNAPSHOT at t=13s (past 10s LIBXL_QMP_CMD_TIMEOUT) pid=$target_pid ---" \
            > "$OUTDIR/${case_name}.gdb.log"
        if kill -0 "$target_pid" 2>/dev/null; then
            grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$target_pid/status" \
                >> "$OUTDIR/${case_name}.gdb.log" 2>&1 || true
            gdb -batch -p "$target_pid" -ex "thread apply all bt 15" \
                >> "$OUTDIR/${case_name}.gdb.log" 2>&1 || true
        else
            echo "target_pid $target_pid already exited before t=13s" >> "$OUTDIR/${case_name}.gdb.log"
        fi
    fi

    wait "$cli_pid" || true
    wait "$srv_pid" || true

    echo "--- ${case_name} server log ---"
    cat "$OUTDIR/${case_name}.server.log"
    echo "--- ${case_name} client out ---"
    cat "$OUTDIR/${case_name}.client.out"
    echo "--- ${case_name} client err (tail 30) ---"
    tail -n 30 "$OUTDIR/${case_name}.client.err"
    if [ "$take_gdb" = "yes" ]; then
        echo "--- ${case_name} gdb snapshot ---"
        cat "$OUTDIR/${case_name}.gdb.log"
    fi
}

run_case "ctrl_normal_mock" "normal" 0 5 "harness" "no"
run_case "ctrl_silent_harness" "silent" 0 20 "harness" "no"
run_case "ctrl_silent_xl" "silent" 0 20 "xl" "no"
run_case "defect_stream_run1" "stream" 20 30 "harness" "yes"
run_case "defect_stream_run2" "stream" 20 30 "harness" "no"
run_case "defect_stream_run3" "stream" 20 30 "harness" "no"
run_case "defect_stream_xl" "stream" 20 30 "xl" "yes"
run_case "defect_pregreeting" "pre-greeting" 20 30 "harness" "no"

echo "=== ALL CASES DONE ($TAG) ==="
