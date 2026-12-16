#!/bin/bash
# A user adds a custom SocksPort to the gateway firewall and types one digit too many, then restarts the service.
mkdir -p /usr/local/etc/whonix_firewall.d
printf '%s\n' 'INTERNAL_OPEN_PORTS+=" 91800 "' > /usr/local/etc/whonix_firewall.d/50_user.conf
echo "/usr/local/etc/whonix_firewall.d/50_user.conf: $(cat /usr/local/etc/whonix_firewall.d/50_user.conf)"
t0=$(date +%s.%N)
systemctl restart whonix-firewall; rc=$?
t1=$(date +%s.%N)
echo "systemctl restart whonix-firewall: exit $rc after $(python3 -c "print(round($t1-$t0,2))") s; state: $(systemctl is-active whonix-firewall)"
journalctl -u whonix-firewall --no-pager -q --since "@${t0%.*}" | grep -v -E "^\s*$" | cut -c1-210 | tail -12
ls -la /run/anon-firewall/failed.status 2>&1
