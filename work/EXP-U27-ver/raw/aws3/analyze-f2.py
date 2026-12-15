#!/usr/bin/env python3
"""EXP-U27-ver: summarize one finding-02 run (firewall qube booted with a failing qubes-firewall).
usage: analyze-f2.py RUNDIR  (writes summary.txt and summary.json; all times on dom0's clock)"""
import json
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
        events.append((float(p[0]), p[2]))


def ev(prefix):
    return next((t for t, e in events if e.startswith(prefix)), None)


arr = []
for line in rd("arrivals.log").splitlines():
    p = line.split()
    if len(p) >= 10 and p[4] == "udp" and p[6] == "U27V":
        arr.append((float(p[0]), p[8]))
    elif len(p) >= 6 and p[4] == "tcpsyn":
        arr.append((float(p[0]), "tcp77"))


def cnt(t0, t1):
    out = {k: 0 for k in ("ok", "f77", "f78", "tcp77")}
    first = last = None
    for t, k in arr:
        if t0 is not None and t <= t0 or t1 is not None and t > t1:
            continue
        out[k] += 1
        if k != "ok":
            first = t if first is None else first
            last = t
    return out, first, last


t_down, t_start, t_up = ev("shutting the firewall qube down"), ev("starting the firewall qube"), ev("qvm-start returned")
t_win, t_rep, t_end = ev("end of the failure window"), ev("repaired"), ev("observation end")
phases = [("before the restart (normal)", None, t_down), ("firewall qube down or booting", t_down, t_up),
          ("after qvm-start returned, failure injected", t_up, t_win), ("after the repair (+3 s)", (t_rep or 0) + 3, t_end)]
res = {"run": os.path.basename(os.path.normpath(d)), "phases": {}}
L = ["run %s" % res["run"]]
env = rd("env.txt").splitlines()
L += ["  " + x for x in env[:1]]
L.append("  injected: %s" % next((e for _, e in events if e.startswith("starting the firewall qube")), "?"))
L.append("")
L.append("client rules: accept udp 203.0.113.10:9999, then drop. Packets that reached the upstream qube (tcpdump: %s in upstream.pcap):" % rd("pcap-packets.txt").strip())
L.append("  %-46s %8s %12s %12s %10s  %s" % ("phase", "allowed", "UDP .77", "UDP .78", "TCP SYN", "forbidden: first/last after qvm-start returned"))
for name, a, b in phases:
    c, first, last = cnt(a, b)
    res["phases"][name] = c
    extra = ""
    if first and t_up and name.startswith("after qvm-start"):
        extra = "%+.1f s / %+.1f s" % (first - t_up, last - t_up)
        res["leak_first_after_start"] = first - t_up
        res["leak_last_after_start"] = last - t_up
    L.append("  %-46s %8d %12d %12d %10d  %s" % (name, c["ok"], c["f77"], c["f78"], c["tcp77"], extra))
w = res["phases"]["after qvm-start returned, failure injected"]
res["forbidden_in_window"] = w["f77"] + w["f78"] + w["tcp77"]
L.append("")
for label in ("after-boot", "plus20", "plus40", "after-repair"):
    lines = rd("fw-state-%s.txt" % label).splitlines()
    L.append("firewall qube state %s:" % label)
    L += ["  " + x for x in lines[:6]]
open(os.path.join(d, "summary.txt"), "w").write("\n".join(L) + "\n")
json.dump(res, open(os.path.join(d, "summary.json"), "w"), indent=1)
print("\n".join(L))
