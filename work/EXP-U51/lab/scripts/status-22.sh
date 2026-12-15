#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-22 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
ps -eo pid,etime,args --sort=start_time | grep -E "qubes-vm-update|qvm-|qrexec-client|salt|dnf" | grep -v grep | cut -c1-200 | tail -20; echo; qvm-ls --raw-data -O name,state | grep -v Halted; echo; journalctl -u qubesd --since "-12min" --no-pager 2>/dev/null | tail -12 | cut -c1-220; free -m | head -2; xl list | head -20
