#!/bin/bash
exec 2>&1
echo "=== EXP-U51 33-usb-flow $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
T=e2e-exp-u51-usbtarget
echo "### safety: target has no PCI assignment"; qvm-device pci list $T; qvm-prefs $T virt_mode
qvm-prefs $T qrexec_timeout 600; qvm-prefs $T memory 600; qvm-prefs $T maxmem 0
echo "### page: qvm-usb"; qvm-usb
DEV=$(qvm-usb | awk '/46f4:0001|HARDDRIVE/ {print $1; exit}'); echo "device: $DEV"
qvm-start $T 2>&1 | tail -1
echo "### page: qvm-usb attach $T $DEV"; qvm-usb attach $T $DEV; echo "rc=$?"
echo "### page: qvm-usb"; qvm-usb
echo "### in the target"; timeout 300 qvm-run -p --no-gui $T 'lsusb | grep -i -E "46f4|harddrive"; lsblk -o NAME,SIZE,TRAN | grep -i usb' 2>&1
echo "### is the stick still offered as a block device by sys-usb?"; qvm-block | grep -i -E "sys-usb" || echo "(no sys-usb block devices listed)"
echo "### page: qvm-usb detach $T $DEV"; qvm-usb detach $T $DEV; echo "rc=$?"; qvm-usb
timeout 300 qvm-run -p --no-gui $T 'lsusb | grep -c -i 46f4' 2>&1
qvm-shutdown --wait $T

