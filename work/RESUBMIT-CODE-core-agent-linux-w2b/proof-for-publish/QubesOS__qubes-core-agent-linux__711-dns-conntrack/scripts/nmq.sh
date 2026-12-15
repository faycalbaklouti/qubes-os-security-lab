#!/bin/bash
case $1 in
uplink-dns)
    nmcli connection modify "VM uplink eth0" ipv4.dns "$2"
    nmcli connection up "VM uplink eth0" >/dev/null
    sleep 3
    ;;
second-up)
    nmcli connection add type wireguard con-name second ifname second0 autoconnect no \
        ipv4.method manual ipv4.addresses 10.99.0.2/32 ipv4.never-default yes ipv4.dns "$2" ipv4.dns-priority -1 \
        ipv6.method disabled wireguard.private-key "$(head -c 32 /dev/urandom | base64)" >/dev/null
    nmcli connection up second >/dev/null
    sleep 3
    ;;
show)
    echo "--- net qube: $2"
    echo "resolv.conf: $(grep -v '^#' /etc/resolv.conf | tr '\n' ' ')"
    nmcli -t -f NAME,DEVICE,STATE connection show --active | tr '\n' ' '; echo
    ip -4 -o addr show dev eth0 | awk '{print "eth0 address:", $4}'
    nft list chain ip qubes dnat-dns | grep -E 'dnat|drop'
    echo "[conntrack entries of the client's sockets (source ports 40053, 40153)]"
    conntrack -L 2>/dev/null | sed -E 's/ (packets|bytes)=[0-9]+//g; s/ secctx=[^ ]+//; s/ use=[0-9]+//' \
        | grep -E 'sport=(40053|40153) ' || echo '(none)'
    ;;
journal)
    echo "[dispatcher runs since $2]"
    journalctl -b --since "$2" -u NetworkManager-dispatcher --no-pager -o cat | grep -v '^$' | tail -12
    echo "[SELinux denials since $2: $(journalctl -b --since "$2" --no-pager | grep -c 'avc:  denied')]"
    journalctl -b --since "$2" --no-pager -o cat | grep 'avc:  denied' | head -5
    ;;
esac
