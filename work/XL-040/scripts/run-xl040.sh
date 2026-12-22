#!/bin/bash
set -euo pipefail

MODE=${1:-all}
XTF=${XTF:-/opt/xtf}
TMP=/tmp/xl040-run
rm -rf "$TMP"
mkdir -p "$TMP"

NR_CPUS=$(xl info | awk '/^nr_cpus/ {print $3}')
LAST_CPU=$((NR_CPUS - 1))
OTHER_CPUS="0-$((LAST_CPU - 1))"

cleanup() {
    for d in $(xl list | awk 'NR>2 && $1 ~ /^xl040-/ {print $1}'); do
        xl destroy "$d" 2>/dev/null || true
    done
    xl vcpu-pin 0 all all 2>/dev/null || true
    rm -rf "$TMP"
}
trap cleanup EXIT

make_cfg() {
    local src="$1" dst="$2" name="$3" pcpu="$4" extra_mode="${5:-}"
    if [ "$extra_mode" = "pvh" ]; then
        cat > "$dst" <<EOF
name = "$name"
type = "pvh"
vcpus = 1
memory = 128
cpus = ["$pcpu"]
kernel = "$src"
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
    else
        sed "s|^name=.*|name=\"$name\"|" "$src" > "$dst"
        cat >> "$dst" <<EOF
cpus = ["$pcpu"]
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
    fi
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
            echo "TIMEOUT waiting for $name"
            xl list "$name" || true
            xl destroy "$name" 2>/dev/null || true
            break
        fi
        sleep 0.1
    done
    sleep 0.1
    if [ -f "$log" ]; then
        cat "$log"
    else
        echo "NO_CONSOLE_LOG $log"
    fi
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
            echo "TIMEOUT waiting for READY_BLOCKED from $name"
            break
        fi
        sleep 0.1
    done
    sleep 0.1
    cat "$log" 2>/dev/null || true
    xl list "$name" | tail -n 1 || true
}

dmesg_snap() {
    xl dmesg > "$1"
}

dmesg_diff() {
    xl dmesg > "$TMP/dmesg.after"
    diff -U0 "$1" "$TMP/dmesg.after" | grep -E '^\+[^+]' | sed 's/^+//' || true
}

echo "=== ENV ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run) nr_cpus=$NR_CPUS test_pcpu=$LAST_CPU dom0_cpus=$OTHER_CPUS"
xl info | grep -E 'xen_version|xen_extra|virt_caps|xen_scheduler|xen_commandline|cc_compiler|build_id'

if [ "$MODE" = "all" ] || [ "$MODE" = "normal" ]; then
    echo "=== NORMAL USE CHECKS ==="
    for t in test-pv64-example test-hvm64-example test-hvm64-debug-regs test-pv64-xsa-260; do
        echo "--- normal: $t ---"
        "$XTF/xtf-runner" --results-mode=logfile "$t" || echo "EXIT=$?"
    done
fi

xl vcpu-pin 0 all "$OTHER_CPUS"

if [ "$MODE" = "all" ] || [ "$MODE" = "dr6" ]; then
    echo "=== X44-0275-01 TESTS (pCPU $LAST_CPU) ==="

    make_cfg "$XTF/tests/xl040-dr6-send-pv/test-pv64-xl040-dr6-send-pv.cfg" "$TMP/send-pv.cfg" "xl040-send-pv" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-dr6-send-pv-blk/test-pv64-xl040-dr6-send-pv-blk.cfg" "$TMP/send-pv-blk.cfg" "xl040-send-pv-blk" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-dr6-send-pv-ctrl/test-pv64-xl040-dr6-send-pv-ctrl.cfg" "$TMP/send-pv-ctrl.cfg" "xl040-send-pv-ctrl" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-dr6-send-hvm/test-hvm64-xl040-dr6-send-hvm.cfg" "$TMP/send-hvm.cfg" "xl040-send-hvm" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-dr6-send-hvm-blk/test-hvm64-xl040-dr6-send-hvm-blk.cfg" "$TMP/send-hvm-blk.cfg" "xl040-send-hvm-blk" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-dr6-send-hvm-ctrl/test-hvm64-xl040-dr6-send-hvm-ctrl.cfg" "$TMP/send-hvm-ctrl.cfg" "xl040-send-hvm-ctrl" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-dr6-send-hvm-blk/test-hvm64-xl040-dr6-send-hvm-blk" "$TMP/send-pvh-blk.cfg" "xl040-send-pvh-blk" "$LAST_CPU" "pvh"
    make_cfg "$XTF/tests/xl040-dr6-send-hvm-ctrl/test-hvm64-xl040-dr6-send-hvm-ctrl" "$TMP/send-pvh-ctrl.cfg" "xl040-send-pvh-ctrl" "$LAST_CPU" "pvh"
    make_cfg "$XTF/tests/xl040-dr6-recv-pv/test-pv64-xl040-dr6-recv-pv.cfg" "$TMP/recv-tf.cfg" "xl040-recv-tf" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-dr6-recv-pv-icebp/test-pv64-xl040-dr6-recv-pv-icebp.cfg" "$TMP/recv-icebp.cfg" "xl040-recv-icebp" "$LAST_CPU"

    echo "--- ARM 1: PV64 exited -> PV64 TF ---"
    run_oneshot "$TMP/send-pv.cfg" "xl040-send-pv"
    run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"

    echo "--- ARM 2: PV64 blocked -> PV64 TF ---"
    start_blocked "$TMP/send-pv-blk.cfg" "xl040-send-pv-blk"
    run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"
    xl destroy "xl040-send-pv-blk" 2>/dev/null || true

    echo "--- ARM 3: PV64 control (default DR6) -> PV64 TF ---"
    run_oneshot "$TMP/send-pv-ctrl.cfg" "xl040-send-pv-ctrl"
    run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"

    echo "--- ARM 4: PV64 blocked -> PV64 ICEBP ---"
    start_blocked "$TMP/send-pv-blk.cfg" "xl040-send-pv-blk"
    run_oneshot "$TMP/recv-icebp.cfg" "xl040-recv-icebp"
    xl destroy "xl040-send-pv-blk" 2>/dev/null || true

    echo "--- ARM 5: PV64 control -> PV64 ICEBP ---"
    run_oneshot "$TMP/send-pv-ctrl.cfg" "xl040-send-pv-ctrl"
    run_oneshot "$TMP/recv-icebp.cfg" "xl040-recv-icebp"

    echo "--- ARM 6: HVM64 exited -> PV64 TF ---"
    run_oneshot "$TMP/send-hvm.cfg" "xl040-send-hvm"
    run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"

    echo "--- ARM 7: HVM64 blocked -> PV64 TF ---"
    start_blocked "$TMP/send-hvm-blk.cfg" "xl040-send-hvm-blk"
    run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"
    xl destroy "xl040-send-hvm-blk" 2>/dev/null || true

    echo "--- ARM 8: HVM64 control (default DR6) -> PV64 TF ---"
    run_oneshot "$TMP/send-hvm-ctrl.cfg" "xl040-send-hvm-ctrl"
    run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"

    echo "--- ARM 9: HVM64 blocked -> PV64 ICEBP ---"
    start_blocked "$TMP/send-hvm-blk.cfg" "xl040-send-hvm-blk"
    run_oneshot "$TMP/recv-icebp.cfg" "xl040-recv-icebp"
    xl destroy "xl040-send-hvm-blk" 2>/dev/null || true

    echo "--- ARM 10: PVH blocked -> PV64 TF ---"
    if start_blocked "$TMP/send-pvh-blk.cfg" "xl040-send-pvh-blk"; then
        run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"
    fi
    xl destroy "xl040-send-pvh-blk" 2>/dev/null || true

    echo "--- ARM 11: PVH control -> PV64 TF ---"
    if run_oneshot "$TMP/send-pvh-ctrl.cfg" "xl040-send-pvh-ctrl"; then
        run_oneshot "$TMP/recv-tf.cfg" "xl040-recv-tf"
    fi
fi

if [ "$MODE" = "all" ] || [ "$MODE" = "v037" ]; then
    echo "=== V-037-01 TESTS (pCPU $LAST_CPU) ==="
    make_cfg "$XTF/tests/xl040-v037-ctrl/test-pv64-xl040-v037-ctrl.cfg" "$TMP/v037-ctrl.cfg" "xl040-v037-ctrl" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-v037-preset/test-pv64-xl040-v037-preset.cfg" "$TMP/v037-preset.cfg" "xl040-v037-preset" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-v037-bdproof/test-pv64-xl040-v037-bdproof.cfg" "$TMP/v037-bdproof.cfg" "xl040-v037-bdproof" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-v037-readbp/test-pv64-xl040-v037-readbp.cfg" "$TMP/v037-readbp.cfg" "xl040-v037-readbp" "$LAST_CPU"
    make_cfg "$XTF/tests/xl040-v037-movss/test-pv64-xl040-v037-movss.cfg" "$TMP/v037-movss.cfg" "xl040-v037-movss" "$LAST_CPU"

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
fi

echo "=== DONE ==="
