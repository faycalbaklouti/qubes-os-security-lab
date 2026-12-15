#!/bin/bash
set -euo pipefail
echo "WORKING: EXP-U31 - u31-hvm-regressions"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) note='nested lab u31 on aws3, KSM on at L0'"
rpm -q xen-hypervisor kernel-qubes-vm qubes-core-dom0 qubes-usb-proxy-dom0 qubes-audio-daemon

cleanup_restore() {
    echo "--- Cleanup & restore stock 6.6.44 RPMs in u31 ---"
    qvm-kill e2e-exp-u31-hvm 2>/dev/null || true
    qvm-kill e2e-exp-u31-emu 2>/dev/null || true
    qvm-kill sys-usb 2>/dev/null || true
    qvm-kill sys-net 2>/dev/null || true
    if qvm-check -q --running e2e-exp-u31-net 2>/dev/null; then
        timeout 20 qvm-run -p -u root e2e-exp-u31-net "/tmp/usb_gadget.sh teardown" < /dev/null 2>/dev/null || true
    fi
    rpm -Uvh --oldpackage --replacepkgs \
        /root/u31/rpms/xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64.rpm \
        /root/u31/rpms/xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64.rpm
    rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
    rpm -V xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full && echo "u31_rpm_V_clean=1"
}
trap cleanup_restore EXIT

echo "=== STEP 1: Install rebuilt 6.6.164 stubdomain packages (std + full) ==="
qvm-kill e2e-exp-u31-hvm 2>/dev/null || true
qvm-kill e2e-exp-u31-emu 2>/dev/null || true
qvm-kill sys-usb 2>/dev/null || true
qvm-kill sys-net 2>/dev/null || true
sleep 2

rpm -Uvh --oldpackage --force \
    /root/u31/rpms/xen-hvm-stubdom-linux-4.3.4-1.u31k66164.fc41.x86_64.rpm \
    /root/u31/rpms/xen-hvm-stubdom-linux-full-4.3.4-1.u31k66164.fc41.x86_64.rpm
rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-kernel /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel \
          /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs /usr/libexec/xen/boot/qemu-stubdom-linux-full-rootfs

qvm-check -q --running e2e-exp-u31-net || qvm-start e2e-exp-u31-net

echo "=== STEP 2: Stage audio_rx.py and usb_gadget.sh in e2e-exp-u31-net ==="
qvm-run -p -u root e2e-exp-u31-net 'cat > /tmp/audio_rx.py && chmod +x /tmp/audio_rx.py' < /root/u31/audio_rx.py
qvm-run -p -u root e2e-exp-u31-net 'cat > /tmp/usb_gadget.sh && chmod +x /tmp/usb_gadget.sh' < /root/u31/usb_gadget.sh
timeout 40 qvm-run -p -u root e2e-exp-u31-net '/tmp/usb_gadget.sh setup' < /dev/null

USB_DEVID=""
for _ in $(seq 1 15); do
    USB_DEVID=$(qvm-usb ls e2e-exp-u31-net | awk '/^e2e-exp-u31-net:/ {print $1; exit}')
    [ -n "$USB_DEVID" ] && break
    sleep 1
done
echo "qvm_usb_ls_output:"
qvm-usb ls e2e-exp-u31-net
if [ -z "$USB_DEVID" ]; then
    echo "ERROR: 1d6b:0104 USB gadget did not appear in qvm-usb ls" >&2
    exit 1
fi
echo "detected_usb_devid=$USB_DEVID"

echo "=== STEP 3: Configure and boot e2e-exp-u31-hvm (PV drivers + ich6 audio + stubdom-qrexec full stubdom) ==="
qvm-prefs e2e-exp-u31-hvm audiovm e2e-exp-u31-net
qvm-features e2e-exp-u31-hvm audio-model ich6
qvm-features e2e-exp-u31-hvm stubdom-qrexec 1
rm -f /var/log/xen/console/guest-e2e-exp-u31-hvm-dm.log
qvm-start e2e-exp-u31-hvm

xl list | grep -E "Name|e2e-exp-u31"
DM_ID=$(xl domid e2e-exp-u31-hvm-dm)
GD_ID=$(xl domid e2e-exp-u31-hvm)
NET_ID=$(xl domid e2e-exp-u31-net)
GW_IP=$(qvm-prefs e2e-exp-u31-hvm visible_gateway)
echo "dm_id=$DM_ID gd_id=$GD_ID net_id=$NET_ID gw_ip=$GW_IP"

echo "--- Stubdomain full console boot lines ---"
grep -a -E "Linux version|Command line|xen_netfront|pulseaudio|vchan|qrexec|vhci_hcd|Oops|BUG|panic" /var/log/xen/console/guest-e2e-exp-u31-hvm-dm.log | head -n 40 || true

echo "=== STEP 4: PV-HVM Network Check ==="
xl network-list e2e-exp-u31-hvm
xl network-list e2e-exp-u31-hvm-dm || true
timeout 30 qvm-run -p -u root e2e-exp-u31-hvm "uname -r; ip -4 addr show eth0; ping -c 2 -W 3 $GW_IP" < /dev/null

echo "=== STEP 5: Audio Passthrough Check (Guest ich6 ALSA -> QEMU -> Stubdom PulseAudio module-vchan-sink -> Xen vchan 4713/4714 -> audiovm) ==="
qvm-run -p -u root e2e-exp-u31-hvm 'cat > /tmp/gen_tone.py && chmod +x /tmp/gen_tone.py' < /root/u31/gen_tone.py
timeout 45 qvm-run -p -u root e2e-exp-u31-net "python3 /tmp/audio_rx.py $DM_ID 6.5 > /tmp/audio_rx.log 2>&1" < /dev/null &
RX_PID=$!
sleep 1
timeout 30 qvm-run -p -u root e2e-exp-u31-hvm "python3 /tmp/gen_tone.py" < /dev/null
wait "$RX_PID"
timeout 15 qvm-run -p -u root e2e-exp-u31-net "cat /tmp/audio_rx.log" < /dev/null

echo "=== STEP 6: USB Passthrough Check (qvm-usb attach -> qubes.USBAttach -> stubdom usb-import + vhci_hcd -> mdev qusb.sh -> QEMU QMP xhci.0 -> Guest) ==="
qvm-usb attach e2e-exp-u31-hvm "$USB_DEVID"
qvm-usb ls e2e-exp-u31-net
timeout 30 qvm-run -p -u root e2e-exp-u31-hvm '
set -e
lsusb
DEV=""
for _ in $(seq 1 15); do
    for b in /dev/disk/by-id/*U31MSD0001*; do
        if [ -e "$b" ]; then DEV="$b"; break 2; fi
    done
    sleep 1
done
if [ -z "$DEV" ]; then
    echo "ERROR: U31MSD0001 block device not found in guest" >&2
    ls -la /dev/disk/by-id/ /dev/sd* 2>&1 || true
    exit 1
fi
echo "guest_usb_block_dev=$DEV -> $(readlink -f "$DEV")"
PAYLOAD=$(dd if="$DEV" bs=1 count=26 status=none)
echo "guest_usb_payload=$PAYLOAD"
[ "$PAYLOAD" = "EXP-U31-USB-PASSTHROUGH-OK" ]
' < /dev/null

echo "--- Stubdomain console USB/audio lines ---"
grep -a -E "vhci_hcd|usb|qusb|device_add|vchan|sink|Oops|BUG|WARNING" /var/log/xen/console/guest-e2e-exp-u31-hvm-dm.log | tail -n 35 || true

qvm-usb detach e2e-exp-u31-hvm "$USB_DEVID"
qvm-usb ls e2e-exp-u31-net
timeout 20 qvm-run -p -u root e2e-exp-u31-net "/tmp/usb_gadget.sh teardown" < /dev/null
qvm-shutdown --wait --timeout 60 e2e-exp-u31-hvm || qvm-kill e2e-exp-u31-hvm

echo "=== STEP 7: Default HVM System Qubes (sys-net and sys-usb) Start Regression under rebuilt 6.6.164 ==="
for SQ in sys-net sys-usb; do
    echo "--- Starting $SQ (virt_mode=$(qvm-prefs "$SQ" virt_mode)) ---"
    rm -f "/var/log/xen/console/guest-${SQ}-dm.log"
    qvm-start "$SQ"
    xl list | grep -E "Name|${SQ}"
    timeout 30 qvm-run -p -u root "$SQ" "hostname; uname -r; id" < /dev/null
    grep -a -E "Linux version|Command line|xen_netfront|Oops|BUG|panic" "/var/log/xen/console/guest-${SQ}-dm.log" | head -n 15 || true
    qvm-shutdown --wait --timeout 60 "$SQ" || qvm-kill "$SQ"
done

echo "=== ALL U31 HVM REGRESSION CHECKS PASSED ($(date -u +%FT%TZ)) ==="
