#!/usr/bin/env bash
set -euo pipefail

DOMA_ENV="${1:-hvm64}"
DOMB_ENV="${2:-hvm64}"
DOMA_EXTRA="${3:-}"
DOMB_EXTRA="${4:-}"

echo "=== DOM0 IDENTITY AND VERSIONS ==="
echo "hostname=$(hostname)"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
uname -a
rpm -q xen-hypervisor 2>&1 || echo "rpm -q xen-hypervisor: N/A (Debian xenlab dom0)"
xl info

echo "=== BASELINE XTF SANITY ==="
/opt/xtf/xtf-runner --results-mode=logfile test-pv64-example test-hvm64-example

DOMA_CFG="/opt/xtf/tests/xl059-doma/test-${DOMA_ENV}-xl059-doma.cfg"
DOMB_CFG="/opt/xtf/tests/xl059-domb/test-${DOMB_ENV}-xl059-domb.cfg"
DOMB_NAME="test-${DOMB_ENV}-xl059-domb"
DOMA_NAME="test-${DOMA_ENV}-xl059-doma"
LOGB="/var/log/xen/console/guest-${DOMB_NAME}.log"
LOGA="/var/log/xen/console/guest-${DOMA_NAME}.log"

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
        if ! xl domid "$name" >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.1
    done
    echo "TIMEOUT waiting for $name to exit" >&2
    xl list
    return 1
}

write_guest_xs() {
    local domid="$1"
    local key="$2"
    local val="$3"
    local full="/local/domain/${domid}/${key}"
    xenstore-write "$full" "$val"
    xenstore-chmod "$full" "n0" "r${domid}"
}

run_doma_mode() {
    local mode="$1"
    local lines_before=0
    if [ -f "$LOGA" ]; then
        lines_before=$(wc -l < "$LOGA")
    fi
    if [ -n "$DOMA_EXTRA" ]; then
        xl create -p "$DOMA_CFG" "$DOMA_EXTRA" >/dev/null
    else
        xl create -p "$DOMA_CFG" >/dev/null
    fi
    local domid_a
    domid_a=$(xl domid "$DOMA_NAME")
    write_guest_xs "$domid_a" "data/xl059_mode" "$mode"
    xl unpause "$domid_a"
    wait_for_dom_exit "$DOMA_NAME"
    echo "--- Domain A (${DOMA_NAME}, domid=${domid_a}, mode=${mode}) guest log ---"
    tail -n +"$((lines_before + 1))" "$LOGA"
}

LINES_B=0
if [ -f "$LOGB" ]; then
    LINES_B=$(wc -l < "$LOGB")
fi

if [ -n "$DOMB_EXTRA" ]; then
    xl create -p "$DOMB_CFG" "$DOMB_EXTRA" >/dev/null
else
    xl create -p "$DOMB_CFG" >/dev/null
fi
DOMID_B=$(xl domid "$DOMB_NAME")
write_guest_xs "$DOMID_B" "data/xl059_wait" "1"
write_guest_xs "$DOMID_B" "data/xl059_cmd" "wait"
xl unpause "$DOMID_B"

for _ in $(seq 1 100); do
    if [ -f "$LOGB" ] && tail -n +"$((LINES_B + 1))" "$LOGB" | grep -q "XL059-B READY"; then
        break
    fi
    sleep 0.1
done

echo "=== STAGE 0: BEFORE DOMAIN A ==="
tail -n +"$((LINES_B + 1))" "$LOGB"
dump_dom_evtchn "$DOMID_B" "STAGE0_BEFORE_A"

echo "=== STAGE 1: DOMAIN A evtchn_2l_set_pending (word 0, vcpu 32) ==="
run_doma_mode "set_pending_w0"
dump_dom_evtchn "$DOMID_B" "STAGE1_AFTER_A_SET_PENDING_W0"

echo "=== STAGE 2: DOMAIN A masked EVTCHNOP_send (word 2, vcpu 32, no unmask) ==="
run_doma_mode "masked_send_w2"
dump_dom_evtchn "$DOMID_B" "STAGE2_AFTER_A_MASKED_SEND_W2"

echo "=== STAGE 3: DOMAIN A evtchn_2l_unmask (word 2, vcpu 32) ==="
run_doma_mode "unmask_w2"
dump_dom_evtchn "$DOMID_B" "STAGE3_AFTER_A_UNMASK_W2"

write_guest_xs "$DOMID_B" "data/xl059_cmd" "exit"
wait_for_dom_exit "$DOMB_NAME"
echo "--- Domain B final log ---"
tail -n +"$((LINES_B + 1))" "$LOGB"

echo "=== STAGE 4: NEW OBSERVER DOMAIN B2 AFTER BOTH A AND B EXITED ==="
LINES_B2=$(wc -l < "$LOGB")
if [ -n "$DOMB_EXTRA" ]; then
    xl create -p "$DOMB_CFG" "$DOMB_EXTRA" >/dev/null
else
    xl create -p "$DOMB_CFG" >/dev/null
fi
DOMID_B2=$(xl domid "$DOMB_NAME")
write_guest_xs "$DOMID_B2" "data/xl059_wait" "1"
write_guest_xs "$DOMID_B2" "data/xl059_cmd" "wait"
xl unpause "$DOMID_B2"
for _ in $(seq 1 100); do
    if tail -n +"$((LINES_B2 + 1))" "$LOGB" | grep -q "XL059-B READY"; then
        break
    fi
    sleep 0.1
done
tail -n +"$((LINES_B2 + 1))" "$LOGB"
dump_dom_evtchn "$DOMID_B2" "STAGE4_NEW_DOMAIN_B2_PERSISTENCE"
write_guest_xs "$DOMID_B2" "data/xl059_cmd" "exit"
wait_for_dom_exit "$DOMB_NAME"

echo "=== STAGE 5: NORMAL-USE CONTROL (registered vcpu_info on vCPU 32 + standard XTF) ==="
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-xl059-ctrl test-pv64-xl059-ctrl test-pv64-example test-hvm64-example
