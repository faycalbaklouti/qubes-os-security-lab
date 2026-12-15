#!/usr/bin/python3 -u
"""start-up-and-shutdown sniffer, runs as root in the upstream qube (the firewall qube's net qube).

Based on the earlier-proof sniffer. It reads every frame that arrives from a
downstream qube (interface vif*) on an AF_PACKET socket, which sees packets
before netfilter, so a packet counts as "got through the firewall qube" as soon
as it reaches this qube. One line per probe packet; other IPv4 packets are
summed per second and protocol ("other" lines), for the stress test.

line: <wall clock here> <boottime here> <interface> <kind> <src:port>dst:port> [payload]
"""
import socket
import struct
import sys
import time

s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(3))  # ETH_P_ALL
out = sys.stdout
out.write("start wall=%.3f boot=%.3f\n" % (time.time(), time.clock_gettime(time.CLOCK_BOOTTIME)))
out.flush()
other = {}
other_sec = int(time.time())
while True:
    frame, addr = s.recvfrom(65535)
    ifname, proto, pkttype = addr[0], addr[1], addr[2]
    if not ifname.startswith("vif") or pkttype == 4:  # 4 = PACKET_OUTGOING
        continue
    now = time.time()
    if int(now) != other_sec and other:
        for (ifn, ipp), n in sorted(other.items()):
            out.write("%.3f other %s proto=%d count=%d sec=%d\n" % (now, ifn, ipp, n, other_sec))
        out.flush()
        other = {}
    other_sec = int(now)
    if proto != 0x0800 or len(frame) < 34:
        continue
    ihl = (frame[14] & 15) * 4
    ipproto = frame[23]
    src = socket.inet_ntoa(frame[26:30])
    dst = socket.inet_ntoa(frame[30:34])
    l4 = 14 + ihl
    line = None
    if ipproto == 17 and len(frame) >= l4 + 8:
        sport, dport = struct.unpack("!HH", frame[l4:l4 + 4])
        payload = frame[l4 + 8:]
        if payload.startswith(b"O352 "):
            line = "udp %s:%d>%s:%d %s" % (src, sport, dst, dport, payload.decode("ascii", "replace"))
    elif ipproto == 6 and len(frame) >= l4 + 14:
        sport, dport = struct.unpack("!HH", frame[l4:l4 + 4])
        flags = frame[l4 + 13]
        if dst == "198.51.100.77" and dport == 80 and flags & 0x02 and not flags & 0x10:
            line = "tcpsyn %s:%d>%s:%d" % (src, sport, dst, dport)
    if line is None:
        other[(ifname, ipproto)] = other.get((ifname, ipproto), 0) + 1
        continue
    out.write("%.3f %.3f %s %s\n" % (now, time.clock_gettime(time.CLOCK_BOOTTIME), ifname, line))
    out.flush()
