#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-2 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

lspci -k -s 00:06.0 | grep -i driver; ls /dev/virtio-ports/
echo "target assignments:"; qvm-pci list e2e-exp-u51-usbtarget; qvm-prefs e2e-exp-u51-usbtarget autostart
journalctl -u qubesd --since 11:40 --until 11:46 --no-pager | grep -E "usbtarget|Start failed|ERROR" | tail -8
systemctl status u51-20-guiA --no-pager | head -5
tail -n 30 /root/completion-20261212/EXP-U51/logs/20-guiA.log
grep -c . /root/completion-20261212/EXP-U51/logs/20-guiA-highstate-full.log

