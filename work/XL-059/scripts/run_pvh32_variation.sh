#!/usr/bin/env bash
set -euo pipefail

mkdir -p /root/pvh-cfg
cat > /root/pvh-cfg/test-pvh32-xl059-doma.cfg <<'EOF'
name="test-pvh32-xl059-doma"
vcpus=33
type="pvh"
memory=128
kernel="/opt/xtf/tests/xl059-doma/test-hvm32-xl059-doma"
on_reboot="destroy"
EOF

cat > /root/pvh-cfg/test-pvh32-xl059-domb.cfg <<'EOF'
name="test-pvh32-xl059-domb"
vcpus=33
type="pvh"
memory=128
kernel="/opt/xtf/tests/xl059-domb/test-hvm32-xl059-domb"
on_reboot="destroy"
EOF

echo "=== PVH32 DOM0 IDENTITY ==="
echo "hostname=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "xen_version|build_id"

LOGB="/var/log/xen/console/guest-test-pvh32-xl059-domb.log"
LOGA="/var/log/xen/console/guest-test-pvh32-xl059-doma.log"

dump_dom_evtchn() {
    local domid="$1" tag="$2"
    xl dmesg -c >/dev/null
    xl debug-keys e
    sleep 0.25
    echo "--- evtchn dump (${tag}, domid=${domid}) ---"
    xl dmesg | awk -v d="Event channel information for domain ${domid}:" '
        index($0, d) { p=1; print; next }
        p && index($0, "Event channel information for domain ") { p=0 }
        p { print }
    '
}

wait_for_dom_exit() {
    local name="$1"
    for _ in $(seq 1 150); do
        if ! xl domid "$name" >/dev/null 2>&1; then return 0; fi
        sleep 0.1
    done
    return 1
}

write_guest_xs() {
    local domid="$1" key="$2" val="$3"
    local full="/local/domain/${domid}/${key}"
    xenstore-write "$full" "$val"
    xenstore-chmod "$full" "n0" "r${domid}"
}

run_doma_mode() {
    local mode="$1"
    local lines_before=0
    [ -f "$LOGA" ] && lines_before=$(wc -l < "$LOGA")
    xl create -p /root/pvh-cfg/test-pvh32-xl059-doma.cfg >/dev/null
    local domid_a
    domid_a=$(xl domid test-pvh32-xl059-doma)
    write_guest_xs "$domid_a" "data/xl059_mode" "$mode"
    xl unpause "$domid_a"
    wait_for_dom_exit test-pvh32-xl059-doma
    tail -n +"$((lines_before + 1))" "$LOGA"
}

LINES_B=0
[ -f "$LOGB" ] && LINES_B=$(wc -l < "$LOGB")
xl create -p /root/pvh-cfg/test-pvh32-xl059-domb.cfg >/dev/null
DOMID_B=$(xl domid test-pvh32-xl059-domb)
write_guest_xs "$DOMID_B" "data/xl059_wait" "1"
write_guest_xs "$DOMID_B" "data/xl059_cmd" "wait"
xl unpause "$DOMID_B"
for _ in $(seq 1 100); do
    if [ -f "$LOGB" ] && tail -n +"$((LINES_B + 1))" "$LOGB" | grep -q "XL059-B READY"; then break; fi
    sleep 0.1
done

echo "=== PVH32 STAGE 0: BEFORE DOMAIN A ==="
tail -n +"$((LINES_B + 1))" "$LOGB"
dump_dom_evtchn "$DOMID_B" "PVH32_STAGE0_BEFORE_A"

echo "=== PVH32 STAGE 1: DOMAIN A evtchn_2l_set_pending (32-bit word 0, port 3) ==="
run_doma_mode "set_pending_w0"
dump_dom_evtchn "$DOMID_B" "PVH32_STAGE1_AFTER_A_SET_PENDING_W0"

echo "=== PVH32 STAGE 2: DOMAIN A evtchn_2l_unmask (32-bit word 2, port 64) ==="
run_doma_mode "unmask_w2"
dump_dom_evtchn "$DOMID_B" "PVH32_STAGE2_AFTER_A_UNMASK_W2"

write_guest_xs "$DOMID_B" "data/xl059_cmd" "exit"
wait_for_dom_exit test-pvh32-xl059-domb
