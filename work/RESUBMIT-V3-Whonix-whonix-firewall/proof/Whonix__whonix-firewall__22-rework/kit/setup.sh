#!/bin/bash
## usage (dom0): setup.sh  -- create and start the throwaway qubes for the Whonix/whonix-firewall#22 live run
set -u
echo "$(date -u +%FT%TZ) RESUBMIT-V3-Whonix-whonix-firewall START: Whonix/whonix-firewall#22 live run; throwaway AppVMs rv3wfw-gw (whonix-gateway-18) and rv3wfw-ws (whonix-workstation-18); whonix-firewall .debs installed with dpkg inside the running rv3wfw-ws only, templates and dom0 unchanged; deny policy /etc/qubes/policy.d/09-rv3wfw.policy (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
printf '%s\n' 'qubes.UpdatesProxy * rv3wfw-gw @anyvm deny' 'qubes.UpdatesProxy * rv3wfw-ws @anyvm deny' > /etc/qubes/policy.d/09-rv3wfw.policy
qvm-create --class AppVM --template whonix-gateway-18 --label red rv3wfw-gw && qvm-prefs rv3wfw-gw provides_network true && qvm-prefs rv3wfw-gw netvm sys-firewall
qvm-create --class AppVM --template whonix-workstation-18 --label red rv3wfw-ws && qvm-prefs rv3wfw-ws netvm rv3wfw-gw
qvm-prefs rv3wfw-gw memory 1000; qvm-prefs rv3wfw-ws memory 1000
timeout 300 qvm-start rv3wfw-gw && timeout 300 qvm-start rv3wfw-ws
qvm-ls --raw-data --fields NAME,STATE,TEMPLATE,NETVM,IP rv3wfw-gw rv3wfw-ws
for vm in rv3wfw-gw rv3wfw-ws; do
  tar -C /root/kit-rv3wfw/src -cf - gw-sniff6.py ws-probe6.py ws-side.sh | qvm-run --no-gui -p -u root $vm 'mkdir -p /run/kit && tar -C /run/kit -xf - && ls /run/kit'
done
qvm-run --no-gui -p -u root rv3wfw-ws 'dpkg-query -W -f="${Package} ${Version}\n" whonix-firewall; sha256sum /usr/bin/whonix-workstation-firewall; systemctl is-active whonix-firewall; journalctl -u whonix-firewall --no-pager -q | grep -E "Running in" | tail -1' < /dev/null
xl info | grep free_memory
