#!/bin/bash
set -euo pipefail

echo "=== ENVIRONMENT ==="
echo "hostname: $(hostname)"
echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A)"
xl info | grep -E '^(host|xen_version|virt_caps|xen_commandline)'
echo "xenconsoled_binary: $(ls -l /usr/sbin/xenconsoled)"

echo "=== BUILD XTF GUESTS ==="
make -C /opt/xtf -j4

cat > /tmp/gates2-n10-base.cfg <<'CFG'
name = "gates2-n10-base"
type = "pv"
kernel = "/opt/xtf/tests/n10-b/test-pv64-n10-b"
memory = 32
vcpus = 1
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
CFG

cat > /tmp/gates2-n10-a.cfg <<'CFG'
name = "gates2-n10-a"
type = "pv"
kernel = "/opt/xtf/tests/n10-a/test-pv64-n10-a"
memory = 32
vcpus = 1
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
CFG

cat > /tmp/gates2-n10-b.cfg <<'CFG'
name = "gates2-n10-b"
type = "pv"
kernel = "/opt/xtf/tests/n10-b/test-pv64-n10-b"
memory = 32
vcpus = 1
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
CFG

run_scenario() {
    local label=$1
    shift
    echo ""
    echo "============================================================"
    echo "SCENARIO: $label"
    echo "ARGS: $*"
    echo "============================================================"

    systemctl stop xenconsoled.service || true
    pkill -x xenconsoled 2>/dev/null || true
    sleep 0.5
    rm -f /var/log/xen/console/guest-gates2-n10-*.log

    /usr/sbin/xenconsoled "$@" &
    local xcpid=$!
    sleep 0.5
    echo "xenconsoled_ps: $(ps -o pid,args -p "$xcpid" --no-headers)"

    echo "--- [1] Normal-use single-guest full-line baseline (gates2-n10-base) ---"
    xl create /tmp/gates2-n10-base.cfg
    for _ in $(seq 1 50); do
        if [ -f /var/log/xen/console/guest-gates2-n10-base.log ] && grep -q 'Test result: SUCCESS' /var/log/xen/console/guest-gates2-n10-base.log; then
            break
        fi
        sleep 0.1
    done
    sleep 0.3
    echo ">>> VERBATIM /var/log/xen/console/guest-gates2-n10-base.log <<<"
    nl -ba /var/log/xen/console/guest-gates2-n10-base.log

    echo "--- [2] Two-guest interleaved partial-line repro (gates2-n10-a + gates2-n10-b) ---"
    xl create /tmp/gates2-n10-a.cfg
    local domid_a
    domid_a=$(xl domid gates2-n10-a)
    echo "started gates2-n10-a domid=$domid_a"
    for _ in $(seq 1 50); do
        if [ -f /var/log/xen/console/guest-gates2-n10-a.log ] && grep -q 'GUEST_A_PART1 ' /var/log/xen/console/guest-gates2-n10-a.log; then
            break
        fi
        sleep 0.1
    done
    echo "guest-gates2-n10-a.log after PART1 (before Guest B):"
    cat /var/log/xen/console/guest-gates2-n10-a.log
    echo ""
    echo "[EOF-no-newline-check] last byte hex: $(tail -c 1 /var/log/xen/console/guest-gates2-n10-a.log | od -An -tx1)"

    xl create /tmp/gates2-n10-b.cfg
    for _ in $(seq 1 50); do
        if [ -f /var/log/xen/console/guest-gates2-n10-b.log ] && grep -q 'Test result: SUCCESS' /var/log/xen/console/guest-gates2-n10-b.log; then
            break
        fi
        sleep 0.1
    done
    sleep 0.3
    echo "guest-gates2-n10-b.log completed; now waking gates2-n10-a via console tty..."
    local tty_a
    tty_a=$(xenstore-read "/local/domain/$domid_a/console/tty")
    echo "gates2-n10-a tty=$tty_a"
    printf 'G' > "$tty_a"
    for _ in $(seq 1 50); do
        if grep -q 'Test result: SUCCESS' /var/log/xen/console/guest-gates2-n10-a.log; then
            break
        fi
        sleep 0.1
    done
    sleep 0.3

    echo ">>> VERBATIM /var/log/xen/console/guest-gates2-n10-b.log <<<"
    nl -ba /var/log/xen/console/guest-gates2-n10-b.log
    echo ">>> VERBATIM /var/log/xen/console/guest-gates2-n10-a.log <<<"
    nl -ba /var/log/xen/console/guest-gates2-n10-a.log

    kill "$xcpid" 2>/dev/null || true
    wait "$xcpid" 2>/dev/null || true
}

run_scenario "explicit --log=guest --timestamp=guest" -i --log=guest --log-dir=/var/log/xen/console --timestamp=guest
run_scenario "stock xen44 --log=all --timestamp=all --replace-escape" -i --log=all --log-dir=/var/log/xen/console --replace-escape --timestamp=all

systemctl start xenconsoled.service || true
