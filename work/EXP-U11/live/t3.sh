#!/bin/bash
cd /root/e2e/EXP-U11; . ./lib.sh
exec > t3-drivers.log 2>&1
echo "=== T3 $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id); netvm of $W: '$(qvm-prefs $W netvm)'"
wps < t3.ps1
