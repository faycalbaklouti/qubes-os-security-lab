#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-34 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
cd /root/completion-20261212/EXP-U51/logs; echo "== 103 $(ls 103-pvgrub.done 2>/dev/null)"; sed -n '2,$p' 103-pvgrub.log | cut -c1-200 | tail -n 20; ps -eo etime,args | grep -E "qubes-dom0-update|qvm-run" | grep -v grep | cut -c1-110 | head -4
