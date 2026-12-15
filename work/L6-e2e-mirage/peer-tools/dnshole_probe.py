#!/usr/bin/env python3
"""Client-side end-to-end probe for palainp/qubes-mirage-dnshole#13."""
import random
import socket
import struct
import subprocess
import sys
import time

dns_ip = sys.argv[1]        # e.g. 10.139.1.1
http_target = sys.argv[2]   # e.g. 93.184.215.14 or upstream IP
spoof_ip = sys.argv[3]      # e.g. 10.137.0.250

def build_dns_query(qname: str, txid: int = None) -> bytes:
    if txid is None:
        txid = random.randint(1, 65534)
    hdr = struct.pack("!HHHHHH", txid, 0x0100, 1, 0, 0, 0)
    q = b"".join(bytes([len(lbl)]) + lbl.encode() for lbl in qname.strip(".").split(".")) + b"\x00"
    return hdr + q + struct.pack("!HH", 1, 1)

def parse_dns_a_answers(resp: bytes):
    if len(resp) < 12:
        return "SHORT", []
    txid, flags, qd, an, ns, ar = struct.unpack("!HHHHHH", resp[:12])
    rcode = flags & 0x0f
    off = 12
    for _ in range(qd):
        while off < len(resp) and resp[off] != 0:
            if (resp[off] & 0xc0) == 0xc0:
                off += 2
                break
            off += 1 + resp[off]
        else:
            off += 1
        off += 4
    addrs = []
    for _ in range(an):
        if off >= len(resp):
            break
        if (resp[off] & 0xc0) == 0xc0:
            off += 2
        else:
            while off < len(resp) and resp[off] != 0:
                off += 1 + resp[off]
            off += 1
        if off + 10 > len(resp):
            break
        rtype, rclass, ttl, rdlen = struct.unpack("!HHIH", resp[off:off + 10])
        off += 10
        rdata = resp[off:off + rdlen]
        off += rdlen
        if rtype == 1 and rdlen == 4:
            addrs.append(socket.inet_ntoa(rdata))
    return f"rcode={rcode} an={an}", addrs

def udp_query(qname: str, bind_port: int = 0, sock: socket.socket = None):
    own = sock is None
    if own:
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        sock.settimeout(3.0)
        if bind_port:
            sock.bind(("0.0.0.0", bind_port))
    try:
        q = build_dns_query(qname)
        sock.sendto(q, (dns_ip, 53))
        resp, _ = sock.recvfrom(4096)
        meta, addrs = parse_dns_a_answers(resp)
        return f"OK({meta} addrs={addrs})"
    except Exception as e:
        return f"ERR({type(e).__name__}: {e})"
    finally:
        if own:
            sock.close()

print("1_fresh_allowed_example_com:", udp_query("example.com"))
print("2_fresh_blocked_direct:", udp_query("blocked.example.test"))

# Bug 1: Reuse exact same UDP source port after an allowed query -> NAT cache hit bypasses DNS filter on stock!
reuse = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
reuse.settimeout(3.0)
reuse.bind(("0.0.0.0", 53111))
r1 = udp_query("example.com", sock=reuse)
r2 = udp_query("tracker.example.com", sock=reuse)
reuse.close()
print("3a_sport53111_allowed_first:", r1)
print("3b_sport53111_blocked_reused:", r2)

# Bug 2: Spoofed source IPv4 packet on eth0 toward dns_ip:53 for blocked domain
def ip_csum(b: bytes) -> int:
    if len(b) % 2:
        b += b"\x00"
    s = sum(struct.unpack(f"!{len(b)//2}H", b))
    while s >> 16:
        s = (s & 0xffff) + (s >> 16)
    return (~s) & 0xffff

raw_s = socket.socket(socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_RAW)
dns_pay = build_dns_query("spoofed.tracker.example.com", txid=0x4242)
udp_len = 8 + len(dns_pay)
udp_hdr = struct.pack("!HHHH", 54444, 53, udp_len, 0)  # UDP checksum 0 valid in IPv4
ip_tot = 20 + udp_len
ip_hdr = struct.pack(
    "!BBHHHBBH4s4s",
    0x45, 0, ip_tot, 0x1337, 0, 64, socket.IPPROTO_UDP, 0,
    socket.inet_aton(spoof_ip), socket.inet_aton(dns_ip)
)
ip_hdr = ip_hdr[:10] + struct.pack("!H", ip_csum(ip_hdr)) + ip_hdr[12:]
raw_s.sendto(ip_hdr + udp_hdr + dns_pay, (dns_ip, 0))
raw_s.close()
time.sleep(0.4)
print(f"4_sent_spoofed_src_{spoof_ip}_to_{dns_ip}: sent {ip_tot}B")

# Bug 3: TCP/53 connection attempt (dropped on head)
ts = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
ts.settimeout(2.0)
try:
    ts.connect((dns_ip, 53))
    q = build_dns_query("tracker.example.com")
    ts.sendall(struct.pack("!H", len(q)) + q)
    r = ts.recv(1024)
    print("5_tcp53_query: CONNECTED_LEN", len(r))
except Exception as e:
    print(f"5_tcp53_query: BLOCKED({type(e).__name__})")
finally:
    ts.close()

# Regression: normal TCP HTTP or ICMP ping to upstream target
rc = subprocess.call(["ping", "-c", "2", "-W", "2", http_target], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
print(f"6_regression_ping_{http_target}: rc={rc}")
