#!/bin/bash
exec 2>&1
echo "=== EXP-U51 diag-3 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

L=/root/completion-20261212/EXP-U51/logs
D=/usr/lib/python3.13/site-packages/vmupdate
sed -n '373,490p' $D/vmupdate.py
echo "### ARM 1 fedora-44-xfce progress states"
sed -n '/ARM 1/,/ARM 2/p' $L/80-vmupdate.log | tr '\r' '\n' | grep -o 'fedora-44-xfce ([a-z ]*): *[0-9]*%' | uniq | tail -8
echo "### ARM 3 fedora-44-xfce progress states"
sed -n '/ARM 3/,$p' $L/80-vmupdate.log | tr '\r' '\n' | grep -o 'fedora-44-xfce ([a-z ]*): *[0-9]*%.\{0,40\}' | uniq -w 30 | tail -6
rpm -q qubes-core-dom0-linux

