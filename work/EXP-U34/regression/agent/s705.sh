#!/bin/bash
# L4 lane, PR QubesOS/qubes-core-agent-linux#705, live in the lab dom0.
# Throwaway NetVM e2e-u34-net (template under test) with emulated uplinks/inner
# interfaces (veth + netns inside the qube), a downstream client qube, a
# docker-style bridge and a NetworkManager "shared" (hotspot) connection.
# usage: s705.sh <label> <net-template>
set -u
source /root/completion-20261212/EXP-U34/agent/lib.sh
LABEL=$1 NT=$2
BASET=${BASET:-debian-13-xfce}
NET=e2e-u34-net CL=e2e-u34-cl
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }

for vm in $CL $NET; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
say "run $LABEL: NetVM template $NT"
rpm -q qubes-core-dom0 xen-runtime; xl info | grep -E 'xen_version'
qvm-create -q -C AppVM -t $NT -l red --prop provides_network=True --prop netvm= --prop qrexec_timeout=900 --prop memory=600 --prop maxmem=600 $NET
qvm-service $NET network-manager on
qvm-create -q -C AppVM -t $BASET -l red --prop netvm=$NET --prop qrexec_timeout=900 --prop memory=400 --prop maxmem=400 $CL
qvm-start -q $NET && qvm-start -q $CL || { echo START_FAILED; exit 1; }
say "package and files under test"
r $NET 'rpm -q qubes-core-agent-networking qubes-core-agent-network-manager NetworkManager nftables dnsmasq; uname -r; sha256sum /etc/qubes/qubes-ipv4.nft /etc/qubes/qubes-ipv6.nft /usr/lib/qubes/qubes-nmhook 2>/dev/null || sha256sum $(rpm -ql qubes-core-agent-networking qubes-core-agent-network-manager | grep -E "qubes-ipv[46].nft|qubes-nmhook$"); nft list chain ip qubes forward'

say "set up emulated interfaces inside $NET"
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
ip link add br-l4 type bridge; ip addr add 10.88.0.1/24 dev br-l4; ip link set br-l4 up
ip netns add ctr; ip link add ctr0 type veth peer name ctr1; ip link set ctr0 master br-l4; ip link set ctr0 up; ip link set ctr1 netns ctr
ip netns exec ctr sh -c "ip addr add 10.88.0.2/24 dev ctr1; ip link set ctr1 up; ip route add default via 10.88.0.1"
sysctl -q net.ipv4.ip_forward; for i in isp0 wl0 tun9 br-l4; do echo "$i group $(cat /sys/class/net/$i/netdev_group)"; done'

probe() { # $1 label, $2 src netns, $3 dst ip, $4 dst netns, $5 dst iface
  local out
  out=$(r $NET "ip netns exec $4 nft 'add table ip e2eprobe; flush table ip e2eprobe; add chain ip e2eprobe in { type filter hook input priority 0; policy accept; }; add rule ip e2eprobe in iifname \"$5\" ip daddr $3 icmp type echo-request counter'; ip netns exec $2 ping -c 4 -i 0.5 -W 1 $3 | grep 'packets transmitted'; n=\$(ip netns exec $4 nft list chain ip e2eprobe in | sed -n 's/.*packets \([0-9]*\).*/\1/p' | head -1); echo \"requests seen at destination: \${n:-0}\"")
  printf '%-62s %s\n' "$1" "$(echo $out | tr '\n' ' ')"
}
say "unsolicited forwarding from uplinks (attack side)"
r $NET 'ip netns exec isp ip route add 10.200.0.0/24 via 192.0.2.1; ip netns exec isp ip route add 198.51.100.0/24 via 192.0.2.1'
probe "uplink(isp0) -> VPN/inner iface 10.200.0.2:" isp 10.200.0.2 vpn tun9p
probe "uplink(isp0) -> second NIC (wifi) 198.51.100.2:" isp 198.51.100.2 wifi wl1
probe "uplink(isp0) -> docker bridge 10.88.0.2:" isp 10.88.0.2 ctr ctr1

say "regression: allowed forwarding"
probe "docker bridge container -> uplink 192.0.2.2:" ctr 192.0.2.2 isp isp1
CLIP=$(qvm-prefs $CL ip)
out=$(r $CL "ping -c 4 -i 0.5 -W 1 192.0.2.2 | grep 'packets transmitted'"); printf '%-62s %s\n' "downstream qube $CLIP -> uplink 192.0.2.2:" "$out"
r $NET 'nft insert rule ip qubes custom-forward ip saddr 192.0.2.2 ip daddr 10.200.0.2 accept'
probe "custom-forward rule uplink -> 10.200.0.2 (explicit allow):" isp 10.200.0.2 vpn tun9p
r $NET 'nft flush chain ip qubes custom-forward'

say "regression: NetworkManager shared (hotspot) connection on a veth"
r $NET 'ip netns add hsc; ip link add hs0 type veth peer name hs1; ip link set hs1 netns hsc; ip link set hs0 up
nmcli dev set hs0 managed yes; sleep 2
nmcli -w 30 con add type ethernet ifname hs0 con-name l4hs ipv4.method shared ipv4.addresses 10.42.9.1/24 ipv6.method disabled >/dev/null
nmcli -w 30 con up l4hs >/dev/null 2>&1; sleep 4
nmcli -t -f GENERAL.STATE,IP4.ADDRESS dev show hs0
echo "hs0 group after up: $(cat /sys/class/net/hs0/netdev_group)"
ip netns exec hsc sh -c "ip addr add 10.42.9.2/24 dev hs1; ip link set hs1 up; ip route add default via 10.42.9.1"'
probe "hotspot client 10.42.9.2 -> uplink 192.0.2.2:" hsc 192.0.2.2 isp isp1
r $NET 'nmcli -w 30 con down l4hs >/dev/null 2>&1; sleep 3; echo "hs0 group after down: $(cat /sys/class/net/hs0/netdev_group)"; nmcli con delete l4hs >/dev/null'
r $NET 'echo "[forward chain counters]"; nft list chain ip qubes forward | grep -E "policy|counter|iif"; systemctl is-active qubes-iptables qubes-network NetworkManager; journalctl -b --no-pager -o cat | grep -iE "nmhook|qubes-iptables" | grep -iE "error|fail" | head -5; echo "(journal errors end)"'
for vm in $CL $NET; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
say "end $LABEL"
