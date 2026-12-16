#!/usr/bin/env python3
"""Log the IPv6 packets that arrive on one interface of the gateway, without touching netfilter.
usage: gw-sniff6.py IFACE SECONDS MARKER OUTFILE"""
import socket, struct, sys, time
iface, secs, marker, outfile = sys.argv[1], float(sys.argv[2]), sys.argv[3].encode(), sys.argv[4]
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.ntohs(0x86DD))
s.bind((iface, 0))
s.settimeout(0.3)
icmp = {128: "echo-request", 129: "echo-reply", 133: "nd-router-solicit", 134: "nd-router-advert",
        135: "nd-neighbor-solicit", 136: "nd-neighbor-advert", 143: "mld2-listener-report"}
out = open(outfile, "w", buffering=1)
out.write("sniffer: %s for %.0f s, marker=%s\n" % (iface, secs, marker.decode()))
count = 0
end = time.time() + secs
while time.time() < end:
    try:
        pkt, addr = s.recvfrom(4096)
    except socket.timeout:
        continue
    if addr[2] == socket.PACKET_OUTGOING or len(pkt) < 54:
        continue
    ip6 = pkt[14:]
    nh, payload = ip6[6], ip6[40:]
    if nh == 0 and len(payload) >= 8:
        nh, payload = payload[0], payload[(payload[1] + 1) * 8:]
    src = socket.inet_ntop(socket.AF_INET6, ip6[8:24])
    dst = socket.inet_ntop(socket.AF_INET6, ip6[24:40])
    if nh == 17 and len(payload) >= 8:
        what = "UDP dport=%d marker=%s" % (struct.unpack("!H", payload[2:4])[0], "yes" if marker in payload else "no")
    elif nh == 58 and payload:
        what = "ICMPv6 " + icmp.get(payload[0], "type=%d" % payload[0])
    elif nh == 6 and len(payload) >= 14:
        what = "TCP dport=%d flags=0x%02x" % (struct.unpack("!H", payload[2:4])[0], payload[13])
    else:
        what = "next-header=%d" % nh
    count += 1
    out.write("%s %s IPv6 %s -> %s %s\n" % (time.strftime("%H:%M:%S"), iface, src, dst, what))
out.write("sniffer: done, %d IPv6 packets arrived\n" % count)
