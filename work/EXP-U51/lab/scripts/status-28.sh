#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-28 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
cd /root/completion-20261212/EXP-U51/logs; for n in 83-vmupdate-restart 101-kernels; do echo "== $n $(ls $n.done 2>/dev/null)"; sed -n '/template state/,$p' $n.log | sed -n '2,$p' | cut -c1-200 | tail -n 14; done; sed -n '/pvgrub2-pvh/,$p' 101-kernels.log | cut -c1-200 | head -20; qvm-ls --raw-data -O name,state | grep -v Halted
