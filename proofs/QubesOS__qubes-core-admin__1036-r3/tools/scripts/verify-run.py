#!/usr/bin/env python3
"""EXP-U27-ver: cross-check a run's two records of the same traffic: the tcpdump capture taken in the
upstream qube (upstream.pcap, Linux cooked v2) and the decoded lines that dom0 stamped (arrivals.log).
Probe packets are matched by kind and sequence number. The pcap is a copy taken while the capture was
still running, so the log can hold some later packets.
usage: verify-run.py RUNDIR...   (writes RUNDIR/pcap-check.txt)"""
import collections
import hashlib
import os
import struct
import sys


def pcap_packets(data):
    magic = struct.unpack("<I", data[:4])[0]
    e = "<" if magic in (0xa1b2c3d4, 0xa1b23c4d) else ">"
    link = struct.unpack(e + "I", data[20:24])[0]
    off, out, total, other = 24, [], 0, 0
    while off + 16 <= len(data):
        incl = struct.unpack(e + "I", data[off + 8:off + 12])[0]
        pkt = data[off + 16:off + 16 + incl]
        off += 16 + incl
        total += 1
        ip = pkt[20:] if link == 276 else pkt[16:] if link == 113 else pkt[14:]
        if len(ip) >= 28 and ip[0] >> 4 == 4:
            ihl = (ip[0] & 15) * 4
            payload = ip[ihl + 8:]
            if ip[9] == 17 and payload.startswith(b"U27V "):
                p = payload.decode("ascii", "replace").split()
                out.append((p[2], int(p[3])))
                continue
            if ip[9] == 6:
                out.append(("tcp77", 0))
                continue
        other += 1
    return link, total, other, out


for d in sys.argv[1:]:
    p = os.path.join(d, "upstream.pcap")
    name = os.path.basename(os.path.normpath(d))
    if not os.path.exists(p) or os.path.getsize(p) < 24:
        text = "%s: no usable upstream.pcap (%s bytes)" % (name, os.path.getsize(p) if os.path.exists(p) else "missing")
    else:
        data = open(p, "rb").read()
        link, total, other, cap = pcap_packets(data)
        log = []
        for line in open(os.path.join(d, "arrivals.log"), errors="replace"):
            q = line.split()
            if len(q) >= 10 and q[4] == "udp" and q[6] == "U27V":
                log.append((q[8], int(q[9])))
            elif len(q) >= 6 and q[4] == "tcpsyn":
                log.append(("tcp77", 0))
        c_cap, c_log = collections.Counter(cap), collections.Counter(log)
        both = sum((c_cap & c_log).values())
        only_cap, only_log = c_cap - c_log, c_log - c_cap
        last_seq = max((s for _, s in cap), default=0)
        late = sum(n for (k, s), n in only_log.items() if s >= last_seq - 1 or k == "tcp77")
        text = ("%s: upstream.pcap %d bytes, link type %d, %d packets (%d probe packets, %d others), sha256 %s; arrivals.log %d probe "
                "packets. In both records: %d; only in the pcap: %d; only in the log: %d (%d of them at or after the pcap's last "
                "round, sequence %d, i.e. captured after the pcap was copied). %s") % (
            name, len(data), link, total, len(cap), other, hashlib.sha256(data).hexdigest(), len(log), both,
            sum(only_cap.values()), sum(only_log.values()), late, last_seq,
            "RECORDS AGREE" if not only_cap and late == sum(only_log.values()) else "CHECK THE DIFFERENCE")
    open(os.path.join(d, "pcap-check.txt"), "w").write(text + "\n")
    print(text)
