#!/bin/bash
## usage (dom0): iplist.sh LABEL  -- run the probes with outgoing_allow_ip_list set in the running workstation, then remove it
set -u
L=$1; WS=rv3wfw-ws
qvm-run --no-gui -p -u root $WS 'mkdir -p /usr/local/etc/whonix_firewall.d; echo outgoing_allow_ip_list=198.51.100.1 > /usr/local/etc/whonix_firewall.d/40_kit_iplist.conf; systemctl restart whonix-firewall; nft list chain inet filter output | grep -E "198.51.100.1|l4proto|ip protocol|icmpv6"' < /dev/null > "/root/kit-rv3wfw/$L-config.log" 2>&1
bash /root/kit-rv3wfw/src/arm.sh "$L" none
cat "/root/kit-rv3wfw/$L-config.log" >> "/root/kit-rv3wfw/$L.log"
qvm-run --no-gui -p -u root $WS 'rm -f /usr/local/etc/whonix_firewall.d/40_kit_iplist.conf; systemctl restart whonix-firewall; nft list chain inet filter output | grep -c 198.51.100.1' < /dev/null
