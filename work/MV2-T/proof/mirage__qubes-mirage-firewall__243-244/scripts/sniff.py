#!/usr/bin/python3
# Minimal capture (no tcpdump in the template): IPv4 frames on all interfaces
# whose source IP is the firewall qube's address towards this qube. Writes a pcap and
# prints one line per packet.  usage: sniff.py <src-ip> <seconds> <out.pcap>
import socket, struct, sys, time
src, secs, out = sys.argv[1], float(sys.argv[2]), sys.argv[3]
srcb = socket.inet_aton(src)
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(3))
s.settimeout(0.2)
f = open(out, 'wb')
f.write(struct.pack('<IHHiIII', 0xa1b2c3d4, 2, 4, 0, 0, 65535, 1))
end = time.time() + secs
while time.time() < end:
    try:
        data, addr = s.recvfrom(65535)
    except socket.timeout:
        continue
    if addr[2] == socket.PACKET_OUTGOING or len(data) < 34 or data[12:14] != b'\x08\x00':
        continue
    ip = data[14:]
    if ip[12:16] != srcb:
        continue
    t = time.time()
    f.write(struct.pack('<IIII', int(t), int((t % 1) * 1e6), len(data), len(data)) + data)
    f.flush()
    ihl = (ip[0] & 15) * 4
    proto = ip[9]
    dst = socket.inet_ntoa(ip[16:20])
    l4 = ip[ihl:]
    name = {1: 'ICMP', 6: 'TCP', 17: 'UDP'}.get(proto, str(proto))
    if proto in (6, 17):
        sp, dp = struct.unpack('!HH', l4[:4])
        extra = ''
        if proto == 6:
            fl = l4[13]
            extra = ' flags=' + ''.join(c for b, c in ((2, 'S'), (16, 'A'), (1, 'F'), (4, 'R'), (8, 'P')) if fl & b)
        else:
            extra = ' payload=%r' % bytes(l4[8:40])
        print('%.3f %s %s %s:%d > %s:%d%s' % (t, addr[0], name, src, sp, dst, dp, extra), flush=True)
    else:
        print('%.3f %s %s %s > %s' % (t, addr[0], name, src, dst), flush=True)
