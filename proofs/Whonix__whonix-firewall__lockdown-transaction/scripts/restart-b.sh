#!/bin/bash
cd /root/completion-20261212/EXP-U15-ver
exec > restart-b.log 2>&1
echo "$(date -u +%FT%TZ) start; dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-prefs sys-firewall maxmem 1000
qvm-prefs sys-whonix maxmem 2000
qvm-prefs whonix-gateway-18 maxmem 2000
qvm-prefs whonix-workstation-18 maxmem 2000
qvm-check -q --running anon-whonix && qvm-shutdown --wait anon-whonix < /dev/null
qvm-shutdown --wait sys-whonix < /dev/null; echo "sys-whonix shutdown: exit $?"
qvm-shutdown --wait sys-firewall < /dev/null; echo "sys-firewall shutdown: exit $?"
qvm-start sys-firewall < /dev/null; echo "sys-firewall start: exit $?"
bash ./gw-up.sh
echo "$(date -u +%FT%TZ) RESTART_B_DONE"
