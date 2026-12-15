#!/bin/bash
# run02e.sh <tag>: after 02d, give the xHCI back to pciback and start sys-usb; is MSI-X usable again?
set -u
TAG=${1:?tag}
L=<lab>; D0=$L/d0; OUT=$L/logs/run02e-$TAG.log
DEV=0000:00:11.0
exec > >(tee -a "$OUT") 2>&1
qmp() { python3 $L/qmp_cmd.py "$1"; }
echo "=== run 02e ($TAG): back to pciback after the previous owner's MSI enable, then sys-usb starts with the xHCI ==="
echo "L0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
echo "=== dom0 kernel messages about MSI-X preparation and release so far ==="
timeout 60 $D0 "echo dom0_boot_id=\$(cat /proc/sys/kernel/random/boot_id); uname -r; dmesg | grep -i -E 'MSI-X (release|preparation)|pciback.*00:11.0' | tail -n 12" < /dev/null
echo "=== 1. dom0 unbinds xhci_hcd and hands the device to pciback again ==="
timeout 180 $D0 "echo $DEV > /sys/bus/pci/drivers/xhci_hcd/unbind; echo unbind_rc=\$?; xl pci-assignable-add $DEV; echo assignable_add_rc=\$?; sleep 2; lspci -k -s 00:11.0 | grep -E 'driver'; dmesg | grep -i -E 'MSI-X (release|preparation)' | tail -n 4" < /dev/null
echo "=== 2. sys-usb starts with the xHCI ==="
timeout 400 $D0 "qvm-start sys-usb; echo start_rc=\$?; xl list | grep -E 'sys-usb'" < /dev/null
sleep 20
N0=$(timeout 60 $D0 "qvm-run --pass-io -u root sys-usb 'dmesg | grep -c \"Product: QEMU USB Tablet\"'" < /dev/null | tr -d '\r\n')
qmp '{"execute":"device_add","arguments":{"driver":"usb-tablet","bus":"ptxhci.0","id":"tab02e"}}'
sleep 15
N1=$(timeout 60 $D0 "qvm-run --pass-io -u root sys-usb 'dmesg | grep -c \"Product: QEMU USB Tablet\"'" < /dev/null | tr -d '\r\n')
timeout 60 $D0 "qvm-run --pass-io -u root sys-usb 'grep -i xhci /proc/interrupts; lsusb'" < /dev/null
timeout 60 $D0 'grep -a -i -E "msi" /var/log/xen/console/guest-sys-usb-dm.log | tail -n 6' < /dev/null
echo "TABLET_SEEN_BY_SYS_USB=$([ "${N1:-0}" -gt "${N0:-0}" ] && echo yes || echo no)"
qmp '{"execute":"device_del","arguments":{"id":"tab02e"}}'
echo "RUN02E_DONE $(date -u +%FT%TZ)"
