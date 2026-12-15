#!/bin/bash
# r44-audit: settings for the regression runs in the r44 overlay only (not in the base image): fewer background qubes on
# a host with ~60% CPU steal, and the longer systemd timeouts made permanent for reboots of this overlay.
L=/root/completion-20261212/r44-audit
mkdir -p $L/logs
exec > >(tee -a $L/logs/overlay-settings.log) 2>&1
echo "== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
for q in sys-whonix sys-usb; do qvm-prefs $q autostart False; done
qvm-features dom0 preload-dispvm-max 0 2>&1; qvm-features default-dvm preload-dispvm-max 0 2>&1
qvm-shutdown --wait --timeout 600 sys-whonix sys-usb 2>&1
for d in $(qvm-ls --raw-data --fields name,state | awk -F'|' '$1 ~ /^disp[0-9]+$/ {print $1}'); do qvm-kill $d 2>&1; done
qvm-ls --raw-data --fields name,state,autostart | grep -E 'Running|True' | column -t -s'|'
bash $L/persist-timeouts.sh; tail -4 $L/labfix.log
echo OVERLAY_SETTINGS_DONE
