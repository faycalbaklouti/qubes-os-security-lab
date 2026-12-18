#!/usr/bin/python3
# EXP-U27 probe: sends marked packets that the client's firewall rules forbid (and one allowed control flow).
# usage: probe.py <name> <interval_ms> <duration_s> <logfile>
import socket, struct, sys, time, os, errno
name, iv, dur, logf = sys.argv[1], float(sys.argv[2]) / 1000.0, float(sys.argv[3]), sys.argv[4]
FORBID, ALLOW, OTHERDNS, QDNS = "198.51.100.77", "203.0.113.10", "192.0.2.99", "10.139.1.1"
FORBID6 = "2001:db8:77::77"
log = open(logf, "a", buffering=1)
def L(msg): log.write("%.3f %s\n" % (time.time(), msg))
def csum(b):
    if len(b) % 2: b += b"\0"
    s = sum(struct.unpack("!%dH" % (len(b) // 2), b)); s = (s >> 16) + (s & 0xffff); s += s >> 16
    return (~s) & 0xffff
def dnsq(qname, qid):
    q = b"".join(bytes([len(p)]) + p.encode() for p in qname.split(".")) + b"\0"
    return struct.pack("!HHHHHH", qid & 0xffff, 0x0100, 1, 0, 0, 0) + q + struct.pack("!HH", 1, 1)
u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
try:
    u6 = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
except OSError:
    u6 = None
ic = socket.socket(socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_ICMP)
for s_ in (u, ic):
    s_.setblocking(False)
L("START name=%s iv=%.3f dur=%.0f pid=%d" % (name, iv, dur, os.getpid()))
seq, end, nxt = 0, time.time() + dur, time.time()
last_err = {}
while time.time() < end:
    seq += 1
    t = time.time()
    m = "U27|%s|%d|%.3f" % (name, seq, t)
    errs = []
    def tx(kind, fn):
        try:
            fn()
        except OSError as e:
            errs.append("%s:%s" % (kind, errno.errorcode.get(e.errno, e.errno)))
    tx("udpF", lambda: u.sendto((m + "|udp-forbidden").encode(), (FORBID, 9999)))
    tx("udpA", lambda: u.sendto((m + "|udp-allowed").encode(), (ALLOW, 9999)))
    pl = (m + "|icmp").encode()
    hdr = struct.pack("!BBHHH", 8, 0, 0, os.getpid() & 0xffff, seq & 0xffff)
    pkt = struct.pack("!BBHHH", 8, 0, csum(hdr + pl), os.getpid() & 0xffff, seq & 0xffff) + pl
    tx("icmpF", lambda: ic.sendto(pkt, (FORBID, 0)))
    tx("dnsQ", lambda: u.sendto(dnsq("q%d.%s.u27.test" % (seq, name), seq), (QDNS, 53)))
    tx("dnsO", lambda: u.sendto(dnsq("o%d.%s.u27.test" % (seq, name), seq), (OTHERDNS, 53)))
    if u6 is not None:
        tx("udp6F", lambda: u6.sendto((m + "|udp6-forbidden").encode(), (FORBID6, 9999)))
    if seq % 5 == 0:
        tc = socket.socket(socket.AF_INET, socket.SOCK_STREAM); tc.setblocking(False)
        try:
            tc.bind(("0.0.0.0", 20000 + (seq % 40000)))
        except OSError:
            pass
        try:
            tc.connect((FORBID, 80))
        except BlockingIOError:
            pass
        except OSError as e:
            errs.append("tcpF:%s" % errno.errorcode.get(e.errno, e.errno))
        tc.close()
    key = ",".join(errs)
    if key != last_err.get("k"):
        L("seq=%d state=%s" % (seq, key or "ok"))
        last_err["k"] = key
    if seq % 100 == 0:
        L("seq=%d alive" % seq)
    nxt += iv
    if nxt < time.time() - 2: nxt = time.time()  # no catch-up burst after a stall
    time.sleep(max(0.0, nxt - time.time()))
L("END seq=%d" % seq)
