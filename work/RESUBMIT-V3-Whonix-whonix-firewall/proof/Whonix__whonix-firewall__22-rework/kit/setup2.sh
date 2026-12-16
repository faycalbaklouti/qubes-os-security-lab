#!/bin/bash
## usage (dom0): setup2.sh  -- wait for the throwaway gateway, start the workstation, copy the kit into both, wait for sdwdate
set -u
for vm in rv3wfw-gw rv3wfw-ws; do
  for i in $(seq 1 120); do
    st=$(qvm-ls --raw-data --fields STATE $vm)
    [ "$st" = Running ] && break
    [ "$st" = Halted ] && { echo "start $vm"; qvm-start $vm >/dev/null 2>&1 & }
    sleep 10
  done
  echo "$vm: $(qvm-ls --raw-data --fields STATE $vm) at $(date -u +%T)"
  tar -C /root/kit-rv3wfw/src -cf - gw-sniff6.py ws-probe6.py ws-side.sh | qvm-run --no-gui -p -u root $vm 'mkdir -p /run/kit && tar -C /run/kit -xf - && ls /run/kit'
done
qvm-run --no-gui -p -u root rv3wfw-ws 'for i in $(seq 1 120); do [ -e /run/sdwdate/first_success ] && break; sleep 5; done; ls -la --time-style=full-iso /run/sdwdate/first_success; dpkg-query -W -f="${Package} ${Version}\n" whonix-firewall nftables; sha256sum /usr/bin/whonix-workstation-firewall; systemctl is-active whonix-firewall; journalctl -u whonix-firewall --no-pager -q | grep -E "Running in" | tail -1' < /dev/null
echo SETUP2_DONE
