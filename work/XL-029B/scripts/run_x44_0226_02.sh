#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_0226_02_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

KVER=$(uname -r)
mkdir -p /run/xen-hotplug

gcc -O2 -g -Wall -Wextra -o /root/libxl_suspend_harness /root/libxl_suspend_harness.c \
    -lxenlight -lxentoollog -lpthread

make -C /opt/xtf -j4 >/dev/null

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
    local mode="$2"
    local spin_sec="$3"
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
    xenstore-write "/local/domain/$domid/data/cycles" "1"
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
            ps -p "$hpid" -o pid,pcpu,etime,stat,comm --no-headers || true
            grep -E "^(Name|State|VmRSS|Threads):" "/proc/$hpid/status" || true
            echo "timed_out_lines_at_65s=$(grep -c 'guest did not suspend' "$errfile" || true)"
            gdb -batch -p "$hpid" -ex "thread apply all bt 15" || true
        else
            echo "harness exited before t=65s"
        fi
    } > "$gdblog" 2>&1
}

echo "=== CASE ctrl_normal_suspend ==="
DOMID=$(create_xtf_hvm "xl029b-02-norm" "evtchn-suspend-cycles" "10")
ST=$(wait_xs_state "$DOMID" "ready:")
echo "guest_domid=$DOMID state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"
XL029B_LOG_LEVEL=INFO /root/libxl_suspend_harness suspend "$DOMID" 0.05 \
    > "$OUTDIR/ctrl_normal.out" 2> "$OUTDIR/ctrl_normal.err"
cat "$OUTDIR/ctrl_normal.out"
xl destroy "$DOMID" 2>/dev/null || true

echo "=== CASE ctrl_silent_timeout ==="
DOMID=$(create_xtf_hvm "xl029b-02-sil" "evtchn-silent" "10")
ST=$(wait_xs_state "$DOMID" "ready:")
echo "guest_domid=$DOMID state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"
XL029B_LOG_LEVEL=INFO /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
    > "$OUTDIR/ctrl_silent.out" 2> "$OUTDIR/ctrl_silent.err"
cat "$OUTDIR/ctrl_silent.out"
cat "$OUTDIR/ctrl_silent.err"
xl destroy "$DOMID" 2>/dev/null || true

echo "=== CASE hvm_1vcpu_info (75s spin, XTL_INFO) ==="
DOMID=$(create_xtf_hvm "xl029b-02-hvm1" "evtchn-spin" "75")
ST=$(wait_xs_state "$DOMID" "ready:")
echo "guest_domid=$DOMID state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"
XL029B_LOG_LEVEL=INFO /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
    > "$OUTDIR/hvm_1vcpu.out" 2> "$OUTDIR/hvm_1vcpu.err" &
HPID=$!
snapshot_at_65s "$HPID" "$OUTDIR/hvm_1vcpu.err" "$OUTDIR/hvm_1vcpu.gdb.log"
wait "$HPID" || true
cat "$OUTDIR/hvm_1vcpu.out"
cat "$OUTDIR/hvm_1vcpu.err"
cat "$OUTDIR/hvm_1vcpu.gdb.log"
tail -n 10 "/var/log/xen/console/guest-xl029b-02-hvm1.log" 2>/dev/null || true
xl destroy "$DOMID" 2>/dev/null || true

for run in 1 2 3; do
    echo "=== CASE pvh_2vcpu_run${run} (Qubes default vcpus=2, 2 threads, 75s spin) ==="
    DOMID=$(start_pvh_guest "xl029b-02-pvh2-${run}" 2)
    xenstore-rm "/local/domain/$DOMID/data/state" 2>/dev/null || true
    xenstore-write "/local/domain/$DOMID/data/req" "1:/usr/local/bin/guest_worker evtchn-spin 75 2 &"
    ST=$(wait_xs_state "$DOMID" "ready:")
    echo "guest_domid=$DOMID state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"
    XL029B_LOG_LEVEL=INFO /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
        > "$OUTDIR/pvh2_run${run}.out" 2> "$OUTDIR/pvh2_run${run}.err" &
    HPID=$!
    if [ "$run" -eq 1 ]; then
        snapshot_at_65s "$HPID" "$OUTDIR/pvh2_run1.err" "$OUTDIR/pvh2_run1.gdb.log"
    fi
    wait "$HPID" || true
    cat "$OUTDIR/pvh2_run${run}.out"
    cat "$OUTDIR/pvh2_run${run}.err"
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/pvh2_run1.gdb.log"
    fi
    tail -n 10 "/var/log/xen/console/guest-xl029b-02-pvh2-${run}.log" 2>/dev/null || true
    xl destroy "$DOMID" 2>/dev/null || true
done

echo "=== CASE pvh_1vcpu_check (vcpus=1, 1 thread, 75s spin) ==="
DOMID=$(start_pvh_guest "xl029b-02-pvh1" 1)
xenstore-rm "/local/domain/$DOMID/data/state" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/req" "1:/usr/local/bin/guest_worker evtchn-spin 75 1 &"
ST=$(wait_xs_state "$DOMID" "ready:")
echo "guest_domid=$DOMID state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"
XL029B_LOG_LEVEL=INFO /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
    > "$OUTDIR/pvh1.out" 2> "$OUTDIR/pvh1.err" &
HPID=$!
snapshot_at_65s "$HPID" "$OUTDIR/pvh1.err" "$OUTDIR/pvh1.gdb.log"
wait "$HPID" || true
cat "$OUTDIR/pvh1.out"
cat "$OUTDIR/pvh1.err"
cat "$OUTDIR/pvh1.gdb.log"
tail -n 10 "/var/log/xen/console/guest-xl029b-02-pvh1.log" 2>/dev/null || true
xl destroy "$DOMID" 2>/dev/null || true

echo "=== X44-0226-02 DONE ($TAG) ==="
