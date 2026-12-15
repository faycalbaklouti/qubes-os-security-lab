#!/bin/bash
exec 2>&1
echo "=== EXP-U51 35-usb-trigger $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

timeout 600 qvm-run -p --no-gui -u root sys-usb 'cat /usr/lib/udev/rules.d/99-qubes-usb.rules; echo ----; udevadm trigger --subsystem-match=usb --action=change; sleep 5; qubesdb-list /qubes-usb-devices/ 2>&1 | head; ls /usr/lib/qubes/ | grep -i usb' 2>&1
echo "### dom0 after trigger"; qvm-usb 2>&1; qubesdb-multiread -d sys-usb /qubes-usb-devices/ 2>&1 | head

