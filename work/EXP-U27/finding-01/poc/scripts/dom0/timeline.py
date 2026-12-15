#!/usr/bin/python3
# EXP-U27 timeline: per test dir, count marked probes that reached the upstream qube in each interval between
# dom0 events, per (client, kind, path). path = clear(vif*) or tunnel(wg*). Also prints the first and last arrival
# of every group relative to the nearest preceding event, so a leak window can be read off directly.
# A group is flagged FORBIDDEN when the client's setup never allows it:
#   e2e-u27-c1/c2/c3: only udp-allowed may arrive in the clear (their rules: accept 203.0.113.10 udp/9999, drop)
#   e2e-u27-vc (behind the WireGuard qube) and e2e-u27-ws (Whonix workstation): nothing may arrive in the clear.
# Groups that are allowed by default but must stop after a tightening event are judged by the per-interval counts.
import sys, os, collections
D = sys.argv[1]
ev = []
for line in open(os.path.join(D, "events.log")):
    p = line.split(" ", 3)
    if len(p) >= 4 and p[2] == "EVENT":
        ev.append((float(p[0]), p[3].strip()))
def seg(t):
    i = -1
    for k, (te, _) in enumerate(ev):
        if te <= t:
            i = k
    return i
def near(t):
    i = seg(t)
    return ("before first event" if i < 0 else "after #%d '%s' +%.2fs" % (i, ev[i][1][:60], t - ev[i][0]))
groups = collections.OrderedDict()
path = os.path.join(D, "sniff.log")
lines = open(path).read().splitlines() if os.path.exists(path) else []
for line in lines:
    p = line.split(" ")
    if len(p) < 6 or p[1] in ("START", "STOP"):
        continue
    t, ifc, mark = float(p[0]), p[1], " ".join(p[5:])
    try:
        if mark.startswith("U27|"):
            f = mark.split("|"); client, kind = f[1], (f[4] if len(f) > 4 else "?")
        elif mark.startswith("DNS:"):
            q = mark[4:].split("."); client = q[1]; kind = "dns-qubes" if q[0][0] == "q" else "dns-other"
        elif mark.startswith("TCPSYN"):
            client, kind = "?(tcp-syn)", "tcp-forbidden"
        else:
            continue
    except (ValueError, IndexError):
        continue
    client = client.replace("-boot", "")
    pth = "tunnel" if ifc.startswith("wg") else "clear"
    g = groups.setdefault((client, kind, pth), {"n": 0, "t0": t, "t1": t, "segs": collections.Counter(), "ifs": set()})
    g["n"] += 1; g["t1"] = t; g["segs"][seg(t)] += 1; g["ifs"].add(ifc)
def forbidden(c, k, pth):
    if pth == "tunnel":
        return False
    if c in ("e2e-u27-c1", "e2e-u27-c2", "e2e-u27-c3"):
        return k != "udp-allowed"
    return True   # vc, ws, tcp-syn and anything unknown in the clear
print("test:", os.path.basename(D))
for i, (t, e) in enumerate(ev):
    print("  event #%d %.3f %s" % (i, t, e))
print("arrivals at the upstream qube per (client, kind, path); counts per interval: [-1]=before event #0, [i]=after event #i")
if not groups:
    print("  none")
nforb = 0
for (c, k, pth), g in groups.items():
    fb = forbidden(c, k, pth)
    nforb += g["n"] if fb else 0
    segs = " ".join("[%d]=%d" % (s, n) for s, n in sorted(g["segs"].items()))
    print("  %s %-12s %-15s %-6s n=%-5d %s | first %s | last %s | ifs=%s" % ("FORBIDDEN" if fb else "ok       ", c, k, pth, g["n"], segs, near(g["t0"]), near(g["t1"]), ",".join(sorted(g["ifs"]))))
print("VERDICT:", "LEAK (%d forbidden arrivals)" % nforb if nforb else "no always-forbidden arrival (check per-interval counts for tightening tests)")
