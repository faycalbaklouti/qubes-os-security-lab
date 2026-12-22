#!/bin/bash
set -euo pipefail

OUTDIR="/root/xl029b_r43_parity"
rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"

bash /root/probe_dom0.sh

gcc -O2 -g -Wall -Wextra -o /root/libxl_qmp_harness /root/libxl_qmp_harness.c -lxenlight -lxentoollog -lpthread
gcc -O2 -g -Wall -Wextra -o /root/libxl_suspend_harness /root/libxl_suspend_harness.c -lxenlight -lxentoollog -lpthread
gcc -O2 -g -Wall -Wextra -o /root/libxl_softreset_harness /root/libxl_softreset_harness.c -lxenlight -lxentoollog -lxenstore -lpthread
make -C /opt/xtf -j4 >/dev/null

dump_dom0_evtchns() {
    local target_domid="$1"
    local label="$2"
    xl debug-keys e
    sleep 0.3
    local dom0_block
    dom0_block=$(xl dmesg | awk '
        /Event channel information for domain 0:/ {buf=""; in0=1; next}
        /Event channel information for domain / {in0=0}
        in0 {buf = buf $0 "\n"}
        END {printf "%s", buf}
    ')
    local matches total_ports s2_count cnt
    matches=$(printf '%s\n' "$dom0_block" | grep -E "s=3 .* d=${target_domid} p=[0-9]+" || true)
    total_ports=$(printf '%s\n' "$dom0_block" | grep -cE "s=[0-9]+ " || true)
    s2_count=$(printf '%s\n' "$dom0_block" | grep -cE "s=2 " || true)
    if [ -z "$matches" ]; then cnt=0; else cnt=$(printf '%s\n' "$matches" | wc -l); fi
    echo "R43_EVTCHN label=${label} target_domid=${target_domid} dom0_s3_target=${cnt} dom0_s2_unbound=${s2_count} dom0_total_ports=${total_ports}"
}

wait_xs_state() {
    local domid="$1"
    local prefix="$2"
    for _ in $(seq 1 150); do
        local st
        st=$(xenstore-read "/local/domain/$domid/data/state" 2>/dev/null || true)
        case "$st" in ${prefix}*) echo "$st"; return 0 ;; esac
        sleep 0.1
    done
    echo "TIMEOUT"
    return 1
}

echo "=== R43 X44-0226-04: 5x SUSPEND/RESUME + 10x SOFT-RESET ==="
cat > /tmp/r43-04.cfg <<'EOF'
name = "r43-04-sus"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/xl029b/test-hvm64-xl029b"
device_model_version = "qemu-xen"
EOF
xl create -p /tmp/r43-04.cfg >/dev/null
DOMID=$(xl domid r43-04-sus)
xenstore-write "/local/domain/$DOMID/data/mode" "evtchn-suspend-cycles"
xenstore-write "/local/domain/$DOMID/data/cycles" "5"
xl unpause "$DOMID"
wait_xs_state "$DOMID" "ready:1:" >/dev/null
dump_dom0_evtchns "$DOMID" "r43_sus_before"
rm -f /tmp/r43_hold
/root/libxl_suspend_harness cycles "$DOMID" 5 0 /tmp/r43_hold > "$OUTDIR/04_sus.out" 2> "$OUTDIR/04_sus.err" &
HPID=$!
for _ in $(seq 1 200); do [ -f /tmp/r43_hold ] && break; sleep 0.1; done
dump_dom0_evtchns "$DOMID" "r43_sus_after5"
/root/libxl_suspend_harness locktest "$DOMID" 2>/dev/null || true
rm -f /tmp/r43_hold
wait "$HPID" || true
cat "$OUTDIR/04_sus.out"
xl destroy "$DOMID" 2>/dev/null || true

cat > /tmp/r43-04sr.cfg <<'EOF'
name = "r43-04-sr"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/xl029b/test-hvm64-xl029b"
device_model_version = "qemu-xen"
on_soft_reset = "soft-reset"
EOF
xl create -p /tmp/r43-04sr.cfg >/dev/null
DOMID=$(xl domid r43-04-sr)
xenstore-write "/local/domain/$DOMID/data/mode" "soft-reset"
xenstore-write "/local/domain/$DOMID/data/cycles" "10"
dump_dom0_evtchns "$DOMID" "r43_sr_before"
rm -f /tmp/r43_hold_sr
/root/libxl_softreset_harness "$DOMID" 10 /tmp/r43_hold_sr > "$OUTDIR/04_sr.out" 2> "$OUTDIR/04_sr.err" &
HPID=$!
sleep 0.5
xl unpause "$DOMID"
for _ in $(seq 1 300); do [ -f /tmp/r43_hold_sr ] && break; kill -0 "$HPID" 2>/dev/null || break; sleep 0.1; done
dump_dom0_evtchns "$DOMID" "r43_sr_after10"
rm -f /tmp/r43_hold_sr
wait "$HPID" || true
cat "$OUTDIR/04_sr.out"
xl destroy "$DOMID" 2>/dev/null || true

echo "=== R43 X44-0229-01: 35s SYNC control/shutdown FLOOD ==="
cat > /tmp/r43-29.cfg <<'EOF'
name = "r43-29-sync"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/xl029b/test-hvm64-xl029b"
device_model_version = "qemu-xen"
EOF
xl create -p /tmp/r43-29.cfg >/dev/null
DOMID=$(xl domid r43-29-sync)
xenstore-write "/local/domain/$DOMID/data/mode" "xs-flood-sync"
xenstore-write "/local/domain/$DOMID/data/spin_sec" "35"
xenstore-write "/local/domain/$DOMID/data/xs_expect" "suspend"
xenstore-write "/local/domain/$DOMID/data/tsc_mhz" "3000"
xl unpause "$DOMID"
wait_xs_state "$DOMID" "ready" >/dev/null
/root/libxl_suspend_harness suspend "$DOMID" 3.0 > "$OUTDIR/29_sync.out" 2> "$OUTDIR/29_sync.err" &
HPID=$!
sleep 65
echo "--- R43 0229-01 GDB at t=65s pid=$HPID ---"
if kill -0 "$HPID" 2>/dev/null; then
    grep -E "^(VmRSS|VmData):" "/proc/$HPID/status" || true
    gdb -batch -p "$HPID" -ex "thread apply all bt 10" || true
else
    echo "exited before 65s"
fi
wait "$HPID" || true
cat "$OUTDIR/29_sync.out"
cat "$OUTDIR/29_sync.err"
xl destroy "$DOMID" 2>/dev/null || true

echo "=== R43 X44-0231-01: QUADRATIC SINGLE-MSG + 1MiB MULTI-EVENT ==="
cat > /tmp/r43-31.cfg <<'EOF'
name = "r43-31-qmp"
type = "hvm"
memory = 128
vcpus = 1
kernel = "/opt/xtf/tests/example/test-hvm64-example"
device_model_version = "qemu-xen"
EOF
xl create -p /tmp/r43-31.cfg >/dev/null
DOMID=$(xl domid r43-31-qmp)
QMP_SOCK="/var/run/xen/qmp-libxl-${DOMID}"
/root/libxl_qmp_harness "$DOMID" 0.01

run_qmp() {
    local name="$1" mode="$2" flag="$3" val="$4" reply="$5"
    echo "--- R43 QMP $name ---"
    rm -f /tmp/qmp_ready
    local extra=()
    [ "$reply" = "yes" ] && extra+=(--send-reply)
    [ -n "$flag" ] && extra+=("$flag" "$val")
    python3 /root/qmp_ptradd_server.py --socket "$QMP_SOCK" --mode "$mode" --hold-after 25 --ready-file /tmp/qmp_ready "${extra[@]}" > "$OUTDIR/${name}.srv" 2>&1 &
    local spid=$!
    for _ in $(seq 1 100); do [ -f /tmp/qmp_ready ] && break; sleep 0.05; done
    /root/libxl_qmp_harness "$DOMID" 0.3 > "$OUTDIR/${name}.out" 2> "$OUTDIR/${name}.err"
    wait "$spid" || true
    cat "$OUTDIR/${name}.srv" "$OUTDIR/${name}.out"
}

run_qmp "r43_single_64k" "single-msg" "--elements" "65536" "yes"
run_qmp "r43_single_128k" "single-msg" "--elements" "131072" "yes"
run_qmp "r43_single_256k" "single-msg" "--elements" "262144" "yes"
run_qmp "r43_single_400k_noreply" "single-msg" "--elements" "400000" "no"
run_qmp "r43_multi_1m" "multi-event" "--total-bytes" "1048576" "yes"

xl destroy "$DOMID" 2>/dev/null || true

echo "=== R43 FINAL NORMAL-USE XTF ==="
/opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
echo "=== R43 PARITY DONE ==="
