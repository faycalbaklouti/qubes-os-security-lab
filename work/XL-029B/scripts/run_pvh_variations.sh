#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_pvh_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

KVER=$(uname -r)
mkdir -p /run/xen-hotplug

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
    echo "TIMEOUT waiting for PVH init domid=$domid"
    return 1
}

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

echo "=== PVH VARIATION 1: X44-0226-02 PVH LINUX EVTCHN SPIN (75s) ==="
DOMID=$(start_pvh "xl029b-pvh-guest" "/root/pvh-guest.img" "0")
echo "pvh_guest_domid=$DOMID"
xenstore-rm "/local/domain/$DOMID/data/state" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/req" "1:/usr/local/bin/guest_worker evtchn-spin 75 &"
ST=$(wait_xs_state "$DOMID" "ready:")
echo "pvh_evtchn_state=$ST evtchn=$(xenstore-read /local/domain/$DOMID/device/suspend/event-channel)"
/root/libxl_suspend_harness suspend "$DOMID" 3.0 \
    > "$OUTDIR/pvh_0226_02.out" 2> "$OUTDIR/pvh_0226_02.err" &
HPID=$!
sleep 65
{
    echo "--- PVH 0226-02 GDB SNAPSHOT at t=65s pid=$HPID ---"
    if kill -0 "$HPID" 2>/dev/null; then
        ps -p "$HPID" -o pid,pcpu,etime,stat,comm --no-headers || true
        grep -E "^(Name|State|VmRSS|Threads):" "/proc/$HPID/status" || true
        gdb -batch -p "$HPID" -ex "thread apply all bt 12" || true
    else
        echo "exited before t=65s"
    fi
} > "$OUTDIR/pvh_0226_02.gdb.log" 2>&1
wait "$HPID" || true
cat "$OUTDIR/pvh_0226_02.out"
cat "$OUTDIR/pvh_0226_02.gdb.log"
xl destroy "$DOMID" 2>/dev/null || true

echo "=== PVH VARIATION 2: X44-0229-01 PVH LINUX control/shutdown FLOOD (75s, libxl_domain_suspend_only) ==="
DOMID=$(start_pvh "xl029b-pvh-guest" "/root/pvh-guest.img" "0")
echo "pvh_guest_domid=$DOMID"
xenstore-rm "/local/domain/$DOMID/data/state" 2>/dev/null || true
xenstore-write "/local/domain/$DOMID/data/req" "1:/usr/local/bin/guest_worker xs-flood control/shutdown suspend suspend 75 &"
wait_xs_state "$DOMID" "ready" >/dev/null
/root/libxl_suspend_harness suspend "$DOMID" 3.0 \
    > "$OUTDIR/pvh_0229_01_suspend.out" 2> "$OUTDIR/pvh_0229_01_suspend.err" &
HPID=$!
sleep 65
{
    echo "--- PVH 0229-01 suspend GDB SNAPSHOT at t=65s pid=$HPID ---"
    if kill -0 "$HPID" 2>/dev/null; then
        ps -p "$HPID" -o pid,pcpu,etime,stat,comm --no-headers || true
        grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$HPID/status" || true
        echo "xswait_timeout_lines_at_65s=$(grep -c 'xswait timeout' "$OUTDIR/pvh_0229_01_suspend.err" || true)"
        gdb -batch -p "$HPID" -ex "thread apply all bt 12" || true
    else
        echo "exited before t=65s"
    fi
} > "$OUTDIR/pvh_0229_01_suspend.gdb.log" 2>&1
wait "$HPID" || true
cat "$OUTDIR/pvh_0229_01_suspend.out"
cat "$OUTDIR/pvh_0229_01_suspend.gdb.log"
xl destroy "$DOMID" 2>/dev/null || true

echo "=== PVH VARIATION 3: X44-0229-01 DRIVER DOMAIN backend/vif/<cid>/0/state FLOOD (35s > 10s vif timeout) ==="
DRVID=$(start_pvh "xl029b-pvh-drvdom" "/root/pvh-drvdom.img" "1")
CID=$(start_pvh "xl029b-pvh-client" "/root/pvh-guest.img" "0")
echo "drv_domid=$DRVID client_domid=$CID"
VIF_STATE_PATH="/local/domain/${DRVID}/backend/vif/${CID}/0/state"

echo "--- control: silent backend (normal 10s timeout, t2_block ~ 0s) ---"
/root/libxl_vif_harness add "$CID" "$DRVID" 0 2.0 \
    > "$OUTDIR/pvh_0229_01_vif_ctrl.out" 2> "$OUTDIR/pvh_0229_01_vif_ctrl.err" || true
cat "$OUTDIR/pvh_0229_01_vif_ctrl.out"
grep -E "xswait timeout|complete, rc=" "$OUTDIR/pvh_0229_01_vif_ctrl.err" | tail -n 8 || true

for run in 1 2 3; do
    DEVID="$run"
    VIF_STATE_PATH="/local/domain/${DRVID}/backend/vif/${CID}/${DEVID}/state"
    echo "--- defect vif backend flood run${run} devid=${DEVID} path=${VIF_STATE_PATH} ---"
    xenstore-rm "/local/domain/$DRVID/data/state" 2>/dev/null || true
    xenstore-write "/local/domain/$DRVID/data/req" "${run}:/usr/local/bin/guest_worker xs-flood ${VIF_STATE_PATH} 2 EXISTS 30 &"
    wait_xs_state "$DRVID" "ready" >/dev/null
    /root/libxl_vif_harness add "$CID" "$DRVID" "$DEVID" 2.0 \
        > "$OUTDIR/pvh_0229_01_vif_run${run}.out" 2> "$OUTDIR/pvh_0229_01_vif_run${run}.err" &
    HPID=$!
    if [ "$run" -eq 1 ]; then
        sleep 15
        {
            echo "--- PVH 0229-01 vif GDB SNAPSHOT at t=15s (past 10s devstate timeout) pid=$HPID ---"
            if kill -0 "$HPID" 2>/dev/null; then
                ps -p "$HPID" -o pid,pcpu,etime,stat,comm --no-headers || true
                grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$HPID/status" || true
                gdb -batch -p "$HPID" -ex "thread apply all bt 12" || true
            else
                echo "exited before t=15s"
            fi
        } > "$OUTDIR/pvh_0229_01_vif_run1.gdb.log" 2>&1
    fi
    wait "$HPID" || true
    cat "$OUTDIR/pvh_0229_01_vif_run${run}.out"
    grep -E "xswait timeout|complete, rc=" "$OUTDIR/pvh_0229_01_vif_run${run}.err" | tail -n 8 || true
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/pvh_0229_01_vif_run1.gdb.log"
    fi
done

xl destroy "$CID" 2>/dev/null || true
xl destroy "$DRVID" 2>/dev/null || true

echo "=== PVH VARIATIONS DONE ($TAG) ==="
