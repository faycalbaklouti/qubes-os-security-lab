
. /root/completion-20261212/EXP-U27/tools/lib.sh
mkdir -p $L/wg; chmod 700 $L/wg
qvm-start e2e-u27-up || exit 1
qvm-run -p -u root e2e-u27-up 'cat > /rw/config/u27-up-setup.sh && chmod +x /rw/config/u27-up-setup.sh && (grep -q u27-up-setup /rw/config/rc.local 2>/dev/null || printf "#!/bin/sh\n/rw/config/u27-up-setup.sh > /run/u27-up-setup.log 2>&1\n" >> /rw/config/rc.local); chmod +x /rw/config/rc.local; /rw/config/u27-up-setup.sh; ip -br a; wg show wg0 | head -5; nft list chain ip qubes custom-input' < $T/up-setup.sh
qr e2e-u27-up 'cat /rw/config/u27wg/client.key' > $L/wg/client.key
qr e2e-u27-up 'cat /rw/config/u27wg/server.pub' > $L/wg/server.pub
printf '[Interface]\nPrivateKey = %s\nAddress = 10.66.0.2/32\nDNS = 10.66.0.1\n\n[Peer]\nPublicKey = %s\nAllowedIPs = 0.0.0.0/0\nEndpoint = 192.0.2.51:51820\n' "$(cat $L/wg/client.key)" "$(cat $L/wg/server.pub)" > $L/wg/wgu27.conf
chmod 600 $L/wg/*
qvm-start e2e-u27-fwa e2e-u27-vpn || exit 1
qvm-run -p -u root e2e-u27-vpn 'cat > /home/user/wgu27.conf; chown user:user /home/user/wgu27.conf; chmod 600 /home/user/wgu27.conf' < $L/wg/wgu27.conf
qr e2e-u27-vpn 'systemctl is-active NetworkManager; cd /home/user && nmcli connection import type wireguard file wgu27.conf; sleep 4; nmcli -t connection show --active; ip -br a; ip rule; ip route show table all | grep -v -e local -e broadcast | head -20; wg show 2>&1 | head -8; cat /etc/resolv.conf | grep -v "^#"; nft list chain ip qubes dnat-dns'
