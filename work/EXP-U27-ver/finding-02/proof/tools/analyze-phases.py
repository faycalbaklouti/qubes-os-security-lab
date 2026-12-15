#!/usr/bin/env python3
"""EXP-U27-ver: packets that reached the upstream qube between consecutive events of a run.
usage: analyze-phases.py RUNDIR  (writes phases.txt; all times on dom0's clock)"""
import os
import sys

d = sys.argv[1]


def rd(name):
    p = os.path.join(d, name)
    return open(p, errors="replace").read() if os.path.exists(p) else ""


events = []
for line in rd("events.log").splitlines():
    p = line.split(None, 2)
    if len(p) == 3:
        events.append((float(p[0]), p[1], p[2]))
arr = []
for line in rd("arrivals.log").splitlines():
    p = line.split()
    if len(p) >= 10 and p[4] == "udp" and p[6] == "U27V":
        arr.append((float(p[0]), p[8]))
    elif len(p) >= 6 and p[4] == "tcpsyn":
        arr.append((float(p[0]), "tcp77"))
L = ["run %s  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: %s packets in upstream.pcap)" % (
    os.path.basename(os.path.normpath(d)), rd("pcap-packets.txt").strip()),
     "  %-12s %7s %8s %8s %8s %8s  %s" % ("from (UTC)", "secs", "allowed", "UDP .77", "UDP .78", "TCP SYN", "phase starts with")]
for i, (t, hms, text) in enumerate(events):
    t1 = events[i + 1][0] if i + 1 < len(events) else None
    if t1 is None:
        break
    c = {k: 0 for k in ("ok", "f77", "f78", "tcp77")}
    for ta, k in arr:
        if t < ta <= t1:
            c[k] += 1
    L.append("  %-12s %7.1f %8d %8d %8d %8d  %s" % (hms, t1 - t, c["ok"], c["f77"], c["f78"], c["tcp77"], text))
open(os.path.join(d, "phases.txt"), "w").write("\n".join(L) + "\n")
print("\n".join(L))
