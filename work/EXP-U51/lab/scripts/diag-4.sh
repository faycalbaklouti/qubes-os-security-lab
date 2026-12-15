#!/bin/bash
exec 2>&1
echo "=== EXP-U51 diag-4 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
tail -n 12 /var/log/xen/console/guest-fedora-44-xfce.log | cut -c1-170; echo; xl list | awk 'NR>1 {print $1, $2, $3, $5, $6}'; xl info | grep free_memory; tail -n 4 /var/log/qubes/qubes.log 2>/dev/null | cut -c1-200; journalctl -u qubesd --since "-6min" --no-pager | tail -n 6 | cut -c1-200
