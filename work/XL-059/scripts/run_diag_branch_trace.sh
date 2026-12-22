#!/usr/bin/env bash
set -euo pipefail

echo "=== DIAG TRACE DOM0 IDENTITY ==="
echo "hostname=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "xen_version|build_id|xen_commandline"

DOMA_CFG="/opt/xtf/tests/xl059-doma/test-hvm64-xl059-doma.cfg"
DOMB_CFG="/opt/xtf/tests/xl059-domb/test-hvm64-xl059-domb.cfg"
LOGB="/var/log/xen/console/guest-test-hvm64-xl059-domb.log"
LOGA="/var/log/xen/console/guest-test-hvm64-xl059-doma.log"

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

xl dmesg -c >/dev/null

LINES_B=0
[ -f "$LOGB" ] && LINES_B=$(wc -l < "$LOGB")
xl create -p "$DOMB_CFG" >/dev/null
DOMID_B=$(xl domid test-hvm64-xl059-domb)
write_guest_xs "$DOMID_B" "data/xl059_wait" "1"
write_guest_xs "$DOMID_B" "data/xl059_cmd" "wait"
xl unpause "$DOMID_B"
for _ in $(seq 1 100); do
    if [ -f "$LOGB" ] && tail -n +"$((LINES_B + 1))" "$LOGB" | grep -q "XL059-B READY"; then break; fi
    sleep 0.1
done
echo "=== DOMAIN B READY (domid=${DOMID_B}) ==="
tail -n +"$((LINES_B + 1))" "$LOGB"

LINES_A=0
[ -f "$LOGA" ] && LINES_A=$(wc -l < "$LOGA")
xl create -p "$DOMA_CFG" >/dev/null
DOMID_A=$(xl domid test-hvm64-xl059-doma)
write_guest_xs "$DOMID_A" "data/xl059_mode" "both"
xl unpause "$DOMID_A"
wait_for_dom_exit test-hvm64-xl059-doma
echo "=== DOMAIN A DONE (domid=${DOMID_A}, mode=both: set_pending w0 + unmask w2) ==="
tail -n +"$((LINES_A + 1))" "$LOGA"

echo "=== TRIGGER DOMAIN B send_all (w0 set_pending, w1 set_pending, w2 unmask, w3 unmask) ==="
write_guest_xs "$DOMID_B" "data/xl059_cmd" "send_all"
for _ in $(seq 1 100); do
    if tail -n +"$((LINES_B + 1))" "$LOGB" | grep -q "XL059-B unmask p3="; then break; fi
    sleep 0.1
done
write_guest_xs "$DOMID_B" "data/xl059_cmd" "exit"
wait_for_dom_exit test-hvm64-xl059-domb
tail -n +"$((LINES_B + 1))" "$LOGB"

echo "=== RUN NORMAL-USE CONTROL (registered vcpu_info on vCPU 32) ==="
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-xl059-ctrl

echo "=== VERBATIM XL059-TRACE LINES FROM XEN CONSOLE ==="
xl dmesg | grep "XL059-TRACE"
