#!/bin/bash
# Control: the same typo, applied the way the menu entry "Reload Whonix Firewall" does it (/usr/bin/whonix_firewall
# directly, not through whonix-firewall.service). enable-firewall and its lockdown are not involved here.
mkdir -p /usr/local/etc/whonix_firewall.d
printf '%s\n' 'INTERNAL_OPEN_PORTS+=" 91800 "' > /usr/local/etc/whonix_firewall.d/50_user.conf
echo "/usr/local/etc/whonix_firewall.d/50_user.conf: $(cat /usr/local/etc/whonix_firewall.d/50_user.conf)"
t0=$(date +%s.%N)
/usr/bin/whonix_firewall > /run/u15/out/direct.log 2>&1; rc=$?
t1=$(date +%s.%N)
echo "whonix_firewall: exit $rc after $(python3 -c "print(round($t1-$t0,2))") s"
grep -E "Error|ERROR" /run/u15/out/direct.log | head -3 | cut -c1-200
rm -f /usr/local/etc/whonix_firewall.d/50_user.conf
echo "whonix-firewall.service: $(systemctl is-active whonix-firewall); /run/anon-firewall/failed.status: $(ls /run/anon-firewall/failed.status 2>/dev/null || echo absent)"
