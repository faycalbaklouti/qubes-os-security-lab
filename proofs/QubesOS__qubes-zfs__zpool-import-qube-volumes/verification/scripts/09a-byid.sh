#!/bin/bash
echo "### 09a-byid $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "by-id links that point at qube LVs or zvols: $(ls -l /dev/disk/by-id/ | grep -c -E 'vm--|zd[0-9]')"
ls -l /dev/disk/by-id/ | grep -E 'vm--|zd[0-9]' | head -5
echo "active qube LVs (halted qubes included): $(lvs --noheadings -o lv_name,lv_active qubes_dom0 | grep -c -E 'vm-.*active')"
qvm-ls --raw-data --fields NAME,STATE | grep -c Halted
