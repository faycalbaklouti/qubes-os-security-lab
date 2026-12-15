#!/bin/bash
# Usage: exthdr-check.sh <vif-route-qubes> <81-qubes.conf.optional>
# netvm side = container root netns with interface vif9.0 (veth), "appvm" = netns appvm.
set -u
script="$1"; conf="$2"
vif=vif9.0 command=online
ip netns add appvm
ip link add "$vif" type veth peer name eth0 netns appvm
qubesdb_read_bool () { return 0; }
block=$(awk "/^# Harden against various attacks/{p=1} p{print} p&&/^fi\$/{exit}" "$script")
block=${block//\/etc\/sysctl.d\/81-qubes.conf.optional/$conf}
eval "$block"
echo "netvm: max_hbh_length=$(cat /proc/sys/net/ipv6/max_hbh_length) max_dst_opts_length=$(cat /proc/sys/net/ipv6/max_dst_opts_length)"
ip addr add fd00::1/64 dev "$vif" nodad; ip link set "$vif" up
ip -n appvm addr add fd00::2/64 dev eth0 nodad; ip -n appvm link set eth0 up; ip -n appvm link set lo up
sleep 1
python3 - <<'PY' &
import socket
s=socket.socket(socket.AF_INET6, socket.SOCK_DGRAM); s.bind(("fd00::1",5000)); s.settimeout(4)
got=[]
try:
    while True:
        d,_=s.recvfrom(100); got.append(d.decode())
except socket.timeout: pass
print("netvm received:", sorted(got))
PY
sleep 0.5
ip netns exec appvm python3 - <<'PY'
import socket
padn=bytes([0,0,1,4,0,0,0,0])  # next-hdr placeholder, hdr-ext-len 0, PadN(4)
for name,opt in (("plain",None),("dstopts",socket.IPV6_DSTOPTS),("hopopts",socket.IPV6_HOPOPTS)):
    s=socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
    if opt: s.setsockopt(socket.IPPROTO_IPV6, opt, padn)
    s.sendto(name.encode(), ("fd00::1",5000)); s.close()
print("appvm sent: plain dstopts hopopts")
PY
wait
