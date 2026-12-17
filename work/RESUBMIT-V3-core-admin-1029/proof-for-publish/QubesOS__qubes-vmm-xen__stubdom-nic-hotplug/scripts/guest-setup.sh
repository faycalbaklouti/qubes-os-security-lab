#!/bin/bash
# Runs as root inside the emulated-NIC HVM: take the address from the stubdomain's DHCP server, as an OS
# without Xen PV network drivers does, then send one UDP packet per second.
cat > /root/udhcpc.sh <<'EOS'
#!/bin/sh
case "$1" in
  bound|renew)
    ip addr flush dev "$interface"
    ip addr add "$ip/32" dev "$interface"
    ip link set "$interface" up
    ip route replace "$router" dev "$interface"
    ip route replace default via "$router" dev "$interface"
    echo "DHCP $1 iface=$interface ip=$ip router=$router" ;;
esac
EOS
chmod +x /root/udhcpc.sh
echo "xen_netfront loaded: $(lsmod | grep -c '^xen_netfront')"
IF=$(for i in /sys/class/net/*; do case "$(readlink $i/device/driver 2>/dev/null)" in *8139*|*e1000*) basename $i;; esac; done | head -1)
echo "$IF" > /root/emu-if
echo "emulated NIC: $IF ($(readlink /sys/class/net/$IF/device/driver | sed 's#.*/##'))"
udhcpc -i "$IF" -n -q -s /root/udhcpc.sh 2>&1 | grep -E 'lease|DHCP'
(setsid bash -c "while :; do echo test > /dev/udp/<public-ip>/9999 2>/dev/null; sleep 1; done" </dev/null >/dev/null 2>&1 &)
echo "traffic loop started"
