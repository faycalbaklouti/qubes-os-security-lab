#!/usr/bin/python3
# throwaway lab: send one IPv6 Router Advertisement (prefix 2001:db8:f5::/64) to ff02::1 on the given vif
import socket, struct, sys
ifname = sys.argv[1]
s = socket.socket(socket.AF_INET6, socket.SOCK_RAW, socket.IPPROTO_ICMPV6)
s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_MULTICAST_HOPS, 255)
s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_UNICAST_HOPS, 255)
ra = struct.pack("!BBHBBHII", 134, 0, 0, 64, 0, 1800, 0, 0)
pio = struct.pack("!BBBBIII", 3, 4, 64, 0xC0, 86400, 14400, 0) + socket.inet_pton(socket.AF_INET6, "2001:db8:f5::")
idx = socket.if_nametoindex(ifname)
for _ in range(3):
    s.sendto(ra + pio, ("ff02::1", 0, 0, idx))
print("sent 3 RA on", ifname)
