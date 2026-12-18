#!/bin/bash
set -u
U=usb-qube
DEV=dom0:00_08.1-00_00.3
W=<lab>
mkdir -p "$W/usb"
OUT=$W/usb/usb-check-$(date -u +%Y%m%dT%H%M%SZ).log
exec > >(tee -a "$OUT") 2>&1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
rpm -q xen-hypervisor qubes-core-dom0 qubes-usb-proxy-dom0 qubes-core-admin-client
[ "$(readlink -f /sys/bus/pci/devices/0000:08:00.3)" = /sys/devices/pci0000:00/0000:00:08.1/0000:08:00.3 ] || { echo "08:00.3 path changed, stop"; exit 1; }
echo "== dom0 before"; lsusb; lsusb -t; cat /sys/bus/pci/devices/0000:08:00.3/reset_method
qvm-check -q "$U" 2>/dev/null || qvm-create -t fedora-44-xfce -l red "$U"
qvm-prefs "$U" virt_mode hvm
qvm-prefs "$U" vcpus 2
qvm-prefs "$U" memory 600
qvm-prefs "$U" maxmem 0
qvm-prefs "$U" netvm ''
qvm-pci assign --required -o no-strict-reset=True "$U" "$DEV"
echo "$(date -u +%FT%TZ) <lane> created $U (hvm, 2 vCPUs, 600 MiB) with xHCI 08:00.3 ($DEV, no-strict-reset) assigned" >> <host-change-log>
qvm-start "$U"; echo "qvm-start rc=$?"
qvm-run -p "$U" true
echo "== in the USB qube"
qvm-run -p -u root "$U" 'uname -r; lspci -nnk | grep -i -A3 usb; lsusb; lsusb -t; grep -i -E "xhci" /proc/interrupts; dmesg | grep -i -E "xhci|hub|usb [0-9]" | head -40; rpm -q qubes-usb-proxy; ls /etc/udev/rules.d /usr/lib/udev/rules.d 2>/dev/null | grep -i qubes'
echo "== dom0 view while assigned"
xl dmesg -c > /dev/null; xl debug-key Q; sleep 1; xl dmesg | grep -E '0000:08:00.3' | head -5
qvm-usb list; echo "qvm-usb list rc=$?"
lsusb -t
echo "== teardown"
qvm-shutdown --wait "$U"
qvm-pci unassign "$U" "$DEV"
qvm-remove -f "$U"
sleep 3
lspci -k -s 08:00.3 | grep driver
if [ "$(basename "$(readlink -f /sys/bus/pci/devices/0000:08:00.3/driver)")" != xhci_hcd ]; then
    xl pci-assignable-remove 0000:08:00.3; echo 0000:08:00.3 > /sys/bus/pci/drivers/xhci_hcd/bind; echo "rebind rc=$?"; sleep 3
fi
lspci -k -s 08:00.3 | grep driver
echo "== dom0 after"; lsusb; lsusb -t
echo "$(date -u +%FT%TZ) <lane> removed $U; 08:00.3 driver now $(basename "$(readlink -f /sys/bus/pci/devices/0000:08:00.3/driver)")" >> <host-change-log>
echo USB_CHECK_DONE
