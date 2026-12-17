#!/bin/bash
# Runs as root inside the emulated-card HVM: take the address from the stubdomain's DHCP server, as an OS
# without Xen PV network drivers does, then send one UDP packet per second and an HTTP request every 2 s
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
IF=$(for i in /sys/class/net/*; do case "$(readlink $i/device/driver 2>/dev/null)" in *8139*) basename $i;; esac; done | head -1)
echo "emulated NIC: $IF ($(readlink /sys/class/net/$IF/device/driver | sed 's#.*/##'))"
udhcpc -i "$IF" -n -q -s /root/udhcpc.sh 2>&1 | grep -E 'lease|DHCP'
cat > /root/traffic.sh <<'EOF'
#!/bin/bash
i=0
while :; do
  i=$((i+1))
  echo "if10rw seq=$i" > /dev/udp/<public-ip>/9999
  if (( i % 2 == 0 )); then
    echo "$(date -u +%T) seq=$i http=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://<public-ip>/)"
  fi
  sleep 1
done
EOF
chmod +x /root/traffic.sh
pkill -f /root/traffic.sh
(setsid /root/traffic.sh > /root/traffic.log 2>&1 < /dev/null &)
sleep 4
echo "traffic: $(tail -1 /root/traffic.log)"
