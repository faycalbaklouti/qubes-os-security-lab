#!/bin/bash
set -euo pipefail

GUEST_TYPE="${1:-pvh}"
MODE="${2:-grant}"
MEM_MB="${3:-256}"
MAXMEM_MB="${4:-260}"
PCPU="${5:-2}"
WITH_PROBE="${6:-1}"
RAISE_MAXMEM="${7:-0}"
PROBE_MS="${8:-2000}"
WITH_TRACE="${9:-0}"
BIN_DIR="${BIN_DIR:-/opt/xtf/tests}"

BENCH_BIN="${BIN_DIR}/xl017-pod-bench/test-hvm64-xl017-pod-bench"
PROBE_BIN="${BIN_DIR}/xl017-sched-probe/test-hvm64-xl017-sched-probe"

NAME="xl017-bench"
PNAME="xl017-probe"
BLOG="/var/log/xen/console/guest-${NAME}.log"
PLOG="/var/log/xen/console/guest-${PNAME}.log"
WORK="/tmp/xl017-run"
mkdir -p "$WORK"

XTPID=""
cleanup() {
    [ -n "$XTPID" ] && kill "$XTPID" 2>/dev/null && wait "$XTPID" 2>/dev/null || true
    xl destroy "$NAME" 2>/dev/null || true
    xl destroy "$PNAME" 2>/dev/null || true
}
trap cleanup EXIT

xl destroy "$NAME" 2>/dev/null || true
xl destroy "$PNAME" 2>/dev/null || true
rm -f "$BLOG" "$PLOG" "$WORK/trace.bin"

if [ "$GUEST_TYPE" = "pvh" ]; then
    cat > "$WORK/bench.cfg" <<EOF
name = "$NAME"
type = "pvh"
vcpus = 1
memory = $MEM_MB
maxmem = $MAXMEM_MB
cpus = "$PCPU"
kernel = "$BENCH_BIN"
on_reboot = "destroy"
EOF
else
    cat > "$WORK/bench.cfg" <<EOF
name = "$NAME"
type = "hvm"
vcpus = 1
memory = $MEM_MB
maxmem = $MAXMEM_MB
cpus = "$PCPU"
firmware_override = "$BENCH_BIN"
on_reboot = "destroy"
EOF
fi

cat > "$WORK/probe.cfg" <<EOF
name = "$PNAME"
type = "pvh"
vcpus = 1
memory = 16
cpus = "$PCPU"
kernel = "$PROBE_BIN"
on_reboot = "destroy"
EOF

dump_pod() {
    local domid="$1"
    local label="$2"
    xl debug-keys q
    sleep 0.1
    echo "=== POD_STATE $label domid=$domid ==="
    xl dmesg | awk -v d="General information for domain ${domid}:" '
        index($0, d) { show=1; buf="" }
        show { buf = buf $0 "\n" }
        show && /VCPU information/ { last=buf; show=0 }
        END { printf "%s", last }
    ' | grep -E "General information for domain|nr_pages=|PoD entries=" || true
}

wait_log() {
    local file="$1"
    local pat="$2"
    local dom="$3"
    local max_it="${4:-600}"
    local i=0
    while [ "$i" -lt "$max_it" ]; do
        if [ -f "$file" ] && grep -q "$pat" "$file" 2>/dev/null; then
            return 0
        fi
        if ! xl domid "$dom" >/dev/null 2>&1; then
            return 2
        fi
        sleep 0.05
        i=$((i + 1))
    done
    return 1
}

echo "=== RUN type=$GUEST_TYPE mode=$MODE mem=${MEM_MB}M maxmem=${MAXMEM_MB}M pcpu=$PCPU probe=$WITH_PROBE raise_maxmem=$RAISE_MAXMEM trace=$WITH_TRACE ==="

xl create -p "$WORK/bench.cfg" >/dev/null
DOMID="$(xl domid "$NAME")"
if [ "$RAISE_MAXMEM" = "1" ]; then
    xl mem-max "$NAME" "${MAXMEM_MB}m"
fi
xenstore-write "/local/domain/${DOMID}/xl017/mode" "$MODE"
xenstore-write "/local/domain/${DOMID}/xl017/go" "0"
xenstore-write "/local/domain/${DOMID}/xl017/finish" "0"
xenstore-chmod -r "/local/domain/${DOMID}/xl017" "r${DOMID}"

dump_pod "$DOMID" "BOOT"

xl unpause "$NAME"
wait_log "$BLOG" "READY_FOR_MEASURE" "$NAME" 2400 || echo "WARN: bench did not reach READY_FOR_MEASURE"

if xl domid "$NAME" >/dev/null 2>&1; then
    dump_pod "$DOMID" "PRE_MEASURE"

    if [ "$WITH_PROBE" = "1" ]; then
        xl create -p "$WORK/probe.cfg" >/dev/null
        PDOM="$(xl domid "$PNAME")"
        xenstore-write "/local/domain/${PDOM}/xl017/ms" "$PROBE_MS"
        xenstore-chmod -r "/local/domain/${PDOM}/xl017" "r${PDOM}"
        xl unpause "$PNAME"
        wait_log "$PLOG" "PROBE_READY" "$PNAME" 100 || echo "WARN: probe not ready"
        xl vcpu-list "$NAME" "$PNAME"
    fi

    if [ "$WITH_TRACE" = "1" ]; then
        # Capture TRC_SCHED (0x0002f000) + TRC_MEM (0x0010f000) on pcpu
        xentrace -D -e 0x0012f000 -c "$PCPU" -S 64 "$WORK/trace.bin" >/dev/null 2>&1 &
        XTPID=$!
        sleep 0.05
    fi

    xenstore-write "/local/domain/${DOMID}/xl017/go" "1"
    wait_log "$BLOG" "MEASURE_DONE" "$NAME" 1200 || echo "WARN: bench did not print MEASURE_DONE"

    if [ -n "$XTPID" ]; then
        sleep 0.05
        kill "$XTPID" 2>/dev/null || true
        wait "$XTPID" 2>/dev/null || true
        XTPID=""
    fi
fi

if xl domid "$NAME" >/dev/null 2>&1; then
    dump_pod "$DOMID" "POST_MEASURE"
    xenstore-write "/local/domain/${DOMID}/xl017/finish" "1"
fi

for d in "$NAME" "$PNAME"; do
    i=0
    while xl domid "$d" >/dev/null 2>&1 && [ "$i" -lt 200 ]; do
        sleep 0.05
        i=$((i + 1))
    done
    xl destroy "$d" 2>/dev/null || true
done

echo "=== BENCH LOG ==="
cat "$BLOG" 2>/dev/null || echo "(no bench log)"
if [ "$WITH_PROBE" = "1" ]; then
    echo "=== PROBE LOG ==="
    cat "$PLOG" 2>/dev/null || echo "(no probe log)"
fi
if [ "$WITH_TRACE" = "1" ] && [ -s "$WORK/trace.bin" ]; then
    echo "=== XENTRACE SUMMARY (cpu=$PCPU) ==="
    xenalyze --dump-all "$WORK/trace.bin" 2>&1 | head -n 80 || true
fi
