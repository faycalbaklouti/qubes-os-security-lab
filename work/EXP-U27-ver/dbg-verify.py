#!/usr/bin/env python3
import struct, sys, os
d = sys.argv[1]
data = open(os.path.join(d, "upstream.pcap"), "rb").read()
off, n = 24, 0
while off + 16 <= len(data):
    ts, us, incl, orig = struct.unpack("<IIII", data[off:off + 16])
    pkt = data[off + 16:off + 16 + incl]; off += 16 + incl
    ip = pkt[20:]
    ok = len(ip) >= 28 and ip[0] >> 4 == 4 and ((ip[9] == 17 and ip[(ip[0] & 15) * 4 + 8:].startswith(b"U27V ")) or ip[9] == 6)
    if not ok:
        n += 1
        if n <= 4: print("other packet: ts %d.%06d incl %d orig %d sll2 %s ip %s" % (ts, us, incl, orig, pkt[:20].hex(), ip[:44].hex()))
print("others:", n, "trailing bytes after the last full record:", len(data) - off)
