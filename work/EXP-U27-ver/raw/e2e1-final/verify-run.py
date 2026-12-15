#!/usr/bin/env python3
"""EXP-U27-ver: cross-check a run's two records of the same traffic: the tcpdump capture taken in
the upstream qube (upstream.pcap) and the decoded lines dom0 stamped (arrivals.log).
usage: verify-run.py RUNDIR...   (writes RUNDIR/pcap-check.txt)"""
import hashlib
import os
import struct
import sys

for d in sys.argv[1:]:
    p = os.path.join(d, "upstream.pcap")
    if not os.path.exists(p):
        print("%s: no upstream.pcap" % d)
        continue
    data = open(p, "rb").read()
    magic = struct.unpack("<I", data[:4])[0]
    endian = "<" if magic in (0xa1b2c3d4, 0xa1b23c4d) else ">"
    linktype = struct.unpack(endian + "I", data[20:24])[0]
    off, n = 24, 0
    while off + 16 <= len(data):
        incl = struct.unpack(endian + "I", data[off + 8:off + 12])[0]
        off += 16 + incl
        n += 1
    lines = [l for l in open(os.path.join(d, "arrivals.log"), errors="replace") if " udp " in l or " tcpsyn " in l]
    text = "%s: upstream.pcap %d bytes, linktype %d, %d packets, sha256 %s; arrivals.log %d decoded packets; %s" % (
        os.path.basename(os.path.normpath(d)), len(data), linktype, n, hashlib.sha256(data).hexdigest(), len(lines),
        "COUNTS AGREE" if n == len(lines) else "counts differ by %d" % (n - len(lines)))
    open(os.path.join(d, "pcap-check.txt"), "w").write(text + "\n")
    print(text)
