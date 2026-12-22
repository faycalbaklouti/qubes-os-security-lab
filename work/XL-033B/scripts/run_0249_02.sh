#!/bin/bash
set -euo pipefail

echo "=== ENV ==="
date -u
uname -a
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "xenstored_pid=$(pidof xenstored)"
xenstore-control quota

run_one() {
    local label="$1"
    local mode="$2"
    local cfg="/tmp/xl033b-rm-${label}.cfg"
    local name="xl033b-rm-${label}"
    local glog="/var/log/xen/console/guest-${name}.log"

    rm -f "$glog"
    cat > "$cfg" <<EOF
name="${name}"
vcpus=1
type="pvh"
memory=128
kernel="/opt/xtf/tests/xl033b-xs-rm/test-hvm64-xl033b-xs-rm"
on_reboot="destroy"
EOF

    local t0
    t0=$(date -u "+%Y-%m-%d %H:%M:%S")
    echo ""
    echo "=== RUN ${label} (mode=${mode}) ==="
    xl create -p "$cfg"
    local domid
    domid=$(xl domid "$name")
    echo "domid=${domid}"
    xenstore-write "/local/domain/${domid}/data/xl033b_mode" "$mode"
    xenstore-chmod "/local/domain/${domid}/data/xl033b_mode" "n${domid}"
    xl unpause "$name"

    local waited=0
    while xl domid "$name" >/dev/null 2>&1; do
        sleep 0.2
        waited=$((waited + 1))
        if [ "$waited" -ge 100 ]; then
            echo "TIMEOUT waiting for ${name}"
            xl destroy "$name" 2>/dev/null || true
            break
        fi
    done

    echo "--- guest console ---"
    cat "$glog" 2>&1 || true
    echo "--- journalctl -t xenstored since ${t0} ---"
    journalctl -t xenstored --since "$t0" --no-pager 2>&1 || true
    echo "--- post-run xenstored health ---"
    echo "xenstored_pid=$(pidof xenstored) dom0_id=$(xenstore-read /local/domain/0/domid)"
    rm -f "$cfg"
}

run_one "normal" "normal"
for i in 1 2 3; do
    run_one "twonode-r${i}" "twonode"
done
for i in 1 2 3; do
    run_one "transnodes-r${i}" "transnodes"
done
