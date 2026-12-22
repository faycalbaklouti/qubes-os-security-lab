#!/bin/bash
set -euo pipefail

BASE=/tmp/xl040-bm
TMP="$BASE/run"
mkdir -p "$TMP"

exec 9>/root/e2e/LOCK
flock 9

cleanup() {
    for d in $(xl list | awk 'NR>2 && $1 ~ /^xl040-/ {print $1}'); do
        xl destroy "$d" 2>/dev/null || true
    done
    xl vcpu-pin 0 all all 2>/dev/null || true
    rm -f /var/log/xen/console/guest-xl040-*.log
    rm -rf "$TMP"
}
trap cleanup EXIT

BANNER=$(xl dmesg | grep -m1 'Xen version' || true)
CFG_DBG=$(grep -E '^#? ?CONFIG_DEBUG(=| )' /boot/xen-*.config 2>/dev/null | head -n 2 || true)
echo "=== ENV ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
rpm -q xen-hypervisor
echo "banner=${BANNER:-ring-wrapped}"
echo "config_debug=${CFG_DBG}"
lscpu | grep -E 'Vendor ID|Model name|CPU family|Model:|Stepping:' || true
xl dmesg | grep -iE 'CPU Vendor|Using IDT|Using FRED|Command line' | head -n 6 || true
xl info | grep -E 'nr_cpus|virt_caps|xen_version|xen_extra|xen_scheduler|xen_commandline|cc_compiler|build_id'

if echo "$CFG_DBG" | grep -q 'CONFIG_DEBUG=y'; then
    echo "ABORT: bare-metal host has CONFIG_DEBUG=y"
    exit 1
fi
if echo "$BANNER" | grep -q 'debug=y'; then
    echo "ABORT: bare-metal host is debug=y"
    exit 1
fi

ONLINE_LIST=$(xl cpupool-list -c | awk 'NR==2 {print $2}')
LAST_CPU=$(echo "$ONLINE_LIST" | awk -F, '{print $NF}')
OTHER_CPUS=$(echo "$ONLINE_LIST" | awk -F, '{OFS=","; NF--; print $0}')
echo "online_cpus=$ONLINE_LIST test_pcpu=$LAST_CPU dom0_cpus=$OTHER_CPUS"

make_pv_cfg() {
    local bin="$1" dst="$2" name="$3" pcpu="$4"
    cat > "$dst" <<EOF
name = "$name"
type = "pv"
vcpus = 1
memory = 128
cpus = ["$pcpu"]
kernel = "$bin"
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
}

make_hvm_cfg() {
    local bin="$1" dst="$2" name="$3" pcpu="$4"
    cat > "$dst" <<EOF
name = "$name"
type = "hvm"
vcpus = 1
memory = 128
cpus = ["$pcpu"]
firmware_override = "$bin"
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
}

make_pvh_cfg() {
    local bin="$1" dst="$2" name="$3" pcpu="$4"
    cat > "$dst" <<EOF
name = "$name"
type = "pvh"
vcpus = 1
memory = 128
cpus = ["$pcpu"]
kernel = "$bin"
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
}

run_oneshot() {
    local cfg="$1" name="$2"
    local log="/var/log/xen/console/guest-$name.log"
    xl destroy "$name" 2>/dev/null || true
    rm -f "$log"
    xl create -q "$cfg"
    local i=0
    while xl domid "$name" >/dev/null 2>&1; do
        i=$((i + 1))
        if [ "$i" -gt 100 ]; then
            echo "TIMEOUT $name"
            xl destroy "$name" 2>/dev/null || true
            break
        fi
        sleep 0.1
    done
    sleep 0.1
    cat "$log" 2>/dev/null || echo "NO_CONSOLE_LOG $log"
}

start_blocked() {
    local cfg="$1" name="$2"
    local log="/var/log/xen/console/guest-$name.log"
    xl destroy "$name" 2>/dev/null || true
    rm -f "$log"
    xl create -q "$cfg"
    local i=0
    while true; do
        if [ -f "$log" ] && grep -q "READY_BLOCKED" "$log"; then
            break
        fi
        i=$((i + 1))
        if [ "$i" -gt 100 ]; then
            echo "TIMEOUT READY_BLOCKED $name"
            break
        fi
        sleep 0.1
    done
    sleep 0.1
    cat "$log" 2>/dev/null || true
    xl list "$name" | tail -n 1 || true
}

dmesg_snap() { xl dmesg > "$1"; }
dmesg_diff() {
    xl dmesg > "$TMP/dmesg.after"
    diff -U0 "$1" "$TMP/dmesg.after" | grep -E '^\+[^+]' | sed 's/^+//' || true
}

T="$BASE/tests"
make_pv_cfg "$T/example/test-pv64-example" "$TMP/ex-pv.cfg" "xl040-ex-pv" "$LAST_CPU"
make_pvh_cfg "$T/example/test-hvm64-example" "$TMP/ex-pvh.cfg" "xl040-ex-pvh" "$LAST_CPU"
make_pvh_cfg "$T/debug-regs/test-hvm64-debug-regs" "$TMP/dr-pvh.cfg" "xl040-dr-pvh" "$LAST_CPU"
make_pv_cfg "$T/xsa-260/test-pv64-xsa-260" "$TMP/xsa260.cfg" "xl040-xsa260" "$LAST_CPU"

make_pv_cfg "$T/xl040-dr6-send-pv/test-pv64-xl040-dr6-send-pv" "$TMP/send-pv.cfg" "xl040-send-pv" "$LAST_CPU"
make_pv_cfg "$T/xl040-dr6-send-pv-blk/test-pv64-xl040-dr6-send-pv-blk" "$TMP/send-pv-blk.cfg" "xl040-send-pv-blk" "$LAST_CPU"
make_pv_cfg "$T/xl040-dr6-send-pv-ctrl/test-pv64-xl040-dr6-send-pv-ctrl" "$TMP/send-pv-ctrl.cfg" "xl040-send-pv-ctrl" "$LAST_CPU"
make_pvh_cfg "$T/xl040-dr6-send-hvm/test-hvm64-xl040-dr6-send-hvm" "$TMP/send-pvh.cfg" "xl040-send-pvh" "$LAST_CPU"
make_pvh_cfg "$T/xl040-dr6-send-hvm-blk/test-hvm64-xl040-dr6-send-hvm-blk" "$TMP/send-pvh-blk.cfg" "xl040-send-pvh-blk" "$LAST_CPU"
make_pvh_cfg "$T/xl040-dr6-send-hvm-ctrl/test-hvm64-xl040-dr6-send-hvm-ctrl" "$TMP/send-pvh-ctrl.cfg" "xl040-send-pvh-ctrl" "$LAST_CPU"
make_pv_cfg "$T/xl040-dr6-recv-pv/test-pv64-xl040-dr6-recv-pv" "$TMP/recv-tf.cfg" "xl040-recv-tf" "$LAST_CPU"
make_pv_cfg "$T/xl040-dr6-recv-pv-icebp/test-pv64-xl040-dr6-recv-pv-icebp" "$TMP/recv-icebp.cfg" "xl040-recv-icebp" "$LAST_CPU"
make_pv_cfg "$T/xl040-v037-ctrl/test-pv64-xl040-v037-ctrl" "$TMP/v037-ctrl.cfg" "xl040-v037-ctrl" "$LAST_CPU"
make_pv_cfg "$T/xl040-v037-preset/test-pv64-xl040-v037-preset" "$TMP/v037-preset.cfg" "xl040-v037-preset" "$LAST_CPU"
make_pv_cfg "$T/xl040-v037-bdproof/test-pv64-xl040-v037-bdproof" "$TMP/v037-bdproof.cfg" "xl040-v037-bdproof" "$LAST_CPU"
make_pv_cfg "$T/xl040-v037-readbp/test-pv64-xl040-v037-readbp" "$TMP/v037-readbp.cfg" "xl040-v037-readbp" "$LAST_CPU"
make_pv_cfg "$T/xl040-v037-movss/test-pv64-xl040-v037-movss" "$TMP/v037-movss.cfg" "xl040-v037-movss" "$LAST_CPU"

xl vcpu-pin 0 all "$OTHER_CPUS"

echo "=== NORMAL USE CHECKS ==="
run_oneshot "$TMP/ex-pv.cfg" "xl040-ex-pv"
run_oneshot "$TMP/ex-pvh.cfg" "xl040-ex-pvh"
run_oneshot "$TMP/dr-pvh.cfg" "xl040-dr-pvh"

echo "=== X44-0275-01 TESTS (pCPU $LAST_CPU) ==="
echo "--- ARM 1: PV64 exited -> PV64 TF ---"
run_oneshot "$TMP/send-pv.cfg" "xl040-send-pv"
run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"

echo "--- ARM 2: PV64 blocked -> PV64 TF ---"
start_blocked "$TMP/send-pv-blk.cfg" "xl040-send-pv-blk"
run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"
xl destroy "xl040-send-pv-blk" 2>/dev/null || true

echo "--- ARM 3: PV64 control -> PV64 TF ---"
run_oneshot "$TMP/send-pv-ctrl.cfg" "xl040-send-pv-ctrl"
run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"

echo "--- ARM 4: PV64 blocked -> PV64 ICEBP ---"
start_blocked "$TMP/send-pv-blk.cfg" "xl040-send-pv-blk"
run_oneshot "$TMP/recv-icebp.cfg" "xl040-recv-icebp"
xl destroy "xl040-send-pv-blk" 2>/dev/null || true

echo "--- ARM 5: PV64 control -> PV64 ICEBP ---"
run_oneshot "$TMP/send-pv-ctrl.cfg" "xl040-send-pv-ctrl"
run_oneshot "$TMP/recv-icebp.cfg" "xl040-recv-icebp"

echo "--- ARM 6: PVH exited -> PV64 TF ---"
run_oneshot "$TMP/send-pvh.cfg" "xl040-send-pvh"
run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"

echo "--- ARM 7: PVH blocked -> PV64 TF ---"
start_blocked "$TMP/send-pvh-blk.cfg" "xl040-send-pvh-blk"
run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"
xl destroy "xl040-send-pvh-blk" 2>/dev/null || true

echo "--- ARM 8: PVH control -> PV64 TF ---"
run_oneshot "$TMP/send-pvh-ctrl.cfg" "xl040-send-pvh-ctrl"
run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"

echo "--- ARM 9: PVH blocked -> PV64 ICEBP ---"
start_blocked "$TMP/send-pvh-blk.cfg" "xl040-send-pvh-blk"
run_oneshot "$TMP/recv-icebp.cfg" "xl040-recv-icebp"
xl destroy "xl040-send-pvh-blk" 2>/dev/null || true

echo "--- ARM 10: PVH control -> PV64 ICEBP ---"
run_oneshot "$TMP/send-pvh-ctrl.cfg" "xl040-send-pvh-ctrl"
run_oneshot "$TMP/recv-icebp.cfg" "xl040-recv-icebp"

echo "=== V-037-01 TESTS (pCPU $LAST_CPU) ==="
echo "--- V037 ARM 1: Control (clean DR6, data write bp) ---"
dmesg_snap "$TMP/dmesg.before"
run_oneshot "$TMP/v037-ctrl.cfg" "xl040-v037-ctrl"
echo "[xl dmesg delta]"
dmesg_diff "$TMP/dmesg.before"

echo "--- V037 ARM 2: Preset B0 in DR6 (data write bp) ---"
dmesg_snap "$TMP/dmesg.before"
run_oneshot "$TMP/v037-preset.cfg" "xl040-v037-preset"
echo "[xl dmesg delta]"
dmesg_diff "$TMP/dmesg.before"

echo "--- V037 ARM 3: Preset B0|B2|B3|BD|BT proof (data write bp) ---"
sleep 1
dmesg_snap "$TMP/dmesg.before"
run_oneshot "$TMP/v037-bdproof.cfg" "xl040-v037-bdproof"
echo "[xl dmesg delta]"
dmesg_diff "$TMP/dmesg.before"

echo "--- V037 ARM 4: Preset B0|B2|B3|BD|BT (data read bp via copy_from_guest) ---"
sleep 1
dmesg_snap "$TMP/dmesg.before"
run_oneshot "$TMP/v037-readbp.cfg" "xl040-v037-readbp"
echo "[xl dmesg delta]"
dmesg_diff "$TMP/dmesg.before"

echo "--- V037 ARM 5: Preset B0|B2|B3|BD|BT (MovSS+DR1 and MovSS+TF) ---"
sleep 1
dmesg_snap "$TMP/dmesg.before"
run_oneshot "$TMP/v037-movss.cfg" "xl040-v037-movss"
echo "[xl dmesg delta]"
dmesg_diff "$TMP/dmesg.before"

echo "=== BM DONE ==="
