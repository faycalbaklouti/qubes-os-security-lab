#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_0231_01_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

gcc -O2 -g -Wall -Wextra -o /root/libxl_qmp_harness /root/libxl_qmp_harness.c \
    -lxenlight -lxentoollog -lpthread

cat > /tmp/xl029b-qmp-hvm.cfg <<'EOF'
name = "xl029b-qmp-hvm"
type = "hvm"
memory = 128
vcpus = 1
kernel = "/opt/xtf/tests/example/test-hvm64-example"
device_model_version = "qemu-xen"
EOF

xl destroy xl029b-qmp-hvm 2>/dev/null || true
xl create -p /tmp/xl029b-qmp-hvm.cfg
DOMID="$(xl domid xl029b-qmp-hvm)"
QMP_SOCK="/var/run/xen/qmp-libxl-${DOMID}"
echo "Created paused HVM64 domid=$DOMID sock=$QMP_SOCK"

cleanup() {
    xl destroy "$DOMID" 2>/dev/null || true
    rm -f /tmp/xl029b-qmp-hvm.cfg /tmp/qmp_ready
}
trap cleanup EXIT

echo "=== NORMAL-USE CHECK: REAL QEMU ==="
{
    t0=$(date +%s.%N)
    xl list -l "$DOMID" > "$OUTDIR/normal-xl-list.json"
    t1=$(date +%s.%N)
    awk -v s="$t0" -v e="$t1" 'BEGIN{printf "normal_xl_list_elapsed_s=%.3f\n", e-s}'
    /root/libxl_qmp_harness "$DOMID" 0.01
} 2>&1 | tee "$OUTDIR/normal-real-qemu.log"

run_qmp_case() {
    local name="$1"
    local mode="$2"
    local arg_flag="$3"
    local arg_val="$4"
    local send_reply="$5"
    local take_gdb="$6"
    local gdb_delay="$7"

    echo "=== CASE $name ==="
    rm -f /tmp/qmp_ready
    local extra=()
    if [ "$send_reply" = "yes" ]; then
        extra+=(--send-reply)
    fi
    if [ -n "$arg_flag" ]; then
        extra+=("$arg_flag" "$arg_val")
    fi

    python3 /root/qmp_ptradd_server.py \
        --socket "$QMP_SOCK" \
        --mode "$mode" \
        --hold-after 15 \
        --ready-file /tmp/qmp_ready \
        "${extra[@]}" \
        > "$OUTDIR/${name}.server.log" 2>&1 &
    local srv_pid=$!

    for _ in $(seq 1 100); do
        [ -f /tmp/qmp_ready ] && break
        sleep 0.05
    done

    /root/libxl_qmp_harness "$DOMID" 0.3 \
        > "$OUTDIR/${name}.client.out" \
        2> "$OUTDIR/${name}.client.err" &
    local cli_pid=$!

    if [ "$take_gdb" = "yes" ]; then
        sleep "$gdb_delay"
        if kill -0 "$cli_pid" 2>/dev/null; then
            {
                echo "--- GDB SNAPSHOT at t=${gdb_delay}s pid=$cli_pid ---"
                grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$cli_pid/status" || true
                gdb -batch -p "$cli_pid" -ex "thread apply all bt 15" || true
            } > "$OUTDIR/${name}.gdb.log" 2>&1
        else
            echo "client exited before t=${gdb_delay}s" > "$OUTDIR/${name}.gdb.log"
        fi
    fi

    wait "$cli_pid" || true
    wait "$srv_pid" || true

    cat "$OUTDIR/${name}.server.log"
    cat "$OUTDIR/${name}.client.out"
    if [ "$take_gdb" = "yes" ]; then
        cat "$OUTDIR/${name}.gdb.log"
    fi
}

run_qmp_case "ctrl_normal_mock" "normal" "" "" "yes" "no" 0
run_qmp_case "ctrl_silent" "silent" "" "" "no" "no" 0

run_qmp_case "single_32k"  "single-msg" "--elements" "32768"  "yes" "no" 0
run_qmp_case "single_64k"  "single-msg" "--elements" "65536"  "yes" "no" 0
run_qmp_case "single_128k" "single-msg" "--elements" "131072" "yes" "no" 0
run_qmp_case "single_256k_run1" "single-msg" "--elements" "262144" "yes" "yes" 12
run_qmp_case "single_256k_run2" "single-msg" "--elements" "262144" "yes" "no" 0
run_qmp_case "single_256k_run3" "single-msg" "--elements" "262144" "yes" "no" 0

run_qmp_case "single_256k_noreply" "single-msg" "--elements" "262144" "no" "no" 0

run_qmp_case "multi_128k" "multi-event" "--total-bytes" "131072"  "yes" "no" 0
run_qmp_case "multi_256k" "multi-event" "--total-bytes" "262144"  "yes" "no" 0
run_qmp_case "multi_512k" "multi-event" "--total-bytes" "524288"  "yes" "no" 0
run_qmp_case "multi_1m_run1" "multi-event" "--total-bytes" "1048576" "yes" "yes" 12
run_qmp_case "multi_1m_run2" "multi-event" "--total-bytes" "1048576" "yes" "no" 0
run_qmp_case "multi_1m_run3" "multi-event" "--total-bytes" "1048576" "yes" "no" 0

echo "=== X44-0231-01 DONE ($TAG) ==="
