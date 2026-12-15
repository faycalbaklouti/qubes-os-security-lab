#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-4 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
wc -l /var/log/qubes/mgmt-fedora-44-xfce.log; cut -c1-300 /var/log/qubes/mgmt-fedora-44-xfce.log | tail -30
