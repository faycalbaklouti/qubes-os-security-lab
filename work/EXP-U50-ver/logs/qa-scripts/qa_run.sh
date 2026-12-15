#!/bin/bash
set -euo pipefail

RPMS=/root/e2e/EXP-U50-ver/rpms
WORK=/var/tmp/e2e-u50ver
RUNS=$WORK/runs
ATT=e2e-u50ver-att

mkdir -p "$RUNS"
chmod 0755 "$WORK"
chmod 0777 "$RUNS"
chmod 0644 "$WORK"/qa_*.py

asuser() {
    runuser -u user -- env \
        DISPLAY=:0 \
        XAUTHORITY=/run/lightdm/user/xauthority \
        XDG_RUNTIME_DIR=/run/user/1000 \
        DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
        "$@"
}

guid_meta() {
    local pid exe sha
    pid=$(pgrep -f "qubes-guid -N $ATT " | head -1 || true)
    if [ -n "$pid" ]; then
        exe=$(readlink -f "/proc/$pid/exe" 2>/dev/null || echo "?")
        sha=$(sha256sum "/proc/$pid/exe" 2>/dev/null | awk '{print $1}' || echo "?")
        echo "pid=$pid exe=$exe sha256=$sha"
    else
        echo "pid=NONE"
    fi
}

restart_att_guid() {
    pkill -f "qubes-guid -N $ATT " || true
    sleep 0.6
    asuser /usr/bin/qvm-start-daemon "$ATT" >/dev/null 2>&1 || true
    sleep 1.8
    echo "guid: $(guid_meta)"
}

run_stack_arm() {
    local arm="$1"
    local order_mode="$2"
    local out="$RUNS/$arm"
    mkdir -p "$out"
    chmod 0777 "$out"
    {
        echo "arm=$arm time=$(date -u +%FT%TZ)"
        echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo none)"
        rpm -q qubes-gui-daemon qubes-core-qrexec-dom0 qubes-core-admin-addon-whonix xfwm4 xfce4-screensaver
        echo "active_guid=$(guid_meta)"
    } > "$out/meta.txt"

    if [ "$order_mode" = "dom0-first" ]; then
        asuser python3 "$WORK/qa_stack.py" "$ATT" "$out/stack.json" 1600 2400 > "$out/dom0.log" 2>&1 &
        local dpid=$!
        sleep 0.6
        qvm-run --pass-io "$ATT" "DISPLAY=:0 python3 /home/user/qa_popup.py 360 200 1800" > "$out/guest.log" 2>&1 || true
        wait "$dpid" || true
    else
        qvm-run --pass-io "$ATT" "DISPLAY=:0 python3 /home/user/qa_popup.py 360 200 2500" > "$out/guest.log" 2>&1 &
        local gpid=$!
        sleep 0.7
        asuser python3 "$WORK/qa_stack.py" "$ATT" "$out/stack.json" 1100 1800 > "$out/dom0.log" 2>&1 || true
        wait "$gpid" || true
    fi
    echo "=== $arm ==="
    cat "$out/meta.txt"
    cat "$out/dom0.log"
}

qvm-run --pass-io --no-gui "$ATT" "cat > /home/user/qa_popup.py" < "$WORK/qa_popup.py"
restart_att_guid

exec 9>/root/e2e/LOCK.display
flock 9

run_stack_arm "arm1-stock-4.3.20-popup-after-dom0" "dom0-first"
run_stack_arm "arm2-stock-4.3.20-popup-before-dom0" "popup-first"

qvm-features "$ATT" gui-override-redirect disabled
restart_att_guid
run_stack_arm "arm3-stock-4.3.20-ordisabled-mitigation" "dom0-first"
qvm-features -D "$ATT" gui-override-redirect
restart_att_guid

flock -u 9
exec 9>&-

exec 8>/root/e2e/LOCK
flock 8
exec 9>/root/e2e/LOCK.display
flock 9

restore_stock_rpms() {
    rpm -Uvh --oldpackage --nodeps --force "$RPMS"/stock/qubes-gui-daemon-4.3.20-1.fc41.x86_64.rpm >/dev/null 2>&1 || true
    restart_att_guid >/dev/null 2>&1 || true
    local rv sha
    rv=$(rpm -V qubes-gui-daemon qubes-gui-dom0 qubes-audio-daemon qubes-audio-dom0 qubes-gui-daemon-selinux 2>&1 || true)
    sha=$(sha256sum /usr/bin/qubes-guid | awk '{print $1}')
    echo "$(date -u +%FT%TZ) EXP-U50-ver SWAP END restored stock 4.3.20-1.fc41 sha256=$sha rpm-V=[$rv]" >> /root/e2e/SWAP.log
    echo "RESTORE_CHECK sha256=$sha rpm_V=[$rv]"
}
trap restore_stock_rpms EXIT

echo "$(date -u +%FT%TZ) EXP-U50-ver SWAP START install qubes-gui-daemon-4.4.0-1.gd193.fc41 (single-pkg --nodeps stacking QA)" >> /root/e2e/SWAP.log
rpm -Uvh --nodeps "$RPMS"/gd193/qubes-gui-daemon-4.4.0-1.gd193.fc41.x86_64.rpm
restart_att_guid

run_stack_arm "arm4-pr193-gd193-popup-after-dom0" "dom0-first"
run_stack_arm "arm5-pr193-gd193-popup-before-dom0" "popup-first"

restore_stock_rpms
trap - EXIT
flock -u 8
exec 8>&-
flock -u 9
exec 9>&-
echo "QA_STACK_COMPLETE"
