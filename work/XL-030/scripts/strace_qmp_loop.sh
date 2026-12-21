#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl030_logs_${TAG}"
mkdir -p "$OUTDIR"

cat > /tmp/xl030-hvm-strace.cfg <<'EOF'
name = "xl030-hvm-strace"
type = "hvm"
memory = 128
vcpus = 1
kernel = "/opt/xtf/tests/example/test-hvm64-example"
device_model_version = "qemu-xen"
EOF

xl create -p /tmp/xl030-hvm-strace.cfg
DOMID="$(xl domid xl030-hvm-strace)"
QMP_SOCK="/var/run/xen/qmp-libxl-${DOMID}"

cleanup() {
    xl destroy "$DOMID" 2>/dev/null || true
    rm -f /tmp/xl030-hvm-strace.cfg /tmp/qmp_ready_strace
}
trap cleanup EXIT

rm -f /tmp/qmp_ready_strace
python3 /root/mock_qmp_server.py \
    --socket "$QMP_SOCK" \
    --mode stream \
    --duration 15 \
    --hold-after 20 \
    --sndbuf 4096 \
    --ready-file /tmp/qmp_ready_strace \
    > "$OUTDIR/strace_stream.server.log" 2>&1 &
SRV_PID=$!

for _ in $(seq 1 50); do
    [ -f /tmp/qmp_ready_strace ] && break
    sleep 0.1
done

strace -tt -T -e trace=connect,poll,ppoll,read,close -s 32 \
    -o "$OUTDIR/strace_stream.trace" \
    xl -vvv list -l "$DOMID" \
    > "$OUTDIR/strace_stream.out" \
    2> "$OUTDIR/strace_stream.err" || true

wait "$SRV_PID" || true

QMP_FD="$(awk '/connect\(/ && /qmp-libxl-/ { sub(/^.*connect\(/, ""); sub(/,.*$/, ""); print; exit }' "$OUTDIR/strace_stream.trace")"
echo "QMP_FD=$QMP_FD"
echo "=== QMP_FD read/poll/close summary ==="
grep -E "(connect\(${QMP_FD},|read\(${QMP_FD},|poll\(.*fd=${QMP_FD}|close\(${QMP_FD}\))" "$OUTDIR/strace_stream.trace" | head -n 15
echo "..."
grep -E "(connect\(${QMP_FD},|read\(${QMP_FD},|poll\(.*fd=${QMP_FD}|close\(${QMP_FD}\))" "$OUTDIR/strace_stream.trace" | tail -n 15
echo "=== Counts on QMP_FD=$QMP_FD ==="
echo "total_read_calls=$(grep -c "read(${QMP_FD}," "$OUTDIR/strace_stream.trace" || true)"
echo "eagain_reads=$(grep -c "read(${QMP_FD},.*EAGAIN" "$OUTDIR/strace_stream.trace" || true)"
echo "poll_calls_with_qmp_fd=$(grep -c "poll(.*fd=${QMP_FD}" "$OUTDIR/strace_stream.trace" || true)"
