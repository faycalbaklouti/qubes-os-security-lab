#!/bin/bash
# Send IPv4 and IPv6 test traffic from the downstream "app" namespace and count
# packets that leave the ProxyVM's eth0 towards the test destinations in
# cleartext (tcpdump on vpn:eth0) and packets that go into the tunnel (srv:tun0).
# Usage: probe.sh <prefix> <state-label> <logdir> [ipv6=1|0]
set -u
P=$1 L=$2 D=$3 V6=${4:-1}
x() { ip netns exec "$@"; }
F='dst host 203.0.113.1 or dst host 2001:db8::1'
x ${P}vpn tcpdump -i eth0 -n -U -w "$D/$L.eth0.pcap" "$F" 2>/dev/null &
t1=$!
x ${P}srv tcpdump -i tun0 -n -U -w "$D/$L.tun0.pcap" "$F" 2>/dev/null &
t2=$!
sleep 1.5
x ${P}app ping -n -c 3 -i 0.2 -W 1 203.0.113.1 >/dev/null 2>&1
x ${P}app bash -c 'for i in 1 2 3; do echo leak4 > /dev/udp/203.0.113.1/5353; done' 2>/dev/null
if [ "$V6" = 1 ]; then
    x ${P}app ping -6 -n -c 3 -i 0.2 -W 1 2001:db8::1 >/dev/null 2>&1
    x ${P}app bash -c 'for i in 1 2 3; do echo leak6 > /dev/udp/2001:db8::1/5353; done' 2>/dev/null
fi
sleep 1
kill $t1 $t2; wait $t1 $t2 2>/dev/null
c4=$(tcpdump -n -r "$D/$L.eth0.pcap" 2>/dev/null | grep -c ' IP ')
c6=$(tcpdump -n -r "$D/$L.eth0.pcap" 2>/dev/null | grep -c ' IP6 ')
t4=$(tcpdump -n -r "$D/$L.tun0.pcap" 2>/dev/null | grep -c ' IP ')
t6=$(tcpdump -n -r "$D/$L.tun0.pcap" 2>/dev/null | grep -c ' IP6 ')
echo "[$L] eth0_cleartext_ipv4=$c4 eth0_cleartext_ipv6=$c6 tunnel_ipv4=$t4 tunnel_ipv6=$t6"
tcpdump -n -r "$D/$L.eth0.pcap" 2>/dev/null | sed "s/^/    [$L eth0] /" | head -12
