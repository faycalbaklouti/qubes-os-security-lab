#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-29 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
cd /root/completion-20261212/EXP-U51/logs; for n in 83-vmupdate-restart 101-kernels 13-custom-persist; do echo "== $n $(ls $n.done 2>/dev/null)"; [ -f $n.log ] && sed -n '/killed\|pvgrub2-pvh/,$p' $n.log | cut -c1-200 | tail -n 16; done; qvm-ls --raw-data -O name,state | grep -v Halted; ps -eo etime,args | grep -E "qubes-dom0-update|dnf|python3 -c import qubesadmin|qvm-run|qvm-kill" | grep -v grep | cut -c1-120 | head
