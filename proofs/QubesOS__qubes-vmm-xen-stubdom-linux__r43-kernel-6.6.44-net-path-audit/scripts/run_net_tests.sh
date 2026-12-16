#!/bin/bash
set -euo pipefail
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) note='nested lab, KSM on at L0'"
rpm -q xen-hypervisor kernel-qubes-vm qubes-core-dom0

qvm-run -p -u root test-net 'cat > /tmp/net_tester.py && chmod +x /tmp/net_tester.py' < /root/lab/net_tester.py

wait_for_guest_ack() {
    local log="/var/log/xen/console/guest-test-hvm-emu-dm.log"
    local elapsed=0
    while [ "$elapsed" -lt 160 ]; do
        if [ -f "$log" ] && grep -q "udhcpd: sending ACK" "$log"; then
            echo "guest_dhcp_ack_seen_at=${elapsed}s"
            return 0
        fi
        sleep 2
        elapsed=$((elapsed + 2))
    done
    echo "WARN: guest_dhcp_ack timeout after ${elapsed}s"
    return 1
}

probe_running_emu() {
    local arm_label="$1"
    xl list
    local dm_id gd_id
    dm_id=$(xl domid test-hvm-emu-dm)
    gd_id=$(xl domid test-hvm-emu)
    echo "dm_id=$dm_id gd_id=$gd_id"
    xl network-list test-hvm-emu-dm
    xl network-list test-hvm-emu || true
    xenstore-ls -fp "/local/domain/${dm_id}/device/vif"

    echo "--- Ping guest 10.137.0.25 from test-net ---"
    timeout 20 qvm-run -p -u root test-net "ping -c 2 -W 3 10.137.0.25 && ip -s link show vif${dm_id}.0" < /dev/null

    local offers_before offers_after
    offers_before=$(grep -c "udhcpd: sending OFFER" /var/log/xen/console/guest-test-hvm-emu-dm.log || true)
    echo "--- Run CVE-2026-99805 + short-frame net-qube test on vif${dm_id}.0 (offers_before=$offers_before) ---"
    timeout 45 qvm-run -p -u root test-net "python3 /tmp/net_tester.py vif${dm_id}.0" < /dev/null
    sleep 1
    offers_after=$(grep -c "udhcpd: sending OFFER" /var/log/xen/console/guest-test-hvm-emu-dm.log || true)
    echo "stubdom_console_offers_delta=$((offers_after - offers_before)) (before=$offers_before after=$offers_after)"

    echo "--- Stubdomain console log excerpt ($arm_label) ---"
    grep -E "Linux version|Command line|Spectre|xen_netfront|vif|br0:|udhcpd:|qemu" /var/log/xen/console/guest-test-hvm-emu-dm.log | head -n 45
    echo "--- Tail of stubdomain console ($arm_label) ---"
    tail -n 15 /var/log/xen/console/guest-test-hvm-emu-dm.log
}

run_arm() {
    local arm_label="$1"
    local rpm_std="$2"
    local rpm_full="$3"
    local reuse_warm="${4:-0}"
    echo ""
    echo "================================================================"
    echo "ARM: $arm_label ($(date -u +%FT%TZ))"
    echo "================================================================"
    if [ "$reuse_warm" = "1" ] && xl domid test-hvm-emu-dm >/dev/null 2>&1; then
        rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
        sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-kernel /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel
    else
        qvm-kill test-hvm-emu 2>/dev/null || true
        sleep 2
        rpm -Uvh --oldpackage --force "/root/lab/rpms/$rpm_std" "/root/lab/rpms/$rpm_full"
        rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
        sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-kernel /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel
        rm -f /var/log/xen/console/guest-test-hvm-emu-dm.log
        qvm-start test-hvm-emu
        wait_for_guest_ack
        sleep 2
    fi
    probe_running_emu "$arm_label"
}

run_arm "1-stock-6.6.44" \
    "xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64.rpm" \
    "xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64.rpm" "0"

run_arm "2-rebuilt-k66164" \
    "xen-hvm-stubdom-linux-4.3.4-1.labk66164.fc41.x86_64.rpm" \
    "xen-hvm-stubdom-linux-full-4.3.4-1.labk66164.fc41.x86_64.rpm" "0"

run_arm "3-rebuilt-k61862" \
    "xen-hvm-stubdom-linux-4.3.4-1.labk61862.fc41.x86_64.rpm" \
    "xen-hvm-stubdom-linux-full-4.3.4-1.labk61862.fc41.x86_64.rpm" "0"

run_arm "4-revert-stock-6.6.44" \
    "xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64.rpm" \
    "xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64.rpm" "0"

qvm-kill test-hvm-emu 2>/dev/null || true
echo "=== ALL 4 ARMS COMPLETED CLEANLY ($(date -u +%FT%TZ)) ==="
