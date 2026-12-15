#!/bin/bash
cd /root/e2e/EXP-U11; . ./lib.sh
exec > t2-acls.log 2>&1
echo "=== T2 $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
wps < t2.ps1
