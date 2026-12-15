#!/usr/bin/python3 -u
"""start-up-and-shutdown client-side stress, runs as root in the client qube.

Sends, for DURATION seconds, the kinds of traffic a compromised client can
produce towards its firewall qube: every IP protocol number, spoofed source
addresses, fragments, odd TCP flag combinations, thousands of distinct flows
(conntrack entries the firewall daemon parses when the client's rules change),
packets to the firewall qube's own address, odd DNS queries and raw Ethernet
frames (IPv6, ARP, unknown ethertype). It only reports how much it sent.

usage: stress.py DURATION
"""
import os
import random
import socket
import struct
import sys
import time

duration = float(sys.argv[1])
FORBIDDEN = "198.51.100.77"
ALLOWED = "203.0.113.10"
gw = None
for line in open("/proc/net/route"):
    f = line.split()
    if f[0] != "Iface" and f[1] == "00000000":
        gw = socket.inet_ntoa(struct.pack("<L", int(f[2], 16)))
        ifname = f[0]
src_ip = os.popen("ip -4 -o addr show dev %s" % ifname).read().split()[3].split("/")[0]
counts = {}


def bump(k, n=1):
    counts[k] = counts.get(k, 0) + n


def csum(b):
    if len(b) % 2:
        b += b"\0"
    s = sum(struct.unpack("!%dH" % (len(b) // 2), b))
    s = (s >> 16) + (s & 0xffff)
    s += s >> 16
    return ~s & 0xffff


def ip_hdr(src, dst, proto, payload_len, ident=0, frag=0):
    h = struct.pack("!BBHHHBBH4s4s", 0x45, 0, 20 + payload_len, ident, frag, 64, proto, 0,
                    socket.inet_aton(src), socket.inet_aton(dst))
    return h[:10] + struct.pack("!H", csum(h)) + h[12:]


raw = socket.socket(socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_RAW)
eth = socket.socket(socket.AF_PACKET, socket.SOCK_RAW)
eth.bind((ifname, 0))
gw_mac = bytes.fromhex("feffffffffff")
my_mac = open("/sys/class/net/%s/address" % ifname).read().strip()
my_mac = bytes.fromhex(my_mac.replace(":", ""))
end = time.time() + duration
rnd = 0
while time.time() < end:
    rnd += 1
    for proto in range(256):
        if proto in (6, 17):
            continue
        for dst in (FORBIDDEN, ALLOWED):
            pl = os.urandom(16)
            try:
                raw.sendto(ip_hdr(src_ip, dst, proto, len(pl), rnd) + pl, (dst, 0))
                bump("ipproto")
            except OSError:
                bump("ipproto-err")
    for spoof in ("10.137.0.250", "192.0.2.1", gw, "127.0.0.1"):
        pl = struct.pack("!HHHH", 4444, 53531, 8, 0)
        try:
            raw.sendto(ip_hdr(spoof, FORBIDDEN, 17, len(pl), rnd) + pl, (FORBIDDEN, 0))
            bump("spoofed")
        except OSError:
            bump("spoofed-err")
    for frag in (0x2000, 0x2001, 0x0001, 0x1fff, 0x4000 | 0x2000):
        pl = os.urandom(24)
        try:
            raw.sendto(ip_hdr(src_ip, FORBIDDEN, 17, len(pl), rnd, frag) + pl, (FORBIDDEN, 0))
            bump("fragment")
        except OSError:
            bump("fragment-err")
    u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        u.sendto(os.urandom(3000), (FORBIDDEN, 53531))
        bump("big-udp")
    except OSError:
        bump("big-udp-err")
    for dport in random.sample(range(1, 65535), 400):
        try:
            u.sendto(b"x", (ALLOWED, dport))
            u.sendto(b"x", (FORBIDDEN, dport))
            bump("udp-flows", 2)
        except OSError:
            bump("udp-flows-err")
    u.close()
    for flags in (0x00, 0x29, 0x03, 0x3f, 0x01, 0x04, 0x20):
        tcp = struct.pack("!HHLLBBHHH", random.randint(1024, 65535), random.choice((80, 443, 22)),
                          random.getrandbits(32), 0, 5 << 4, flags, 1024, 0, 0)
        for dst in (FORBIDDEN, ALLOWED, gw):
            try:
                raw.sendto(ip_hdr(src_ip, dst, 6, len(tcp), rnd) + tcp, (dst, 0))
                bump("tcp-flags")
            except OSError:
                bump("tcp-flags-err")
    for name in (b"\x3f" + b"a" * 63, b"\x05\xff\xfe\x00\x01\x02", b"\x00", b"\xc0\x0c"):
        q = struct.pack("!HHHHHH", random.getrandbits(16), 0x0100, 1, 0, 0, 0) + name + b"\x00\x00\x01\x00\x01"
        d = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        try:
            d.sendto(q, ("10.139.1.1", 53))
            bump("dns")
        except OSError:
            bump("dns-err")
        d.close()
    for ethertype, body in ((0x86dd, bytes([0x60, 0, 0, 0, 0, 8, 17, 64]) + os.urandom(32) + os.urandom(8)),
                            (0x0806, os.urandom(28)), (0x88b5, os.urandom(46)), (0x0800, os.urandom(10))):
        try:
            eth.send(gw_mac + my_mac + struct.pack("!H", ethertype) + body)
            bump("ethernet")
        except OSError:
            bump("ethernet-err")
    time.sleep(0.05)
print("rounds=%d gw=%s src=%s %s" % (rnd, gw, src_ip, " ".join("%s=%d" % kv for kv in sorted(counts.items()))))
