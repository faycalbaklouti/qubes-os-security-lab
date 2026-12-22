#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_0226_02_cpu0_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

KVER=$(uname -r)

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

wait_pvh_init() {
    local domid="$1"
    for _ in $(seq 1 300); do
        local r
        r=$(xenstore-read "/local/domain/$domid/data/init_ready" 2>/dev/null || true)
        if [ "$r" = "1" ]; then
            return 0
        fi
        sleep 0.2
    done
    echo "TIMEOUT"
    return 1
}

create_xtf_hvm() {
    local name="$1"
    local spin_sec="$2"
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
    xenstore-write "/local/domain/$domid/data/mode" "evtchn-spin"
    xenstore-write "/local/domain/$domid/data/spin_sec" "$spin_sec"
    xenstore-write "/local/domain/$domid/data/tsc_mhz" "3000"
    xl unpause "$domid"
    echo "$domid"
}

start_pvh_guest() {
    local name="$1"
    local vcpus="$2"
    xl destroy "$name" 2>/dev/null || true
    cat > "/tmp/${name}.cfg" <<EOF
name = "${name}"
type = "pvh"
memory = 256
vcpus = ${vcpus}
kernel = "/boot/vmlinuz-${KVER}"
ramdisk = "/boot/initrd.img-${KVER}"
extra = "root=/dev/xvda rw console=hvc0 init=/sbin/xl029b-init"
disk = [ "file:/root/pvh-guest.img,xvda,rw" ]
EOF
    xl create "/tmp/${name}.cfg" >/dev/null
    local domid
    domid=$(xl domid "$name")
    wait_pvh_init "$domid"
    echo "$domid"
}

snapshot_at_65s() {
    local hpid="$1"
    local errfile="$2"
    local gdblog="$3"
    sleep 65
    {
        echo "--- SNAPSHOT at t=65s (past 60s guest_timeout) pid=$hpid ---"
        if kill -0 "$hpid" 2>/dev/null; then
            ps -Lo pid,tid,psr,pcpu,etime,stat,comm -p "$hpid" || true
            grep -E "^(Name|State|VmRSS|Threads):" "/proc/$hpid/status" || true
            grep -i "evtchn" /proc/interrupts || true
            echo "timed_out_lines_at_65s=$(grep -c 'guest did not suspend' "$errfile" || true)"
            gdb -batch -p "$hpid" -ex "thread apply all bt 15" || true
        else
            echo "harness exited before t=65s"
        fi
    } > "$gdblog" 2>&1
}

for run in 1 2 3; do
    echo "=== CASE cpu0_hvm_run${run} (taskset -c 0, XTF HVM64 1vCPU, 75s spin) ==="
    DOMID=$(create_xtf_hvm "xl029b-02c0-hvm${run}" "75")
    ST=$(wait_xs_state "$DOMID" "ready:")
    echo "guest_domid=$DOMID state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"
    XL029B_LOG_LEVEL=INFO taskset -c 0 /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
        > "$OUTDIR/cpu0_hvm_run${run}.out" 2> "$OUTDIR/cpu0_hvm_run${run}.err" &
    HPID=$!
    if [ "$run" -eq 1 ]; then
        snapshot_at_65s "$HPID" "$OUTDIR/cpu0_hvm_run1.err" "$OUTDIR/cpu0_hvm_run1.gdb.log"
    fi
    wait "$HPID" || true
    cat "$OUTDIR/cpu0_hvm_run${run}.out"
    cat "$OUTDIR/cpu0_hvm_run${run}.err"
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/cpu0_hvm_run1.gdb.log"
    fi
    tail -n 6 "/var/log/xen/console/guest-xl029b-02c0-hvm${run}.log" 2>/dev/null || true
    xl destroy "$DOMID" 2>/dev/null || true
done

for run in 1 2 3; do
    echo "=== CASE cpu0_pvh2_run${run} (taskset -c 0, PVH Linux 2vCPU, 75s spin) ==="
    DOMID=$(start_pvh_guest "xl029b-02c0-pvh${run}" 2)
    xenstore-rm "/local/domain/$DOMID/data/state" 2>/dev/null || true
    xenstore-write "/local/domain/$DOMID/data/req" "1:/usr/local/bin/guest_worker evtchn-spin 75 2 &"
    ST=$(wait_xs_state "$DOMID" "ready:")
    echo "guest_domid=$DOMID state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"
    XL029B_LOG_LEVEL=INFO taskset -c 0 /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
        > "$OUTDIR/cpu0_pvh2_run${run}.out" 2> "$OUTDIR/cpu0_pvh2_run${run}.err" &
    HPID=$!
    if [ "$run" -eq 1 ]; then
        snapshot_at_65s "$HPID" "$OUTDIR/cpu0_pvh2_run1.err" "$OUTDIR/cpu0_pvh2_run1.gdb.log"
    fi
    wait "$HPID" || true
    cat "$OUTDIR/cpu0_pvh2_run${run}.out"
    cat "$OUTDIR/cpu0_pvh2_run${run}.err"
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/cpu0_pvh2_run1.gdb.log"
    fi
    tail -n 6 "/var/log/xen/console/guest-xl029b-02c0-pvh${run}.log" 2>/dev/null || true
    xl destroy "$DOMID" 2>/dev/null || true
done

echo "=== X44-0226-02 CPU0 DONE ($TAG) ==="
