#!/bin/bash
exec 2>&1
echo "=== EXP-U51 diag-1 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
xl info | grep -E "free_memory|total_memory"; xentop -b -i 2 -d 3 2>/dev/null | tail -n 12 | awk '{print $1, $2, $3, $4, $5, $6}'; echo "--- template console (last lines)"; tail -n 8 /var/log/xen/console/guest-fedora-44-xfce.log | cut -c1-180; echo "--- cp console"; wc -l /var/log/xen/console/guest-e2e-exp-u51-cp.log; tail -n 5 /var/log/xen/console/guest-e2e-exp-u51-cp.log | cut -c1-180; echo "--- qrexec daemon log template"; tail -n 5 /var/log/qubes/qrexec.fedora-44-xfce.log | cut -c1-180; echo "--- qmemman"; journalctl -u qubes-qmemman --since "-20min" --no-pager | tail -6 | cut -c1-200
