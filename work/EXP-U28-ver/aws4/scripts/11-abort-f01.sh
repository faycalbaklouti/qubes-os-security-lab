#!/bin/bash
echo "== dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
pkill -f 10-f01-connecttcp.sh; sleep 1; pkill -f "qvm-start --skip-if-running"; sleep 1
for q in mytcp-service mytcp-service-bis untrusted; do qvm-kill $q 2>&1 | tail -1; done
rm -f /etc/qubes/policy.d/30-user-networking.policy
for q in mytcp-service mytcp-service-bis untrusted; do qvm-prefs $q memory 1000; qvm-prefs $q maxmem 0; qvm-prefs $q qrexec_timeout 420; done
qvm-ls --raw-data --fields name,state | grep -v Halted
xl info | grep free_memory
pgrep -af "qvm-shutdown|qubes-dom0-update" | cut -c1-120
