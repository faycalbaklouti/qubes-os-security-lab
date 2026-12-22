#!/bin/bash
set -euo pipefail

TAG="${1:-r44}"
OUTDIR="/root/xl029b_0229_01_vif_${TAG}"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

KVER=$(uname -r)
mkdir -p /run/xen-hotplug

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

DRVID=$(start_pvh "xl029b-29v-drv" "/root/pvh-drvdom.img" "1")
CID=$(start_pvh "xl029b-29v-cli" "/root/pvh-guest.img" "0")
echo "drv_domid=$DRVID client_domid=$CID"

xenstore-write "/local/domain/$DRVID/data/req" "10:rmmod xen_netback 2>/dev/null || true"
sleep 1

echo "=== VIF CONTROL: SILENT DRIVER DOMAIN (normal 10s LIBXL_INIT_TIMEOUT, t2_block=0s) ==="
/root/libxl_vif_harness add "$CID" "$DRVID" 0 2.0 \
    > "$OUTDIR/vif_ctrl.out" 2> "$OUTDIR/vif_ctrl.err" || true
cat "$OUTDIR/vif_ctrl.out"
grep -E "xswait timeout|unable to initialize|timed out|complete, rc=" "$OUTDIR/vif_ctrl.err" | tail -n 8 || true

for run in 1 2 3; do
    DEVID="$run"
    VIF_STATE="/local/domain/${DRVID}/backend/vif/${CID}/${DEVID}/state"
    echo "=== VIF FLOOD run${run} devid=${DEVID} path=${VIF_STATE} val=1 (15s flood > 10s timeout) ==="
    xenstore-rm "/local/domain/$DRVID/data/state" 2>/dev/null || true
    xenstore-write "/local/domain/$DRVID/data/req" "$((10 + run)):/usr/local/bin/guest_worker xs-flood ${VIF_STATE} 1 EXISTS 15 &"
    wait_xs_state "$DRVID" "ready" >/dev/null
    /root/libxl_vif_harness add "$CID" "$DRVID" "$DEVID" 2.0 \
        > "$OUTDIR/vif_run${run}.out" 2> "$OUTDIR/vif_run${run}.err" &
    HPID=$!
    if [ "$run" -eq 1 ]; then
        sleep 13
        {
            echo "--- VIF GDB at t=13s (past 10s LIBXL_INIT_TIMEOUT) pid=$HPID ---"
            if kill -0 "$HPID" 2>/dev/null; then
                ps -Lo pid,tid,psr,pcpu,etime,stat,comm -p "$HPID" || true
                grep -E "^(Name|State|VmSize|VmRSS|VmData|Threads):" "/proc/$HPID/status" || true
                gdb -batch -p "$HPID" -ex "thread apply all bt 15" || true
            else
                echo "exited before 13s"
            fi
        } > "$OUTDIR/vif_run1.gdb.log" 2>&1
    fi
    wait "$HPID" || true
    cat "$OUTDIR/vif_run${run}.out"
    grep -E "xswait timeout|unable to initialize|timed out|complete, rc=" "$OUTDIR/vif_run${run}.err" | tail -n 8 || true
    if [ "$run" -eq 1 ]; then
        cat "$OUTDIR/vif_run1.gdb.log"
    fi
done

xl destroy "$CID" 2>/dev/null || true
xl destroy "$DRVID" 2>/dev/null || true

echo "=== X44-0229-01 VIF DONE ($TAG) ==="
