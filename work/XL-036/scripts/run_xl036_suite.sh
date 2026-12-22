#!/bin/bash
set -euo pipefail

MODE="${1:-all}"
CYCLES="${2:-30}"

cleanup_target_xs() {
    local dom="$1"
    local vm
    pkill -f "xen-domid $dom " 2>/dev/null || true
    vm=$(xenstore-read "/local/domain/$dom/vm" 2>/dev/null || true)
    if [ -n "$vm" ]; then
        xenstore-rm "$vm" 2>/dev/null || true
    fi
    xenstore-rm "/local/domain/$dom" "/libxl/$dom" 2>/dev/null || true
}

wait_console_pat() {
    local path="$1"
    local pat="$2"
    local max="${3:-100}"
    local w
    for w in $(seq 1 "$max"); do
        if grep -q "$pat" "$path" 2>/dev/null; then
            return 0
        fi
        sleep 0.01
    done
    return 1
}

run_normal() {
    echo "=== Normal-use check ==="
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
    /opt/xtf/xtf-runner --results-mode=logfile test-pv64-example

    rm -f /var/log/xen/console/guest-xl036-norm-*.log
    cat > /root/target-norm.cfg <<EOF
name = "xl036-norm-t"
type = "hvm"
vcpus = 1
memory = 256
firmware_override = "/opt/xtf/tests/xl036-target/test-hvm64-xl036-target"
on_reboot = "destroy"
EOF
    xl create -q /root/target-norm.cfg
    TDOM=$(xl domid xl036-norm-t)
    wait_console_pat /var/log/xen/console/guest-xl036-norm-t.log "TARGET_READY" 200 || true
    cat /var/log/xen/console/guest-xl036-norm-t.log

    cat > /root/stub-unauth.cfg <<EOF
name = "xl036-norm-u"
type = "pv"
vcpus = 1
memory = 32
kernel = "/opt/xtf/tests/xl036-stub/test-pv64-xl036-stub"
extra = "target=$TDOM mode=unauth gfn=1000"
EOF
    xl create -F /root/stub-unauth.cfg >/dev/null 2>&1 || true
    cat /var/log/xen/console/guest-xl036-norm-u.log

    cat > /root/stub-norm.cfg <<EOF
name = "xl036-norm-s"
type = "pv"
vcpus = 1
memory = 32
kernel = "/opt/xtf/tests/xl036-stub/test-pv64-xl036-stub"
extra = "target=$TDOM mode=normal gfn=1000"
EOF
    xl create -q -p /root/stub-norm.cfg
    SDOM=$(xl domid xl036-norm-s)
    /root/xl036_xc set-target "$SDOM" "$TDOM"
    xl unpause "$SDOM"
    for _ in $(seq 1 50); do
        xl domid xl036-norm-s >/dev/null 2>&1 || break
        sleep 0.05
    done
    cat /var/log/xen/console/guest-xl036-norm-s.log
    xl destroy "$TDOM"
}

run_libxl() {
    echo "=== Path A: standard xl destroy <target> with registered stubdom ($CYCLES cycles) ==="
    xl vcpu-pin 0 all 0,3

    for iter in $(seq 1 "$CYCLES"); do
        TNAME="xl036-at-${iter}"
        SNAME="xl036-as-${iter}"
        rm -f "/var/log/xen/console/guest-${TNAME}.log" "/var/log/xen/console/guest-${SNAME}.log"

        cat > /root/target-a.cfg <<EOF
name = "$TNAME"
type = "hvm"
vcpus = 1
memory = 256
firmware_override = "/opt/xtf/tests/xl036-target/test-hvm64-xl036-target"
on_reboot = "destroy"
EOF
        xl create -q /root/target-a.cfg
        TDOM=$(xl domid "$TNAME")
        xl vcpu-pin "$TDOM" 0 2
        wait_console_pat "/var/log/xen/console/guest-${TNAME}.log" "TARGET_READY" 200 || true

        cat > /root/stub-a.cfg <<EOF
name = "$SNAME"
type = "pv"
vcpus = 1
memory = 32
kernel = "/opt/xtf/tests/xl036-stub/test-pv64-xl036-stub"
extra = "target=$TDOM mode=race gfn=1000 stride=200 count=64 iters=50000000"
EOF
        xl create -q -p /root/stub-a.cfg
        SDOM=$(xl domid "$SNAME")
        /root/xl036_xc set-target "$SDOM" "$TDOM"
        xenstore-write "/local/domain/${TDOM}/image/device-model-domid" "$SDOM"
        xenstore-write "/local/domain/${SDOM}/target" "$TDOM"
        xl vcpu-pin "$SDOM" 0 1
        xl unpause "$SDOM"
        wait_console_pat "/var/log/xen/console/guest-${SNAME}.log" "RACE_READY" 200 || true

        taskset -c 0 xl destroy "$TDOM"
        LINE=$(grep "RACE_DONE" "/var/log/xen/console/guest-${SNAME}.log" 2>/dev/null || echo "STUB_PAUSED_BY_LIBXL")
        echo "pathA iter=$iter target=$TDOM stub=$SDOM $LINE"
    done
}

run_race() {
    echo "=== Path B: concurrent xc_domain_destroy(target) while stubdom loops HVMOP_get_mem_type ($CYCLES cycles) ==="
    xl vcpu-pin 0 all 0,3

    for iter in $(seq 1 "$CYCLES"); do
        TNAME="xl036-bt-${iter}"
        SNAME="xl036-bs-${iter}"
        rm -f "/var/log/xen/console/guest-${TNAME}.log" "/var/log/xen/console/guest-${SNAME}.log"

        cat > /root/target-b.cfg <<EOF
name = "$TNAME"
type = "hvm"
vcpus = 1
memory = 256
firmware_override = "/opt/xtf/tests/xl036-target/test-hvm64-xl036-target"
on_reboot = "destroy"
EOF
        xl create -q /root/target-b.cfg
        TDOM=$(xl domid "$TNAME")
        xl vcpu-pin "$TDOM" 0 2
        wait_console_pat "/var/log/xen/console/guest-${TNAME}.log" "TARGET_READY" 200 || true

        cat > /root/stub-b.cfg <<EOF
name = "$SNAME"
type = "pv"
vcpus = 1
memory = 32
kernel = "/opt/xtf/tests/xl036-stub/test-pv64-xl036-stub"
extra = "target=$TDOM mode=race gfn=1000 stride=200 count=64 iters=50000000"
EOF
        xl create -q -p /root/stub-b.cfg
        SDOM=$(xl domid "$SNAME")
        /root/xl036_xc set-target "$SDOM" "$TDOM"
        xl vcpu-pin "$SDOM" 0 1
        xl unpause "$SDOM"
        wait_console_pat "/var/log/xen/console/guest-${SNAME}.log" "RACE_READY" 200 || true

        taskset -c 0 /root/xl036_xc destroy "$TDOM"
        cleanup_target_xs "$TDOM"

        for _ in $(seq 1 100); do
            xl domid "$SNAME" >/dev/null 2>&1 || break
            sleep 0.02
        done
        if xl domid "$SNAME" >/dev/null 2>&1; then
            xl destroy "$SNAME"
        fi

        LINE=$(grep "RACE_DONE" "/var/log/xen/console/guest-${SNAME}.log" 2>/dev/null || echo "NO_RACE_DONE")
        echo "pathB iter=$iter target=$TDOM stub=$SDOM $LINE"
    done
}

case "$MODE" in
    normal) run_normal ;;
    libxl)  run_libxl ;;
    race)   run_race ;;
    all)    run_normal; run_libxl; run_race ;;
    *)      echo "unknown mode $MODE" >&2; exit 2 ;;
esac
