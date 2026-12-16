#!/bin/bash
set -euo pipefail
echo "WORKING: LAB-RUN - lab-hvm-regressions"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) note='nested lab, KSM on at L0'"
rpm -q xen-hypervisor kernel-qubes-vm qubes-core-dom0 qubes-usb-proxy-dom0 qubes-audio-daemon

cleanup_restore() {
    echo "--- Cleanup & restore stock 6.6.44 RPMs in lab ---"
    qvm-kill test-hvm-pv 2>/dev/null || true
    qvm-kill test-hvm-emu 2>/dev/null || true
    qvm-kill sys-usb 2>/dev/null || true
    qvm-kill sys-net 2>/dev/null || true
    if qvm-check -q --running test-net 2>/dev/null; then
        timeout 20 qvm-run -p -u root test-net "/tmp/usb_gadget.sh teardown" < /dev/null 2>/dev/null || true
    fi
    rpm -Uvh --oldpackage --replacepkgs \
        /root/lab/rpms/xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64.rpm \
        /root/lab/rpms/xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64.rpm
    rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
    rpm -V xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full && echo "lab_rpm_V_clean=1"
}
trap cleanup_restore EXIT

echo "=== STEP 1: Install rebuilt 6.6.164 stubdomain packages (std + full) ==="
qvm-kill test-hvm-pv 2>/dev/null || true
qvm-kill test-hvm-emu 2>/dev/null || true
qvm-kill sys-usb 2>/dev/null || true
qvm-kill sys-net 2>/dev/null || true
sleep 2

rpm -Uvh --oldpackage --force \
    /root/lab/rpms/xen-hvm-stubdom-linux-4.3.4-1.labk66164.fc41.x86_64.rpm \
    /root/lab/rpms/xen-hvm-stubdom-linux-full-4.3.4-1.labk66164.fc41.x86_64.rpm
rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full
sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-kernel /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel \
          /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs /usr/libexec/xen/boot/qemu-stubdom-linux-full-rootfs

qvm-check -q --running test-net || qvm-start test-net

echo "=== STEP 2: Stage audio_rx.py and usb_gadget.sh in test-net ==="
qvm-run -p -u root test-net 'cat > /tmp/audio_rx.py && chmod +x /tmp/audio_rx.py' < /root/lab/audio_rx.py
qvm-run -p -u root test-net 'cat > /tmp/usb_gadget.sh && chmod +x /tmp/usb_gadget.sh' < /root/lab/usb_gadget.sh
timeout 40 qvm-run -p -u root test-net '/tmp/usb_gadget.sh setup' < /dev/null

USB_DEVID=""
for _ in $(seq 1 15); do
    USB_DEVID=$(qvm-usb ls test-net | awk '/^test-net:/ {print $1; exit}')
    [ -n "$USB_DEVID" ] && break
    sleep 1
done
echo "qvm_usb_ls_output:"
qvm-usb ls test-net
if [ -z "$USB_DEVID" ]; then
    echo "ERROR: 1d6b:0104 USB gadget did not appear in qvm-usb ls" >&2
    exit 1
fi
echo "detected_usb_devid=$USB_DEVID"

echo "=== STEP 3: Configure and boot test-hvm-pv (PV drivers + ich6 audio + stubdom-qrexec full stubdom) ==="
qvm-prefs test-hvm-pv audiovm test-net
qvm-features test-hvm-pv audio-model ich6
qvm-features test-hvm-pv stubdom-qrexec 1
rm -f /var/log/xen/console/guest-test-hvm-pv-dm.log
qvm-start test-hvm-pv

xl list | grep -E "Name|test"
DM_ID=$(xl domid test-hvm-pv-dm)
GD_ID=$(xl domid test-hvm-pv)
NET_ID=$(xl domid test-net)
GW_IP=$(qvm-prefs test-hvm-pv visible_gateway)
echo "dm_id=$DM_ID gd_id=$GD_ID net_id=$NET_ID gw_ip=$GW_IP"

echo "--- Stubdomain full console boot lines ---"
grep -a -E "Linux version|Command line|xen_netfront|pulseaudio|vchan|qrexec|vhci_hcd|Oops|BUG|panic" /var/log/xen/console/guest-test-hvm-pv-dm.log | head -n 40 || true

echo "=== STEP 4: PV-HVM Network Check ==="
xl network-list test-hvm-pv
xl network-list test-hvm-pv-dm || true
timeout 30 qvm-run -p -u root test-hvm-pv "uname -r; ip -4 addr show eth0; ping -c 2 -W 3 $GW_IP" < /dev/null

echo "=== STEP 5: Audio Passthrough Check (Guest ich6 ALSA -> QEMU -> Stubdom PulseAudio module-vchan-sink -> Xen vchan 4713/4714 -> audiovm) ==="
qvm-run -p -u root test-hvm-pv 'cat > /tmp/gen_tone.py && chmod +x /tmp/gen_tone.py' < /root/lab/gen_tone.py
timeout 45 qvm-run -p -u root test-net "python3 /tmp/audio_rx.py $DM_ID 6.5 > /tmp/audio_rx.log 2>&1" < /dev/null &
RX_PID=$!
sleep 1
timeout 30 qvm-run -p -u root test-hvm-pv "python3 /tmp/gen_tone.py" < /dev/null
wait "$RX_PID"
timeout 15 qvm-run -p -u root test-net "cat /tmp/audio_rx.log" < /dev/null

echo "=== STEP 6: USB Passthrough Check (qvm-usb attach -> qubes.USBAttach -> stubdom usb-import + vhci_hcd -> mdev qusb.sh -> QEMU QMP xhci.0 -> Guest) ==="
qvm-usb attach test-hvm-pv "$USB_DEVID"
qvm-usb ls test-net
timeout 30 qvm-run -p -u root test-hvm-pv '
set -e
lsusb
DEV=""
for _ in $(seq 1 15); do
    for b in /dev/disk/by-id/*LABMSD0001*; do
        if [ -e "$b" ]; then DEV="$b"; break 2; fi
    done
    sleep 1
done
if [ -z "$DEV" ]; then
    echo "ERROR: LABMSD0001 block device not found in guest" >&2
    ls -la /dev/disk/by-id/ /dev/sd* 2>&1 || true
    exit 1
fi
echo "guest_usb_block_dev=$DEV -> $(readlink -f "$DEV")"
PAYLOAD=$(dd if="$DEV" bs=1 count=26 status=none)
echo "guest_usb_payload=$PAYLOAD"
[ "$PAYLOAD" = "LAB-RUN-USB-PASSTHROUGH-OK" ]
' < /dev/null

echo "--- Stubdomain console USB/audio lines ---"
grep -a -E "vhci_hcd|usb|qusb|device_add|vchan|sink|Oops|BUG|WARNING" /var/log/xen/console/guest-test-hvm-pv-dm.log | tail -n 35 || true

qvm-usb detach test-hvm-pv "$USB_DEVID"
qvm-usb ls test-net
timeout 20 qvm-run -p -u root test-net "/tmp/usb_gadget.sh teardown" < /dev/null
qvm-shutdown --wait --timeout 60 test-hvm-pv || qvm-kill test-hvm-pv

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

echo "=== ALL LAB HVM REGRESSION CHECKS PASSED ($(date -u +%FT%TZ)) ==="
