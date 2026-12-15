#!/bin/bash
exec 2>&1
echo "=== EXP-U51 01-netcheck $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

xl list
for q in sys-net sys-usb; do echo "--- $q"; qvm-prefs $q virt_mode; xl pci-list $q 2>&1; qvm-device pci list $q 2>&1 | head; qvm-device pci assignments $q 2>&1 | head -5 || true; done
echo "--- qvm-device pci help"; qvm-device pci --help 2>&1 | head -30
echo "--- sys-net ip"; qvm-run -p --no-gui sys-net 'ip -br a; lspci -nn 2>/dev/null | head; cat /proc/cmdline' 2>&1
echo "--- sys-usb usb"; qvm-run -p --no-gui sys-usb 'lspci -nn 2>/dev/null; lsusb 2>/dev/null; readlink /sys/bus/usb/devices/usb1 /sys/bus/usb/devices/usb2 2>/dev/null' 2>&1
echo "--- https from sys-firewall"; timeout 120 qvm-run -p --no-gui sys-firewall 'curl -s -o /dev/null -w "%{http_code}\n" -m 60 https://www.qubes-os.org/' 2>&1

