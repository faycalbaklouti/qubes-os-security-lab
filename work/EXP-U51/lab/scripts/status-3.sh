#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-3 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

grep -n -E "Result: False|Comment:|failed|Error|error:|No match|Unable|Problem|nothing provides|conflict" /var/log/qubes/mgmt-fedora-44-xfce.log | head -40

