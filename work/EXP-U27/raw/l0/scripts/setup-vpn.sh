#!/bin/bash
L=/root/completion-20261212/EXP-U27
exec > $L/setup-vpn.log 2>&1
echo "=== $(date -u +%FT%TZ)"
qvm-ls --raw-data --fields NAME,STATE | grep u27
for q in e2e-u27-vpn e2e-u27-c1; do qvm-start $q; echo "$q rc=$?"; done
qvm-run -p -u root e2e-u27-vpn 'cat > /home/user/wgu27.conf; chown user:user /home/user/wgu27.conf; chmod 600 /home/user/wgu27.conf' < $L/wg/wgu27.conf
qvm-run -p -u root e2e-u27-vpn 'systemctl is-active NetworkManager; cd /home/user && nmcli connection import type wireguard file wgu27.conf; sleep 5; nmcli -t connection show --active; ip -br a; ip rule; ip route show table all | grep -v -e "^local" -e "^broadcast" -e "fe80" -e "^multicast" | head -20; wg show 2>&1 | head -10; grep -v "^#" /etc/resolv.conf; nft list chain ip qubes dnat-dns' </dev/null
qvm-start e2e-u27-vc; echo "vc rc=$?"
qvm-run -p -u root e2e-u27-vc 'ip -br a; ip r; ping -c 2 -W 2 198.51.100.77' </dev/null
echo SETUP_VPN_DONE
