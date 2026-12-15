#!/bin/bash
set -euo pipefail
echo "WORKING: EXP-U31 - perf3bm-baremetal-confirmation"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) note='bare-metal perf3bm, KSM off'"
rpm -q xen-hypervisor kernel-qubes-vm qubes-core-dom0 qubes-usb-proxy-dom0 qubes-audio-daemon xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full

BASE=/root/e2e/EXP-U31
NET=e2e-exp-u31-net
EMU=e2e-exp-u31-emu
HVM=e2e-exp-u31-hvm
SYSHVM=e2e-exp-u31-syshvm

full_cleanup() {
    echo "=== Post-run cleanup on perf3bm ==="
    for q in "$EMU" "$HVM" "$SYSHVM"; do
        qvm-kill "$q" 2>/dev/null || true
    done
    if qvm-check -q --running "$NET" 2>/dev/null; then
        timeout 15 qvm-run -p -u root "$NET" "/tmp/usb_gadget.sh teardown" < /dev/null 2>/dev/null || true
        qvm-kill "$NET" 2>/dev/null || true
    fi
    sleep 1
    for q in "$EMU" "$HVM" "$SYSHVM" "$NET"; do
        qvm-remove --force "$q" 2>/dev/null || true
    done
    rm -rf /var/lib/qubes/vm-kernels/u31guest
    echo "$(date -u +%FT%TZ) EXP-U31 END: throwaway qubes e2e-exp-u31-* and u31guest removed; $(rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full | tr '\n' ' ')rpm-V=$(rpm -V xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full | wc -l)" >> /root/e2e/SWAP.log
    rpm -V xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full && echo "perf3bm_final_rpm_V_clean=1"
}
trap full_cleanup EXIT

echo "=== PRE-LOCK SETUP: Install u31guest vm-kernel and create throwaway qubes ==="
mkdir -p /var/lib/qubes/vm-kernels/u31guest
cp -f "$BASE/vm-kernel/vmlinuz" "$BASE/vm-kernel/initramfs" "$BASE/vm-kernel/modules.img" /var/lib/qubes/vm-kernels/u31guest/
chown -R root:qubes /var/lib/qubes/vm-kernels/u31guest

for q in "$EMU" "$HVM" "$SYSHVM" "$NET"; do
    qvm-kill "$q" 2>/dev/null || true
    qvm-remove --force "$q" 2>/dev/null || true
done

qvm-create --class AppVM --template fedora-44-xfce --label red \
    --property virt_mode=pvh --property provides_network=True --property netvm= \
    --property memory=800 --property maxmem=0 --property vcpus=2 "$NET"

qvm-create --class StandaloneVM --label red \
    --property virt_mode=hvm --property netvm="$NET" \
    --property kernel=u31guest --property kernelopts="console=ttyS0" \
    --property memory=512 --property maxmem=0 --property vcpus=1 "$EMU"
qvm-features "$EMU" qrexec ''
qvm-features "$EMU" gui ''
qvm-features "$EMU" video-model none

qvm-create --class AppVM --template fedora-44-xfce --label red \
    --property virt_mode=hvm --property netvm="$NET" --property audiovm="$NET" \
    --property memory=1000 --property maxmem=0 --property vcpus=2 "$HVM"
qvm-features "$HVM" audio-model ich6
qvm-features "$HVM" stubdom-qrexec 1

qvm-create --class AppVM --template fedora-44-xfce --label red \
    --property virt_mode=hvm --property provides_network=True --property netvm= \
    --property memory=800 --property maxmem=0 --property vcpus=2 "$SYSHVM"

qvm-start "$NET"
qvm-run -p -u root "$NET" 'cat > /tmp/net_tester.py && chmod +x /tmp/net_tester.py' < "$BASE/net_tester.py"
qvm-run -p -u root "$NET" 'cat > /tmp/audio_rx.py && chmod +x /tmp/audio_rx.py' < "$BASE/audio_rx.py"
qvm-run -p -u root "$NET" 'cat > /tmp/usb_gadget.sh && chmod +x /tmp/usb_gadget.sh' < "$BASE/usb_gadget.sh"
timeout 30 qvm-run -p -u root "$NET" '/tmp/usb_gadget.sh setup' < /dev/null

USB_DEVID=""
for _ in $(seq 1 15); do
    USB_DEVID=$(qvm-usb ls "$NET" | awk '/^e2e-exp-u31-net:/ {print $1; exit}')
    [ -n "$USB_DEVID" ] && break
    sleep 1
done
echo "perf3bm_usb_devid=$USB_DEVID"
[ -n "$USB_DEVID" ]

EMU_IP=$(qvm-prefs "$EMU" ip)
EMU_MAC=$(qvm-prefs "$EMU" mac)
HVM_GW=$(qvm-prefs "$HVM" visible_gateway)
echo "emu_ip=$EMU_IP emu_mac=$EMU_MAC hvm_gw=$HVM_GW"

echo "=== ACQUIRING /root/e2e/LOCK FOR PACKAGE SWAP & BARE-METAL VERIFICATION ==="
(
    flock -w 900 9 || { echo "ERROR: failed to acquire /root/e2e/LOCK"; exit 1; }
    echo "$(date -u +%FT%TZ) EXP-U31 START: throwaway qubes e2e-exp-u31-*, xen-hvm-stubdom-linux{,-full} 4.3.4-1.fc41 -> 4.3.4-1.u31k66164.fc41" >> /root/e2e/SWAP.log

    restore_stock_locked() {
        echo "--- Restoring stock xen-hvm-stubdom-linux{,-full}-4.3.4-1.fc41 under /root/e2e/LOCK ---"
        for q in "$EMU" "$HVM" "$SYSHVM"; do
            qvm-kill "$q" 2>/dev/null || true
        done
        rpm -Uvh --oldpackage --replacepkgs \
            "$BASE/rpms/xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64.rpm" \
            "$BASE/rpms/xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64.rpm"
        rpm -V xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
        echo "perf3bm_locked_rpm_V_clean=1"
        echo "$(date -u +%FT%TZ) EXP-U31 SWAP END restored $(rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full | tr '\n' ' '); rpm-V=clean" >> /root/e2e/SWAP.log
    }
    trap restore_stock_locked EXIT

    wait_emu_ack() {
        local log="/var/log/xen/console/guest-${EMU}-dm.log"
        local el=0
        while [ "$el" -lt 90 ]; do
            if [ -f "$log" ] && grep -q "udhcpd: sending ACK" "$log"; then
                echo "emu_dhcp_ack_at=${el}s"
                return 0
            fi
            sleep 1
            el=$((el + 1))
        done
        echo "ERROR: emu dhcp ack timeout" >&2
        return 1
    }

    echo "=== BARE-METAL ARM 1: Stock 6.6.44 Topology & CVE-2026-99805 Baseline ==="
    rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
    sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-kernel /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel
    rm -f "/var/log/xen/console/guest-${EMU}-dm.log"
    qvm-start "$EMU"
    wait_emu_ack
    DM_ID=$(xl domid "${EMU}-dm")
    GD_ID=$(xl domid "$EMU")
    xl list | grep -E "Name|e2e-exp-u31"
    xl network-list "${EMU}-dm"
    xenstore-ls -fp "/local/domain/${DM_ID}/device/vif"
    timeout 20 qvm-run -p -u root "$NET" "ping -c 2 -W 3 $EMU_IP" < /dev/null
    OB=$(grep -c "udhcpd: sending OFFER" "/var/log/xen/console/guest-${EMU}-dm.log" || true)
    timeout 30 qvm-run -p -u root "$NET" "python3 /tmp/net_tester.py vif${DM_ID}.0 $EMU_MAC" < /dev/null
    sleep 1
    OA=$(grep -c "udhcpd: sending OFFER" "/var/log/xen/console/guest-${EMU}-dm.log" || true)
    echo "stock_offers_delta=$((OA - OB)) (before=$OB after=$OA)"
    grep -a -E "Linux version|Command line|xen_netfront|br0:|udhcpd:" "/var/log/xen/console/guest-${EMU}-dm.log" | head -n 25
    qvm-kill "$EMU"
    sleep 1

    echo "=== BARE-METAL ARM 2: Swap to Rebuilt 6.6.164 (std + full) ==="
    echo "$(date -u +%FT%TZ) EXP-U31 SWAP 4.3.4-1.u31k66164.fc41" >> /root/e2e/SWAP.log
    rpm -Uvh --oldpackage --force \
        "$BASE/rpms/xen-hvm-stubdom-linux-4.3.4-1.u31k66164.fc41.x86_64.rpm" \
        "$BASE/rpms/xen-hvm-stubdom-linux-full-4.3.4-1.u31k66164.fc41.x86_64.rpm"
    rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
    sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-kernel /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel

    echo "--- 2A: Non-PV HVM Topology, Ping & CVE-2026-99805 Fix on Rebuilt 6.6.164 ---"
    rm -f "/var/log/xen/console/guest-${EMU}-dm.log"
    qvm-start "$EMU"
    wait_emu_ack
    DM_ID=$(xl domid "${EMU}-dm")
    xl list | grep -E "Name|e2e-exp-u31"
    xl network-list "${EMU}-dm"
    xenstore-ls -fp "/local/domain/${DM_ID}/device/vif"
    timeout 20 qvm-run -p -u root "$NET" "ping -c 2 -W 3 $EMU_IP" < /dev/null
    OB=$(grep -c "udhcpd: sending OFFER" "/var/log/xen/console/guest-${EMU}-dm.log" || true)
    timeout 30 qvm-run -p -u root "$NET" "python3 /tmp/net_tester.py vif${DM_ID}.0 $EMU_MAC" < /dev/null
    sleep 1
    OA=$(grep -c "udhcpd: sending OFFER" "/var/log/xen/console/guest-${EMU}-dm.log" || true)
    echo "k66164_offers_delta=$((OA - OB)) (before=$OB after=$OA)"
    grep -a -E "Linux version|Command line|xen_netfront|br0:|udhcpd:" "/var/log/xen/console/guest-${EMU}-dm.log" | head -n 25
    qvm-kill "$EMU"
    sleep 1

    echo "--- 2B: PV-HVM Boot, Network, Audio vchan & USB Passthrough on Rebuilt 6.6.164 ---"
    rm -f "/var/log/xen/console/guest-${HVM}-dm.log"
    qvm-start "$HVM"
    DM_HVM=$(xl domid "${HVM}-dm")
    xl list | grep -E "Name|e2e-exp-u31"
    xl network-list "$HVM"
    xl network-list "${HVM}-dm" || true
    grep -a -E "Linux version|Command line|vhci_hcd|pulseaudio|vchan|qrexec|Oops|BUG" "/var/log/xen/console/guest-${HVM}-dm.log" | head -n 30 || true
    timeout 25 qvm-run -p -u root "$HVM" "uname -r; ip -4 addr show eth0; ping -c 2 -W 3 $HVM_GW" < /dev/null

    qvm-run -p -u root "$HVM" 'cat > /tmp/gen_tone.py && chmod +x /tmp/gen_tone.py' < "$BASE/gen_tone.py"
    timeout 45 qvm-run -p -u root "$NET" "python3 /tmp/audio_rx.py $DM_HVM 6.5 > /tmp/audio_rx_bm.log 2>&1" < /dev/null &
    ARX=$!
    sleep 1
    timeout 30 qvm-run -p -u root "$HVM" "python3 /tmp/gen_tone.py" < /dev/null
    wait "$ARX"
    timeout 15 qvm-run -p -u root "$NET" "cat /tmp/audio_rx_bm.log" < /dev/null

    qvm-usb attach "$HVM" "$USB_DEVID"
    qvm-usb ls "$NET"
    timeout 25 qvm-run -p -u root "$HVM" '
    set -e
    lsusb
    DEV=""
    for _ in $(seq 1 15); do
        for b in /dev/disk/by-id/*U31MSD0001*; do
            if [ -e "$b" ]; then DEV="$b"; break 2; fi
        done
        sleep 1
    done
    [ -n "$DEV" ]
    PAYLOAD=$(dd if="$DEV" bs=1 count=26 status=none)
    echo "bm_guest_usb_payload=$PAYLOAD"
    [ "$PAYLOAD" = "EXP-U31-USB-PASSTHROUGH-OK" ]
    ' < /dev/null
    qvm-usb detach "$HVM" "$USB_DEVID"
    qvm-kill "$HVM"

    echo "--- 2C: HVM provides_network=True Service Qube Start Regression on Rebuilt 6.6.164 ---"
    rm -f "/var/log/xen/console/guest-${SYSHVM}-dm.log"
    qvm-start "$SYSHVM"
    xl list | grep -E "Name|${SYSHVM}"
    timeout 25 qvm-run -p -u root "$SYSHVM" "hostname; uname -r; id" < /dev/null
    grep -a -E "Linux version|Command line|xen_netfront|Oops|BUG" "/var/log/xen/console/guest-${SYSHVM}-dm.log" | head -n 15 || true
    qvm-kill "$SYSHVM"
) 9>/root/e2e/LOCK

echo "=== ALL PERF3BM BARE-METAL CHECKS PASSED ($(date -u +%FT%TZ)) ==="
