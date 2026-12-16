#!/bin/bash
## usage (dom0): live-r4.sh  -- Whonix/whonix-firewall#22 live run on tree 935a8d0e: create the throwaway gateway and
## workstation, wait for Tor time sync, then run stock, fix, timesync-fail-closed, ip-list and stock-again arms.
set -u
K=/root/kit-rv3wfw; S=$K/src
echo "$(date -u +%FT%TZ) RESUBMIT-V3-Whonix-whonix-firewall START: Whonix/whonix-firewall#22 live run of tree 935a8d0e; throwaway AppVMs rv3wfw-gw (whonix-gateway-18) and rv3wfw-ws (whonix-workstation-18); whonix-firewall .debs installed with dpkg inside the running rv3wfw-ws only, templates and dom0 unchanged; deny policy /etc/qubes/policy.d/09-rv3wfw.policy (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
echo "boot_id $(cat /proc/sys/kernel/random/boot_id); $(xl info | grep free_memory)"
printf '%s\n' 'qubes.UpdatesProxy * rv3wfw-gw @anyvm deny' 'qubes.UpdatesProxy * rv3wfw-ws @anyvm deny' > /etc/qubes/policy.d/09-rv3wfw.policy
qvm-create --class AppVM --template whonix-gateway-18 --label red rv3wfw-gw
qvm-prefs rv3wfw-gw provides_network true; qvm-prefs rv3wfw-gw netvm sys-firewall
qvm-create --class AppVM --template whonix-workstation-18 --label red rv3wfw-ws
qvm-prefs rv3wfw-ws netvm rv3wfw-gw
for vm in rv3wfw-gw rv3wfw-ws; do qvm-prefs $vm memory 1000; qvm-prefs $vm maxmem 1500; qvm-prefs $vm qrexec_timeout 900; done
for vm in rv3wfw-gw rv3wfw-ws; do
  echo "start $vm at $(date -u +%T)"; timeout 1000 qvm-start $vm; echo "$vm: $(qvm-ls --raw-data --fields STATE $vm) at $(date -u +%T); $(xl info | grep free_memory)"
  tar -C $S -cf - gw-sniff6.py ws-probe6.py ws-side.sh | qvm-run --no-gui -p -u root $vm 'mkdir -p /run/kit && tar -C /run/kit -xf - && ls /run/kit'
done
qvm-ls --raw-data --fields NAME,STATE,TEMPLATE,NETVM,IP rv3wfw-gw rv3wfw-ws
qvm-run --no-gui -p -u root rv3wfw-ws 'for i in $(seq 1 180); do [ -e /run/sdwdate/first_success ] && break; sleep 5; done; ls -la --time-style=full-iso /run/sdwdate/first_success; dpkg-query -W -f="${Package} ${Version}\n" whonix-firewall nftables; sha256sum /usr/bin/whonix-workstation-firewall; systemctl is-active whonix-firewall' < /dev/null
echo SETUP_DONE
bash $S/run-all.sh
echo LIVE_DONE
