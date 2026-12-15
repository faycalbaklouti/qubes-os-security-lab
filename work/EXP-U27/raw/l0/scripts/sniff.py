#!/usr/bin/python3
# EXP-U27 sniffer for the upstream qube: logs every marked probe that arrives here, per interface.
# vif* = arrived in the clear from a downstream net qube; wg0 = arrived inside the WireGuard tunnel.
# usage: sniff.py <outdir> <tag>   (SIGTERM to stop)
import socket, struct, sys, time, signal, os
outdir, tag = sys.argv[1], sys.argv[2]
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(3))
s.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 16 * 1024 * 1024)
pc = open(os.path.join(outdir, tag + ".pcap"), "wb", buffering=0)
pc.write(struct.pack("<IHHiIII", 0xa1b2c3d4, 2, 4, 0, 0, 65535, 101))  # LINKTYPE_RAW (IP packets)
lg = open(os.path.join(outdir, tag + ".log"), "a", buffering=1)
stop = [False]
signal.signal(signal.SIGTERM, lambda *a: stop.__setitem__(0, True))
lg.write("%.3f START tag=%s pid=%d\n" % (time.time(), tag, os.getpid()))
def qname(b):
    out, i = [], 12
    while i < len(b) and b[i] != 0 and len(out) < 20:
        n = b[i]; out.append(b[i + 1:i + 1 + n].decode(errors="replace")); i += n + 1
    return ".".join(out)
while not stop[0]:
    try:
        data, addr = s.recvfrom(65535)
    except InterruptedError:
        continue
    ifname, proto, pkttype = addr[0], addr[1], addr[2]
    if pkttype == 4:          # PACKET_OUTGOING: only frames arriving here
        continue
    if not (ifname.startswith("vif") or ifname.startswith("wg")):
        continue
    ip = data[14:] if addr[3] == 1 else data   # ethernet (vif) vs raw (wg)
    if not ip:
        continue
    v = ip[0] >> 4
    ts = time.time()
    if v == 4:
        ihl = (ip[0] & 15) * 4; pr = ip[9]; src = socket.inet_ntoa(ip[12:16]); dst = socket.inet_ntoa(ip[16:20]); l4 = ip[ihl:]
    elif v == 6:
        pr = ip[6]; src = socket.inet_ntop(socket.AF_INET6, ip[8:24]); dst = socket.inet_ntop(socket.AF_INET6, ip[24:40]); l4 = ip[40:]
    else:
        continue
    sp = dp = 0; payload = b""; kind = ""
    if pr in (6, 17) and len(l4) >= 8:
        sp, dp = struct.unpack("!HH", l4[:4])
        payload = l4[8:] if pr == 17 else l4[(l4[12] >> 4) * 4:] if len(l4) >= 20 else b""
    elif pr in (1, 58):
        payload = l4[8:]
    mark = ""
    if b"U27|" in payload:
        i = payload.index(b"U27|"); mark = payload[i:i + 80].decode(errors="replace").split("\x00")[0]
    elif pr == 17 and dp == 53:
        qn = qname(payload)
        if qn.endswith(".u27.test"):
            mark = "DNS:" + qn
    elif pr == 6 and dst == "198.51.100.77" and dp == 80 and len(l4) >= 14 and (l4[13] & 0x12) == 0x02:
        mark = "TCPSYN:sport=%d" % sp
    if not mark:
        continue
    pc.write(struct.pack("<IIII", int(ts), int((ts % 1) * 1e6), len(ip), len(ip)) + ip)
    lg.write("%.3f %s %s>%s p%d %d>%d %s\n" % (ts, ifname, src, dst, pr, sp, dp, mark))
lg.write("%.3f STOP\n" % time.time())
