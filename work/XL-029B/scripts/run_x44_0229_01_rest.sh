#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_0229_01_rest_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

KVER=$(uname -r)
mkdir -p /run/xen-hotplug

gcc -O2 -g -Wall -Wextra -o /root/libxl_vif_harness /root/libxl_vif_harness.c \
    -lxenlight -lxentoollog -lpthread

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

start_pvh() {
    local name="$1"
    local img="$2"
    local drv="$3"
    xl destroy "$name" 2>/dev/null || true
    cat > "/tmp/${name}.cfg" <<EOF
name = "${name}"
type = "pvh"
memory = 256
vcpus = 1
kernel = "/boot/vmlinuz-${KVER}"
ramdisk = "/boot/initrd.img-${KVER}"
extra = "root=/dev/xvda rw console=hvc0 init=/sbin/xl029b-init"
disk = [ "file:${img},xvda,rw" ]
EOF
    if [ "$drv" = "1" ]; then
        echo "driver_domain = 1" >> "/tmp/${name}.cfg"
    fi
    xl create "/tmp/${name}.cfg" >/dev/null
    local domid
    domid=$(xl domid "$name")
    wait_pvh_init "$domid"
    echo "$domid"
}

for run in 2 3; do
    echo "=== PART A2: HVM XTF SYNC run${run} (35s flood > 60s timeout via backlog+O(N^2)) ==="
    DOMID=$(create_xtf_hvm "xl029b-29-sync${run}" "xs-flood-sync" "35" "suspend")
    wait_xs_state "$DOMID" "ready" >/dev/null
    /root/libxl_suspend_harness suspend "$DOMID" 3.0 \
        > "$OUTDIR/hvm_sync_run${run}.out" 2> "$OUTDIR/hvm_sync_run${run}.err"
    cat "$OUTDIR/hvm_sync_run${run}.out"
    cat "$OUTDIR/hvm_sync_run${run}.err"
    tail -n 6 "/var/log/xen/console/guest-xl029b-29-sync${run}.log" 2>/dev/null || true
    xl destroy "$DOMID" 2>/dev/null || true
done

echo "=== PART A3: HVM XTF PIPELINED (8-inflight) variation (35s flood) ==="
DOMID=$(create_xtf_hvm "xl029b-29-pipe1" "xs-flood-pipe" "35" "suspend")
wait_xs_state "$DOMID" "ready" >/dev/null
/root/libxl_suspend_harness suspend "$DOMID" 3.0 \
    > "$OUTDIR/hvm_pipe_run1.out" 2> "$OUTDIR/hvm_pipe_run1.err"
cat "$OUTDIR/hvm_pipe_run1.out"
cat "$OUTDIR/hvm_pipe_run1.err"
tail -n 6 "/var/log/xen/console/guest-xl029b-29-pipe1.log" 2>/dev/null || true
xl destroy "$DOMID" 2>/dev/null || true

echo "=== PART B: PVH LINUX control/shutdown FLOOD (libxl_domain_suspend_only, 45s flood) ==="
DOMID=$(start_pvh "xl029b-29-pvh" "/root/pvh-guest.img" "0")
xenstore-rm "/local/domain/$DOMID/data/state" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/req" "1:/usr/local/bin/guest_worker xs-flood control/shutdown suspend suspend 45 &"
wait_xs_state "$DOMID" "ready" >/dev/null
/root/libxl_suspend_harness suspend "$DOMID" 3.0 \
    > "$OUTDIR/pvh_suspend.out" 2> "$OUTDIR/pvh_suspend.err" &
HPID=$!
sleep 65
{
    echo "--- PVH suspend GDB at t=65s pid=$HPID ---"
    if kill -0 "$HPID" 2>/dev/null; then
        grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$HPID/status" || true
        gdb -batch -p "$HPID" -ex "thread apply all bt 12" || true
    else
        echo "exited before 65s"
    fi
} > "$OUTDIR/pvh_suspend.gdb.log" 2>&1
wait "$HPID" || true
cat "$OUTDIR/pvh_suspend.out"
cat "$OUTDIR/pvh_suspend.err"
cat "$OUTDIR/pvh_suspend.gdb.log"
tail -n 6 "/var/log/xen/console/guest-xl029b-29-pvh.log" 2>/dev/null || true
xl destroy "$DOMID" 2>/dev/null || true

echo "=== PART C: DRIVER DOMAIN backend/vif/<cid>/<devid>/state FLOOD (3x > 10s vif timeout) ==="
DRVID=$(start_pvh "xl029b-29-drv" "/root/pvh-drvdom.img" "1")
CID=$(start_pvh "xl029b-29-cli" "/root/pvh-guest.img" "0")
echo "drv_domid=$DRVID client_domid=$CID"

echo "--- vif control: silent driver domain (normal 10s timeout, t2_block ~ 0s) ---"
/root/libxl_vif_harness add "$CID" "$DRVID" 0 2.0 \
    > "$OUTDIR/vif_ctrl.out" 2> "$OUTDIR/vif_ctrl.err" || true
cat "$OUTDIR/vif_ctrl.out"
grep -E "xswait timeout|timed out|complete, rc=" "$OUTDIR/vif_ctrl.err" | tail -n 8 || true

for run in 1 2 3; do
    DEVID="$run"
    VIF_STATE="/local/domain/${DRVID}/backend/vif/${CID}/${DEVID}/state"
    echo "--- vif flood run${run} devid=${DEVID} path=${VIF_STATE} (25s flood > 10s timeout) ---"
    xenstore-rm "/local/domain/$DRVID/data/state" 2>/dev/null || true
    xenstore-write "/local/domain/$DRVID/data/req" "${run}:/usr/local/bin/guest_worker xs-flood ${VIF_STATE} 2 EXISTS 25 &"
    wait_xs_state "$DRVID" "ready" >/dev/null
    /root/libxl_vif_harness add "$CID" "$DRVID" "$DEVID" 2.0 \
        > "$OUTDIR/vif_run${run}.out" 2> "$OUTDIR/vif_run${run}.err" &
    HPID=$!
    if [ "$run" -eq 1 ]; then
        sleep 15
        {
            echo "--- VIF GDB at t=15s (past 10s devstate timeout) pid=$HPID ---"
            if kill -0 "$HPID" 2>/dev/null; then
                ps -Lo pid,tid,psr,pcpu,etime,stat,comm -p "$HPID" || true
                grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$HPID/status" || true
                gdb -batch -p "$HPID" -ex "thread apply all bt 12" || true
            else
                echo "exited before 15s"
            fi
        } > "$OUTDIR/vif_run1.gdb.log" 2>&1
    fi
    wait "$HPID" || true
    cat "$OUTDIR/vif_run${run}.out"
    grep -E "xswait timeout|timed out|complete, rc=" "$OUTDIR/vif_run${run}.err" | tail -n 8 || true
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/vif_run1.gdb.log"
    fi
done

xl destroy "$CID" 2>/dev/null || true
xl destroy "$DRVID" 2>/dev/null || true

echo "=== X44-0229-01 REST DONE ($TAG) ==="
