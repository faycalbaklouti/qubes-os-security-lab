#!/bin/bash
# QubesOS/qubes-core-agent-linux#705 in a bare-metal Qubes OS 4.3.2 dom0. A throwaway net qube on the
# template under test gets emulated uplink and inner interfaces (veth pairs into network namespaces),
# a container-style bridge and a NetworkManager "shared" connection; a client qube sits behind it.
# The observable is the number of ping replies. usage: s705.sh <label> <net-template>
set -u
. /root/e2e/RV3CAL2/lib.sh
LABEL=$1 NT=$2
NET=$P-net CL=$P-cl
gone $CL $NET
say "run $LABEL: net qube template $NT"
rpm -q qubes-core-dom0 xen-runtime
qvm-create -q -C AppVM -t "$NT" -l red --prop provides_network=True --prop netvm= --prop memory=600 --prop maxmem=600 $NET
qvm-service $NET network-manager on
qvm-create -q -C AppVM -t debian-13-xfce -l red --prop netvm=$NET --prop memory=400 --prop maxmem=400 $CL
start $NET; start $CL
say "packages and files under test"
r $NET 'rpm -q qubes-core-agent-networking qubes-core-agent-network-manager NetworkManager nftables; sha256sum /etc/qubes/qubes-ipv4.nft /etc/qubes/qubes-ipv6.nft /etc/NetworkManager/dispatcher.d/qubes-nmhook; nft list chain ip qubes forward'

say "emulated interfaces in $NET"
r $NET 'set -e
ip netns add isp; ip link add isp0 type veth peer name isp1; ip link set isp1 netns isp
ip addr add 192.0.2.1/24 dev isp0; ip link set isp0 up
ip netns exec isp sh -c "ip addr add 192.0.2.2/24 dev isp1; ip link set isp1 up; ip link set lo up; ip route add default via 192.0.2.1"
ip route add default via 192.0.2.2 dev isp0 || true
ip netns add wifi; ip link add wl0 type veth peer name wl1; ip link set wl1 netns wifi
ip addr add 198.51.100.1/24 dev wl0; ip link set wl0 up
ip netns exec wifi sh -c "ip addr add 198.51.100.2/24 dev wl1; ip link set wl1 up; ip route add default via 198.51.100.1"
ip netns add vpn; ip link add tun9 type veth peer name tun9p; ip link set tun9p netns vpn
ip addr add 10.200.0.1/24 dev tun9; ip link set tun9 up
ip netns exec vpn sh -c "ip addr add 10.200.0.2/24 dev tun9p; ip link set tun9p up; ip route add default via 10.200.0.1"
ip link add br-t type bridge; ip addr add 10.88.0.1/24 dev br-t; ip link set br-t up
ip netns add ctr; ip link add ctr0 type veth peer name ctr1; ip link set ctr0 master br-t; ip link set ctr0 up; ip link set ctr1 netns ctr
ip netns exec ctr sh -c "ip addr add 10.88.0.2/24 dev ctr1; ip link set ctr1 up; ip route add default via 10.88.0.1"
ip netns exec isp ip route add 10.200.0.0/24 via 192.0.2.1; ip netns exec isp ip route add 198.51.100.0/24 via 192.0.2.1
for i in isp0 wl0 tun9 br-t; do echo "$i group $(cat /sys/class/net/$i/netdev_group)"; done'

probe() { printf '%-55s %s\n' "$1" "$(r $NET "ip netns exec $2 ping -c 4 -i 0.3 -W 1 $3 | grep -o '[0-9]* received'")"; }
say "new connections from the uplink (should be dropped with the change)"
probe "uplink isp0 -> inner interface 10.200.0.2:" isp 10.200.0.2
probe "uplink isp0 -> second NIC 198.51.100.2:" isp 198.51.100.2
probe "uplink isp0 -> bridge 10.88.0.2:" isp 10.88.0.2
say "forwarding that must keep working"
probe "bridge 10.88.0.2 -> uplink 192.0.2.2:" ctr 192.0.2.2
printf '%-55s %s\n' "downstream qube -> uplink 192.0.2.2:" "$(r $CL "ping -c 4 -i 0.3 -W 1 192.0.2.2 | grep -o '[0-9]* received'")"
r $NET 'nft insert rule ip qubes custom-forward ip saddr 192.0.2.2 ip daddr 10.200.0.2 accept'
probe "uplink -> 10.200.0.2 with a custom-forward rule:" isp 10.200.0.2
r $NET 'nft flush chain ip qubes custom-forward'

say "NetworkManager shared connection on veth hs0"
grp() { echo "hs0 group $1: $(r $NET 'cat /sys/class/net/hs0/netdev_group')"; }
r $NET 'ip netns add hsc; ip link add hs0 type veth peer name hs1; ip link set hs1 netns hsc; ip link set hs0 up
nmcli dev set hs0 managed yes; sleep 2
nmcli -w 30 con add type ethernet ifname hs0 con-name rv2hs ipv4.method shared ipv4.addresses 10.42.9.1/24 ipv6.method disabled >/dev/null
nmcli -w 30 con up rv2hs >/dev/null; sleep 4
ip netns exec hsc sh -c "ip addr add 10.42.9.2/24 dev hs1; ip link set hs1 up; ip route add default via 10.42.9.1"'
grp "after up (shared)"
probe "hotspot client 10.42.9.2 -> uplink 192.0.2.2:" hsc 192.0.2.2
r $NET 'nmcli -w 30 device modify hs0 ipv4.method disabled ipv4.addresses "" >/dev/null; sleep 3; echo "applied method: $(nmcli -g IP4.ADDRESS device show hs0 | head -1) profile method: $(nmcli -g ipv4.method con show rv2hs)"'
grp "after nmcli device modify to method disabled (profile still shared)"
r $NET 'nmcli -w 30 device modify hs0 ipv4.method shared ipv4.addresses 10.42.9.1/24 >/dev/null; sleep 4'
grp "after nmcli device modify back to shared"
probe "hotspot client 10.42.9.2 -> uplink 192.0.2.2 again:" hsc 192.0.2.2
r $NET 'nmcli -w 30 con down rv2hs >/dev/null; sleep 3'
grp "after down"
r $NET 'nmcli con delete rv2hs >/dev/null
echo "[forward chain]"; nft list chain ip qubes forward | grep -E "policy|counter|iif"
systemctl is-active qubes-iptables qubes-network NetworkManager
echo "[dispatcher journal lines about errors]"; journalctl -b --no-pager -o cat -u NetworkManager-dispatcher | grep -iE "error|fail|traceback" | head -5; echo "(end)"'
gone $CL $NET
say "end $LABEL"
