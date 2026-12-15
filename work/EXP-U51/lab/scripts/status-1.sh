#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-1 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

pkill -f 30-usb-bdf.sh; pgrep -af 30-usb-bdf.sh || echo "no leftover usb script"
qvm-pci list e2e-exp-u51-usbtarget || true
xl list | tail -n +2 | awk '{print $1, $3}' | tr '\n' ';'; echo
time (timeout 120 qvm-run -p --no-gui sys-usb 'uptime; lsusb' 2>&1 | tail -5)
tail -n 3 /root/completion-20261212/EXP-U51/logs/20-guiA.log
grep -c . /root/completion-20261212/EXP-U51/logs/20-guiA-highstate-full.log
grep -E "^(local|[a-z0-9-]+):$" /root/completion-20261212/EXP-U51/logs/20-guiA-highstate-full.log | tail -5

