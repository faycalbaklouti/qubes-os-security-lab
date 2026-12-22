#!/usr/bin/env bash
set -euo pipefail

mkdir -p /root/pvh-cfg
cat > /root/pvh-cfg/test-pvh64-xl059-doma.cfg <<'EOF'
name="test-pvh64-xl059-doma"
vcpus=33
type="pvh"
memory=128
kernel="/opt/xtf/tests/xl059-doma/test-hvm64-xl059-doma"
on_reboot="destroy"
EOF

cat > /root/pvh-cfg/test-pvh64-xl059-domb.cfg <<'EOF'
name="test-pvh64-xl059-domb"
vcpus=33
type="pvh"
memory=128
kernel="/opt/xtf/tests/xl059-domb/test-hvm64-xl059-domb"
on_reboot="destroy"
EOF

echo "=== DOM0 IDENTITY ==="
echo "hostname=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "xen_version|build_id|xen_commandline"

LOGB="/var/log/xen/console/guest-test-pvh64-xl059-domb.log"
LOGA="/var/log/xen/console/guest-test-pvh64-xl059-doma.log"

dump_dom_evtchn() {
    local domid="$1"
    local tag="$2"
    xl dmesg -c >/dev/null
    xl debug-keys e
    sleep 0.25
    echo "--- evtchn dump (${tag}, domid=${domid}) ---"
    xl dmesg | awk -v d="Event channel information for domain ${domid}:" '
        index($0, d) { p=1; print; next }
        p && index($0, "Event channel information for domain ") { p=0 }
        p { print }
    '
    xl dmesg -c >/dev/null
    xl debug-keys q
    sleep 0.25
    xl dmesg | awk -v d="VCPU information and callbacks for domain ${domid}:" '
        index($0, d) { p=1; print; next }
        p && index($0, "VCPU information and callbacks for domain ") { p=0 }
        p && (index($0, "VCPU0:") || index($0, "VCPU32:")) { print }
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
    xl create -p /root/pvh-cfg/test-pvh64-xl059-doma.cfg >/dev/null
    local domid_a
    domid_a=$(xl domid test-pvh64-xl059-doma)
    write_guest_xs "$domid_a" "data/xl059_mode" "$mode"
    xl unpause "$domid_a"
    wait_for_dom_exit test-pvh64-xl059-doma
    tail -n +"$((lines_before + 1))" "$LOGA"
}

LINES_B=0
[ -f "$LOGB" ] && LINES_B=$(wc -l < "$LOGB")
xl create -p /root/pvh-cfg/test-pvh64-xl059-domb.cfg >/dev/null
DOMID_B=$(xl domid test-pvh64-xl059-domb)
write_guest_xs "$DOMID_B" "data/xl059_wait" "1"
write_guest_xs "$DOMID_B" "data/xl059_cmd" "wait"
xl unpause "$DOMID_B"
for _ in $(seq 1 100); do
    if [ -f "$LOGB" ] && tail -n +"$((LINES_B + 1))" "$LOGB" | grep -q "XL059-B READY"; then break; fi
    sleep 0.1
done

echo "=== PVH STAGE 0: BEFORE DOMAIN A ==="
tail -n +"$((LINES_B + 1))" "$LOGB"
dump_dom_evtchn "$DOMID_B" "PVH_STAGE0_BEFORE_A"

echo "=== PVH STAGE 1: DOMAIN A evtchn_2l_set_pending (word 0, vcpu 32) ==="
run_doma_mode "set_pending_w0"
dump_dom_evtchn "$DOMID_B" "PVH_STAGE1_AFTER_A_SET_PENDING_W0"

echo "=== PVH STAGE 2: DOMAIN A masked EVTCHNOP_send (word 2, vcpu 32, no unmask) ==="
run_doma_mode "masked_send_w2"
dump_dom_evtchn "$DOMID_B" "PVH_STAGE2_AFTER_A_MASKED_SEND_W2"

echo "=== PVH STAGE 3: DOMAIN A evtchn_2l_unmask (word 2, vcpu 32) ==="
run_doma_mode "unmask_w2"
dump_dom_evtchn "$DOMID_B" "PVH_STAGE3_AFTER_A_UNMASK_W2"

write_guest_xs "$DOMID_B" "data/xl059_cmd" "exit"
wait_for_dom_exit test-pvh64-xl059-domb
