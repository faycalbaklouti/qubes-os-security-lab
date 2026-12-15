#!/bin/bash
echo "== dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
pkill -f "[1]0-f01-connecttcp.sh"; sleep 1
for q in mytcp-service mytcp-service-bis untrusted; do qvm-kill $q 2>&1 | tail -1; done
rm -f /etc/qubes/policy.d/30-user-networking.policy
sleep 3; xl list | cut -c1-80; xl info | grep free_memory
