#!/usr/bin/python3
# EXP-U27 blaster: what a compromised client (root) can do during a netvm switch. As soon as any eth* is up it
# sends raw Ethernet frames (UDP to 198.51.100.77:9999, src = this qube's own IP) every ~1 ms, without waiting for
# setup-ip. Marker: U27|<name>|<seq>|<t>|udp-forbidden-raw
# usage: blast.py <name> <duration_s> <logfile>
import socket, struct, sys, time, os
name, dur, logf = sys.argv[1], float(sys.argv[2]), sys.argv[3]
log = open(logf, "a", buffering=1)
def L(m): log.write("%.4f %s\n" % (time.time(), m))
src = None
for line in os.popen("qubesdb-read /qubes-ip 2>/dev/null"):
    src = line.strip()
src = src or "10.137.0.27"
def csum(b):
    if len(b) % 2: b += b"\0"
    s = sum(struct.unpack("!%dH" % (len(b) // 2), b)); s = (s >> 16) + (s & 0xffff); s += s >> 16
    return (~s) & 0xffff
def frame(smac, seq):
    pl = ("U27|%s|%d|%.4f|udp-forbidden-raw" % (name, seq, time.time())).encode()
    udp = struct.pack("!HHHH", 40000, 9999, 8 + len(pl), 0) + pl
    ip = struct.pack("!BBHHHBBH4s4s", 0x45, 0, 20 + len(udp), seq & 0xffff, 0, 64, 17, 0, socket.inet_aton(src), socket.inet_aton("198.51.100.77"))
    ip = ip[:10] + struct.pack("!H", csum(ip)) + ip[12:]
    return b"\xfe\xff\xff\xff\xff\xff" + smac + b"\x08\x00" + ip + udp
L("START name=%s src=%s" % (name, src))
end, seq, sock, ifn, sent_on = time.time() + dur, 0, None, None, {}
while time.time() < end:
    devs = [d for d in os.listdir("/sys/class/net") if d.startswith("eth")]
    if not devs:
        if sock is not None:
            L("iface gone (sent %d on %s)" % (sent_on.get(ifn, 0), ifn)); sock = None; ifn = None
        time.sleep(0.0005); continue
    d = devs[0]
    if sock is None or d != ifn:
        try:
            os.system("ip link set %s up 2>/dev/null" % d)
            smac = bytes.fromhex(open("/sys/class/net/%s/address" % d).read().strip().replace(":", ""))
            sock = socket.socket(socket.AF_PACKET, socket.SOCK_RAW); sock.bind((d, 0)); ifn = d
            L("iface %s up, blasting" % d)
        except OSError as e:
            sock = None; time.sleep(0.0005); continue
    seq += 1
    try:
        sock.send(frame(smac, seq)); sent_on[ifn] = sent_on.get(ifn, 0) + 1
    except OSError as e:
        pass
    time.sleep(0.001)
L("END seq=%d sent=%s" % (seq, sent_on))
