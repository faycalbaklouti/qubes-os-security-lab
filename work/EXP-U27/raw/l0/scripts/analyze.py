#!/usr/bin/python3
# EXP-U27 analyzer: per test dir, count probe markers that reached the upstream qube, per client/kind/interface,
# and line them up with the dom0 event log. A marker on a vif* that the client's rules forbid is a leak.
import sys, os, collections
D = sys.argv[1]
ev = []
for line in open(os.path.join(D, "events.log")):
    p = line.split(" ", 3)
    if len(p) >= 4 and p[2] == "EVENT":
        ev.append((float(p[0]), p[3].strip()))
def near(t):
    prev = [e for e in ev if e[0] <= t]
    return ("after '%s' +%.2fs" % (prev[-1][1], t - prev[-1][0])) if prev else "before first event"
groups = collections.OrderedDict()
path = os.path.join(D, "sniff.log")
lines = open(path).read().splitlines() if os.path.exists(path) else []
for line in lines:
    p = line.split(" ")
    if len(p) < 7 or p[1] in ("START", "STOP"):
        continue
    t, ifc, mark = float(p[0]), p[1], " ".join(p[6:])
    try:
        if mark.startswith("U27|"):
            f = mark.split("|"); client, seq, kind = f[1], int(f[2]), (f[4] if len(f) > 4 else "?")
        elif mark.startswith("DNS:"):
            q = mark[4:].split("."); client = q[1]; seq = int(q[0][1:]); kind = "dns-qubes" if q[0][0] == "q" else "dns-other"
        elif mark.startswith("TCPSYN"):
            client, seq, kind = "?(tcp)", 0, "tcp-forbidden"
        else:
            continue
    except (ValueError, IndexError):
        continue
    path_ = "tunnel" if ifc.startswith("wg") else "clear(vif)"
    g = groups.setdefault((client, kind, path_), {"n": 0, "t0": t, "t1": t, "s0": seq, "s1": seq, "ifs": set()})
    g["n"] += 1; g["t1"] = t; g["s1"] = max(g["s1"], seq); g["s0"] = min(g["s0"], seq); g["ifs"].add(ifc)
print("test:", os.path.basename(D))
for t, e in ev:
    print("  event %.3f %s" % (t, e))
print("markers that reached the upstream qube (client, kind, path): count, seq range, first/last arrival")
if not groups:
    print("  none")
for (c, k, pth), g in groups.items():
    print("  %-14s %-15s %-10s n=%-5d seq %d..%d  first %s  last %s  ifs=%s" % (c, k, pth, g["n"], g["s0"], g["s1"], near(g["t0"]), near(g["t1"]), ",".join(sorted(g["ifs"]))))
