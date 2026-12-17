#!/bin/bash
L=/root/completion-20261212/IF10
exec > >(tee -a $L/03b-hvm-emulated.log) 2>&1
echo "== 03b $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
HVM=e2e-if10-hvm
case "$(qvm-prefs $HVM kernelopts)" in
  *module_blacklist=xen_netfront*) ;;
  *) qvm-prefs $HVM kernelopts "$(qvm-prefs $HVM kernelopts) module_blacklist=xen_netfront" ;;
esac
echo "kernelopts: $(qvm-prefs $HVM kernelopts)"
qvm-shutdown --wait --timeout 120 $HVM; qvm-start $HVM && echo HVM_RESTARTED
XID=$(xl domid $HVM); SXID=$(xl domid $HVM-dm)
echo "hvm xid=$XID stubdom xid=$SXID"
echo "-- guest PV vif frontend state (1=initialising, never connected): $(xenstore-read /local/domain/$XID/device/vif/0/state)"
echo "-- stubdom vif frontend state: $(xenstore-read /local/domain/$SXID/device/vif/0/state)"
xl network-list $HVM; xl network-list $HVM-dm
cat > /tmp/if10-guest-prep.sh <<'EOF'
cat > /root/udhcpc.sh <<'EOS'
#!/bin/sh
case "$1" in
  bound|renew)
    ip addr flush dev "$interface"
    ip addr add "$ip/32" dev "$interface"
    ip link set "$interface" up
    ip route replace "$router" dev "$interface"
    ip route replace default via "$router" dev "$interface"
    echo "DHCP $1 iface=$interface ip=$ip router=$router dns=$dns" ;;
esac
EOS
chmod +x /root/udhcpc.sh
lsmod | grep -c xen_netfront || true
for i in /sys/class/net/*; do echo "$i $(readlink $i/device/driver 2>/dev/null)"; done
IF=$(for i in /sys/class/net/*; do case "$(readlink $i/device/driver 2>/dev/null)" in *8139*) basename $i;; esac; done | head -1)
echo "emulated NIC: $IF"
udhcpc -i "$IF" -n -q -s /root/udhcpc.sh 2>&1 | tail -3
ip -br addr; ip route
curl -s -m 5 -o /dev/null -w 'http_code=%{http_code}\n' http://<public-ip>/
EOF
qvm-run -p -u root $HVM 'bash -s' < /tmp/if10-guest-prep.sh 2>&1
echo "== 03b end $(date -u +%T)"
