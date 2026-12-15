#!/bin/bash
exec 2>&1
echo "=== EXP-U51 37-usb-flow $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

set -u
T=e2e-exp-u51-usbtarget
timeout 600 qvm-run -p --no-gui -u root sys-usb 'printf "%s\n" "SUBSYSTEM==\"usb\", ATTR{idVendor}==\"46f4\", ATTR{idProduct}==\"0001\", ENV{ID_VENDOR}=\"u51-lab-stick\"" > /etc/udev/rules.d/98-u51-lab.rules; udevadm control --reload; udevadm trigger --subsystem-match=usb --action=change; sleep 3' 2>&1
echo "### page: qvm-usb"; qvm-usb
DEV=$(qvm-usb | awk '/U51STICK/ {print $1; exit}'); echo "device: $DEV"
echo "### safety: target PCI assignments (must be empty)"; qvm-device pci list $T
qvm-start $T 2>&1 | tail -1
echo "### page: qvm-usb attach $T $DEV"; qvm-usb attach $T $DEV; echo "rc=$?"
echo "### page: qvm-usb"; qvm-usb
echo "### in the target"; timeout 600 qvm-run -p --no-gui $T 'lsusb | grep -i 46f4; lsblk -o NAME,SIZE,TRAN | grep -i usb' 2>&1
echo "### page: qvm-usb detach $T $DEV"; qvm-usb detach $T $DEV; echo "rc=$?"; qvm-usb
echo "### in the target after detach (count of 46f4 devices)"; timeout 600 qvm-run -p --no-gui $T 'lsusb | grep -c -i 46f4' 2>&1
qvm-shutdown --wait $T
timeout 600 qvm-run -p --no-gui -u root sys-usb 'rm -f /etc/udev/rules.d/98-u51-lab.rules; udevadm control --reload' 2>&1

