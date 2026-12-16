#!/bin/bash
# QubesOS/qubes-core-agent-linux#710 in a bare-metal Qubes OS 4.3.2 dom0. Chain: client -> net qube on
# the template under test (IPv6 off, the default) -> uplink qube that sends IPv6 Router Advertisements.
# usage: s710.sh <label> <net-template>
set -u
. /root/e2e/RV3CAL2/lib.sh
LABEL=$1 NT=$2
UP=$P-up NET=$P-net CL=$P-cl
gone $CL $NET $UP
say "run $LABEL: net qube template $NT"
rpm -q qubes-core-dom0 xen-runtime
qvm-create -q -C AppVM -t debian-13-xfce -l red --prop provides_network=True --prop netvm= --prop memory=400 --prop maxmem=400 $UP
qvm-create -q -C AppVM -t "$NT" -l red --prop provides_network=True --prop netvm=$UP --prop memory=500 --prop maxmem=500 $NET
qvm-service $NET qubes-firewall on
qvm-create -q -C AppVM -t debian-13-xfce -l red --prop netvm=$NET --prop memory=400 --prop maxmem=400 $CL
start $UP; start $NET; start $CL
echo "ipv6 feature on $NET: '$(qvm-features $NET ipv6 2>/dev/null)' (empty: IPv6 off)"
r $NET 'rpm -q qubes-core-agent-networking nftables; sha256sum /usr/lib/qubes/init/qubes-iptables /etc/qubes/qubes-ipv6.nft /etc/qubes/qubes-ipv6-disabled.nft'

say "IPv6 tables in $NET"
r $NET 'nft list tables; nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'
say "$UP sends Router Advertisements for 2001:db8:f5::/64"
r $NET 'echo "[before]"; ip -6 addr show dev eth0 | grep inet6; ip -6 route show default; echo "(end)"'
r $UP 'cat > /root/ra.py' < $D/ra.py
for v in $(r $UP "ip -o link | grep -o 'vif[0-9]*\.0'"); do r $UP "python3 /root/ra.py $v"; done
sleep 6
r $NET 'echo "[after]"; ip -6 addr show dev eth0 | grep inet6; echo "[default route]"; ip -6 route show default; echo "(end)"'

say "checks that must keep working"
printf 'client -> net qube IPv4: %s\n' "$(r $CL "ping -c 2 -W 2 $(qvm-prefs $NET visible_gateway) | grep -o '[0-9]* received'")"
r $NET 'systemctl is-active qubes-iptables qubes-firewall qubes-network'
r $NET 'nft add rule ip6 qubes custom-input counter; echo "rule in ip6 qubes custom-input: rc=$?"; nft add rule ip6 qubes custom-forward counter; echo "rule in ip6 qubes custom-forward: rc=$?"; nft flush chain ip6 qubes custom-input; nft flush chain ip6 qubes custom-forward'
r $NET 'modprobe sit 2>/dev/null; ip netns add t6; ip link add t6v type veth peer name t6p; ip link set t6p netns t6
ip addr add 10.77.0.1/30 dev t6v; ip link set t6v up
ip netns exec t6 sh -c "ip addr add 10.77.0.2/30 dev t6p; ip link set t6p up"
ip tunnel add t6 mode sit local 10.77.0.1 remote 10.77.0.2; ip link set t6 up; ip -6 addr add fd00:710::1/64 dev t6
ip netns exec t6 sh -c "ip tunnel add t6 mode sit local 10.77.0.2 remote 10.77.0.1; ip link set t6 up; ip -6 addr add fd00:710::2/64 dev t6"
echo "IPv6 ping over a point-to-point tunnel opened by the net qube: $(ping -6 -c 3 -W 2 fd00:710::2 | grep -o "[0-9]* received")"'
r $NET 'nft -f /etc/qubes/qubes-ipv6.nft; echo "load qubes-ipv6.nft afterwards: rc=$?"; nft list tables | tr "\n" " "; echo'

say "net qube with IPv6 on"
gone $CL; qvm-shutdown --wait -q $NET
qvm-features $UP ipv6 1; qvm-features $NET ipv6 1
qvm-shutdown --wait -q $UP; start $UP; start $NET
r $NET 'echo "qubes-ip6: $(qubesdb-read /qubes-ip6 2>&1)"; nft list tables | tr "\n" " "; echo; nft list ruleset ip6 | grep -E "^table|type filter hook (input|forward)"'
gone $NET $UP
say "end $LABEL"
