#!/bin/bash
# Network-namespace model of a Qubes 4.3 ProxyVM ("vpn") between a downstream
# AppVM ("app") and its upstream NetVM ("net"). Loads the pristine upstream
# qubes-core-agent-linux nft rules (qubes-ipv4.nft, qubes-ipv6.nft,
# qubes-antispoof.nft) and the interface groups used by vif-route-qubes
# (vif* = group 2, eth0 = group 1). A veth pair "tun0" <-> "srv" stands in for
# the VPN tunnel. Usage: topo.sh up|down <prefix> <nftdir> [ipv6=1|0]
set -eu
cmd=$1 P=$2 NFT=${3:-} V6=${4:-1}
A=${P}app V=${P}vpn N=${P}net S=${P}srv
x() { ip netns exec "$@"; }

if [ "$cmd" = down ]; then
    for n in $A $V $N $S; do ip netns del "$n" 2>/dev/null || true; done
    exit 0
fi

for n in $A $V $N $S; do ip netns add "$n"; x "$n" ip link set lo up; done

# app <-> vpn (vif5.0, group 2)
ip link add eth0 netns $A type veth peer name vif5.0 netns $V
x $A ip addr add 10.137.0.10/24 dev eth0
x $A ip link set eth0 up
x $A ip route add default via 10.137.0.1
x $V ip addr add 10.137.0.1/24 dev vif5.0
x $V ip link set vif5.0 group 2 up
if [ "$V6" = 1 ]; then
    x $A ip addr add fd09:24ef:4179::a89:a/64 dev eth0 nodad
    x $A ip -6 route add default via fd09:24ef:4179::1
    x $V ip addr add fd09:24ef:4179::1/64 dev vif5.0 nodad
fi

# vpn eth0 (group 1) <-> net
ip link add eth0 netns $V type veth peer name eth0 netns $N
x $V ip addr add 10.138.5.10/24 dev eth0
x $V ip link set eth0 group 1 up
x $V ip route add default via 10.138.5.1
x $N ip addr add 10.138.5.1/24 dev eth0
x $N ip link set eth0 up
x $N ip addr add 203.0.113.1/32 dev lo
if [ "$V6" = 1 ]; then
    x $V ip addr add fd09:24ef:4179:1::a/64 dev eth0 nodad
    x $V ip -6 route add default via fd09:24ef:4179:1::1
    x $N ip addr add fd09:24ef:4179:1::1/64 dev eth0 nodad
    x $N ip addr add <public-ip>/128 dev lo
fi

# fake tunnel: vpn tun0 <-> srv tun0 (addresses set by the VPN up script)
ip link add tun0 netns $V type veth peer name tun0 netns $S
x $S ip addr add 10.8.0.1/24 dev tun0
x $S ip addr add 203.0.113.1/32 dev lo
x $S ip link set tun0 up

x $V sysctl -qw net.ipv4.ip_forward=1
if [ "$V6" = 1 ]; then
    x $V sysctl -qw net.ipv6.conf.all.forwarding=1
else
    x $V sysctl -qw net.ipv6.conf.all.disable_ipv6=1
fi

x $V nft -f "$NFT/qubes-ipv4.nft"
if [ "$V6" = 1 ]; then
    x $V nft -f "$NFT/qubes-ipv6.nft"
else
    x $V nft -f "$NFT/qubes-ipv6-disabled.nft"
fi
x $V nft -f "$NFT/qubes-antispoof.nft"
x $V nft "add element ip qubes allowed { \"vif5.0\" . 10.137.0.10 }
add element ip qubes downstream { 10.137.0.10 }"
if [ "$V6" = 1 ]; then
    x $V nft "add element ip6 qubes allowed { \"vif5.0\" . fd09:24ef:4179::a89:a }
add element ip6 qubes downstream { fd09:24ef:4179::a89:a }"
fi
