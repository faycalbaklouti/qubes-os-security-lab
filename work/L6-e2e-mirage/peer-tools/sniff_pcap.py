#!/usr/bin/env python3
"""Raw AF_PACKET sniffer writing standard libpcap + human-readable IPv4 summary."""
import socket
import struct
import sys
import time

iface = sys.argv[1]       # e.g. "any" or "eth0" or "tun0"
duration = float(sys.argv[2])
pcap_path = sys.argv[3]
txt_path = sys.argv[4]

ETH_P_ALL = 0x0003
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(ETH_P_ALL))
if iface != "any":
    s.bind((iface, 0))
s.settimeout(0.25)

# DLT_EN10MB = 1, or DLT_RAW = 101 for tun
is_tun = iface.startswith("tun")
linktype = 101 if is_tun else 1

pkts = []
lines = []
deadline = time.monotonic() + duration

def parse_dns_qname(buf: bytes) -> str:
    if len(buf) < 12:
        return ""
    off = 12
    labels = []
    while off < len(buf):
        ln = buf[off]
        if ln == 0:
            break
        if (ln & 0xc0) != 0 or off + 1 + ln > len(buf):
            break
        labels.append(buf[off + 1:off + 1 + ln].decode("ascii", "replace"))
        off += 1 + ln
    return ".".join(labels)

while time.monotonic() < deadline:
    try:
        raw, addr = s.recvfrom(65535)
    except socket.timeout:
        continue
    if iface == "any" and addr[0] == "lo":
        continue
    ts = time.time()
    pkts.append((ts, raw))
    ip_off = 0 if is_tun else 14
    if not is_tun and len(raw) >= 14:
        eth_proto, = struct.unpack("!H", raw[12:14])
        if eth_proto != 0x0800:
            continue
    if len(raw) < ip_off + 20:
        continue
    iph = raw[ip_off:]
    ver_ihl = iph[0]
    if (ver_ihl >> 4) != 4:
        continue
    ihl = (ver_ihl & 0x0f) * 4
    tot_len, ip_id, frag_word, ttl, proto = struct.unpack("!HHHBB", iph[2:10])
    src = socket.inet_ntoa(iph[12:16])
    dst = socket.inet_ntoa(iph[16:20])
    mf = 1 if (frag_word & 0x2000) else 0
    frag_off = (frag_word & 0x1fff) * 8
    l4 = iph[ihl:tot_len]
    desc = f"proto={proto}"
    if frag_off > 0:
        desc += f" FRAG(off={frag_off},mf={mf},len={len(l4)})"
    elif proto == 17 and len(l4) >= 8:
        sp, dp, ulen = struct.unpack("!HHH", l4[:6])
        extra = ""
        if dp == 53 or sp == 53:
            extra = f" dns_q={parse_dns_qname(l4[8:])!r}"
        desc = f"UDP {sp}->{dp} ulen={ulen} mf={mf}{extra}"
    elif proto == 6 and len(l4) >= 14:
        sp, dp = struct.unpack("!HH", l4[:4])
        flags = l4[13]
        desc = f"TCP {sp}->{dp} flags=0x{flags:02x} mf={mf}"
    elif proto == 1 and len(l4) >= 4:
        ity, icd = l4[0], l4[1]
        desc = f"ICMP type={ity} code={icd} pay={len(l4)} mf={mf}"
    lines.append(f"{ts:.3f} {addr[0]} {src} -> {dst} ip_id=0x{ip_id:04x} tot={tot_len} {desc}")

with open(pcap_path, "wb") as f:
    f.write(struct.pack("<IHHiIII", 0xa1b2c3d4, 2, 4, 0, 0, 65535, linktype))
    for ts, raw in pkts:
        sec = int(ts)
        usec = int((ts - sec) * 1_000_000)
        f.write(struct.pack("<IIII", sec, usec, len(raw), len(raw)))
        f.write(raw)

with open(txt_path, "w") as f:
    f.write("\n".join(lines) + ("\n" if lines else ""))
print(f"captured {len(pkts)} raw frames ({len(lines)} IPv4) -> {pcap_path}")
