#!/bin/bash
## Runs in the workstation as root: one failing restart of whonix-firewall (an invalid address in the allow list),
## the nft transactions of the lockdown, the ruleset afterwards, then the restart with the config fixed and Tor.
mkdir -p /usr/local/etc/whonix_firewall.d /run/kit/out
systemctl reset-failed kitmon 2>/dev/null
systemd-run --quiet --unit kitmon sh -c "stdbuf -oL nft monitor > /run/kit/out/ws-mon.log"
sleep 1
printf '%s\n' 'outgoing_allow_ip_list="198.51.100.300"' > /usr/local/etc/whonix_firewall.d/50_user.conf
echo "50_user.conf: $(cat /usr/local/etc/whonix_firewall.d/50_user.conf)"
systemctl restart whonix-firewall; echo "systemctl restart whonix-firewall: exit $?; state: $(systemctl is-active whonix-firewall)"
sleep 1; systemctl stop kitmon
echo "nft transactions in the lockdown (new generation lines): $(grep -c 'new generation' /run/kit/out/ws-mon.log)"
echo "ruleset now:"; nft list ruleset | grep -E '^table|hook'
rm -f /usr/local/etc/whonix_firewall.d/50_user.conf
systemctl restart whonix-firewall; echo "restart with the config fixed: exit $?; state: $(systemctl is-active whonix-firewall)"
curl -s --max-time 120 https://check.torproject.org/api/ip; echo
