#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-12 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
for n in 80-vmupdate 111-arkenfox 90-contrib; do echo "== $n $(ls /root/completion-20261212/EXP-U51/logs/$n.done 2>/dev/null)"; tail -n 6 /root/completion-20261212/EXP-U51/logs/$n.log | cut -c1-200; done
