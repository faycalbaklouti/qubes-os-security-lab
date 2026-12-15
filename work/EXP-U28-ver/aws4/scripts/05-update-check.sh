#!/bin/bash
echo "== dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-prefs sys-whonix autostart False
qvm-prefs sys-firewall qrexec_timeout 600; qvm-prefs sys-net qrexec_timeout 600
qvm-prefs sys-firewall maxmem 0; qvm-prefs sys-firewall memory 900
time qvm-start --skip-if-running sys-firewall; echo "start sys-firewall rc=$?"
qvm-ls --running --raw-data --fields name,state,memory
echo "== check-only current + security-testing $(date -u +%T)"
timeout 1200 qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only 2>&1 | tail -60
echo "check-only rc=${PIPESTATUS[0]} $(date -u +%T)"
