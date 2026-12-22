#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_0226_02_irqcpu_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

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

find_evtchn_irq_cpu() {
    awk '/evtchn:libxl_suspend/ {
        best=0; bestv=-1;
        for (i=2; i<=5; i++) {
            v = $i + 0;
            if (v > bestv) { bestv = v; best = i - 2; }
        }
        print best;
        exit;
    }' /proc/interrupts
}

for run in 1 2 3; do
    echo "=== ${TAG} PV64 X44-0226-02 IRQ-CPU run${run} (75s spin, XTL_INFO) ==="
    NAME="xl029b-02irq-${run}"
    xl destroy "$NAME" 2>/dev/null || true
    cat > "/tmp/${NAME}.cfg" <<EOF
name = "${NAME}"
type = "pv"
memory = 64
vcpus = 1
kernel = "/opt/xtf/tests/xl029b/test-pv64-xl029b"
EOF
    xl create -p -e "/tmp/${NAME}.cfg" >/dev/null
    DOMID=$(xl domid "$NAME")
    xenstore-write "/local/domain/$DOMID/data/mode" "evtchn-spin"
    xenstore-write "/local/domain/$DOMID/data/spin_sec" "75"
    xenstore-write "/local/domain/$DOMID/data/tsc_mhz" "3000"
    xl unpause "$DOMID"
    ST=$(wait_xs_state "$DOMID" "ready:")
    echo "guest_domid=$DOMID state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"

    XL029B_LOG_LEVEL=INFO /root/libxl_suspend_harness suspend "$DOMID" 4.0 \
        > "$OUTDIR/run${run}.out" 2> "$OUTDIR/run${run}.err" &
    HPID=$!
    sleep 1
    IRQ_CPU=$(find_evtchn_irq_cpu)
    if [ -n "$IRQ_CPU" ]; then
        taskset -pc "$IRQ_CPU" "$HPID" >/dev/null 2>&1 || true
        GUEST_CPU=$(( (IRQ_CPU + 1) % 4 ))
        xl vcpu-pin "$DOMID" 0 "$GUEST_CPU" >/dev/null 2>&1 || true
    fi
    echo "detected_irq_cpu=${IRQ_CPU:-none} pinned_guest_cpu=${GUEST_CPU:-none}"
    grep -iE "CPU0|evtchn:libxl_suspend" /proc/interrupts | head -n 4 || true

    if [ "$run" -eq 1 ]; then
        sleep 64
        {
            echo "--- ${TAG} GDB SNAPSHOT at t=65s (past 60s guest_timeout) pid=$HPID ---"
            if kill -0 "$HPID" 2>/dev/null; then
                ps -Lo pid,tid,psr,pcpu,etime,stat,comm -p "$HPID" || true
                grep -iE "CPU0|evtchn:libxl_suspend" /proc/interrupts | head -n 4 || true
                echo "timed_out_lines_at_65s=$(grep -c 'guest did not suspend' "$OUTDIR/run${run}.err" || true)"
                gdb -batch -p "$HPID" -ex "thread apply all bt 15" || true
            else
                echo "harness exited before t=65s"
            fi
        } > "$OUTDIR/run1.gdb.log" 2>&1
    fi

    wait "$HPID" || true
    cat "$OUTDIR/run${run}.out"
    cat "$OUTDIR/run${run}.err"
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/run1.gdb.log"
    fi
    tail -n 6 "/var/log/xen/console/guest-${NAME}.log" 2>/dev/null || true
    xl destroy "$DOMID" 2>/dev/null || true
done

echo "=== ${TAG} PV64 IRQ-CPU X44-0226-02 DONE ==="
