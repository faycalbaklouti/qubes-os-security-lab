#!/bin/bash
exec 2>&1
echo "=== EXP-U51 34-usb-why $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

qvm-device usb list 2>&1; qvm-device usb list --all 2>&1 | head
echo "### QubesDB in sys-usb"; qubesdb-multiread -d sys-usb /qubes-usb-devices/ 2>&1 | head -20
timeout 300 qvm-run -p --no-gui -u root sys-usb 'rpm -q qubes-usb-proxy qubes-core-agent; ls /usr/lib/udev/rules.d /etc/udev/rules.d 2>/dev/null | grep -i -E "qubes|usb"; ls /run/qubes-service/ | tr "\n" " "; echo; qubesdb-list /qubes-usb-devices/ 2>&1 | head; lsusb -t 2>&1 | head -12; journalctl -b --no-pager 2>/dev/null | grep -i -E "usb-(export|proxy)|qubes-usb|udev-usb" | tail -8' 2>&1

