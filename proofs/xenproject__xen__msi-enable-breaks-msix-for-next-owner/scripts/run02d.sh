#!/bin/bash
# run02d.sh <tag>: after an 02 attack, dom0 takes the xHCI as its next owner; does it still get interrupts?
set -u
TAG=${1:?tag}
L=<lab>; D0=$L/d0; OUT=$L/logs/run02d-$TAG.log
DEV=0000:00:11.0
exec > >(tee -a "$OUT") 2>&1
qmp() { python3 $L/qmp_cmd.py "$1"; }
tablets() { timeout 60 $D0 "dmesg | grep -c -E 'usb [0-9]+-[0-9]+: Product: QEMU USB Tablet'" < /dev/null; }
echo "=== run 02d ($TAG): dom0 as the next owner of the xHCI after the MSI enable in its previous owner ==="
echo "L0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
timeout 120 $D0 'echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; xl dmesg | grep -m1 "Xen version"; sha256sum /boot/xen-4.19.6.gz; xl dmesg | grep -E "MSI-X already in use" | tail -n 2' < /dev/null
echo "=== 1. dom0 takes the device and binds xhci_hcd ==="
timeout 180 $D0 "xl pci-assignable-remove $DEV; echo assignable_remove_rc=\$?; modprobe xhci_pci; echo $DEV > /sys/bus/pci/drivers/xhci_hcd/bind; echo bind_rc=\$?; sleep 5; lspci -k -s 00:11.0 | grep -E 'driver'; dmesg | grep -E 'xhci_hcd 0000:00:11.0' | tail -n 8; grep -E 'xhci' /proc/interrupts" < /dev/null
timeout 120 $D0 'xl dmesg -c >/dev/null; xl debug-key M; sleep 2; xl dmesg | grep -E "0000:00:11.0"' < /dev/null
echo "=== 2. plug a USB tablet into the xHCI (L0 QMP) ==="
N0=$(tablets)
qmp '{"execute":"device_add","arguments":{"driver":"usb-tablet","bus":"ptxhci.0","id":"tab02d"}}'
sleep 12
N1=$(tablets)
timeout 60 $D0 "grep -E 'xhci' /proc/interrupts; dmesg | grep -E 'usb [0-9]+-[0-9]+|xhci_hcd 0000:00:11.0' | tail -n 6" < /dev/null
echo "TABLET_SEEN_BY_DOM0=$([ "${N1:-0}" -gt "${N0:-0}" ] && echo yes || echo no)"
qmp '{"execute":"device_del","arguments":{"id":"tab02d"}}'
echo "RUN02D_DONE $(date -u +%FT%TZ)"
