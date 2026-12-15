#!/usr/bin/env python3
"""EXP-U27-ver: summarize one run of the temporary-rule test from its raw logs.

Every time is on dom0's clock: the rule ends that qvm-firewall stores, the resume that tick.py
logged, the changes of QubesDB / nftables / qvm-firewall output, and each packet's arrival at the
upstream qube as stamped by dom0. usage: analyze-f1.py RUNDIR  (writes RUNDIR/summary.txt and summary.json)
"""
import json
import os
import re
import sys

d = sys.argv[1]


def rd(name):
    p = os.path.join(d, name)
    return open(p, errors="replace").read() if os.path.exists(p) else ""


def states(name):
    out = []
    for line in rd(name).splitlines():
        t, _, rest = line.partition(" ")
        try:
            out.append((float(t), rest))
        except ValueError:
            pass
    return out


def gone(sts, has):
    """(ever present, still present at the end, time it was last removed)"""
    ever = present = False
    t_gone = None
    for t, s in sts:
        if has(s):
            ever = present = True
            t_gone = None
        elif present:
            present = False
            t_gone = t
    return ever, present, t_gone


HAS = {
    "qubesdb": (lambda s: any(e.split(" = ", 1)[1:] == ["action=accept"] for e in s.split(";")),
                lambda s: "198.51.100.78" in s),
    "nft": (lambda s: any(re.sub(r"^handle \d+ ", "", e.strip()) == "accept" for e in s.split("|")),
            lambda s: "198.51.100.78" in s),
    "dom0list": (lambda s: any(re.fullmatch(r"action=accept expire=\d+", e.strip()) for e in s.split(";")),
                 lambda s: "198.51.100.78" in s),
}
LOGS = {"qubesdb": "qdbwatch.log", "nft": "nftwatch.log", "dom0list": "fwlistwatch.log"}

endA = float(rd("endA").strip() or 0)
endB = float(rd("endB").strip() or 0)
events = []
for line in rd("events.log").splitlines():
    p = line.split(None, 2)
    if len(p) == 3:
        events.append((float(p[0]), p[2]))
t_added = next((t for t, s in states("qdbwatch.log") if HAS["qubesdb"][0](s) or HAS["qubesdb"][1](s)), None)
if t_added is not None:
    t_added -= 0.3  # the watcher samples every 0.1 s
t_req = next((t for t, e in events if e.startswith("suspend requested")), None)
t_wa = next((t for t, e in events if e.startswith("workaround")), None)
t_end = next((t for t, e in events if e.startswith("observation end")), None)
resumes = []
for line in rd("tick.log").splitlines():
    m = re.match(r"([\d.]+) RESUMED slept=([\d.]+) last_tick_before_sleep=([\d.]+)", line)
    if m:
        resumes.append((float(m[1]), float(m[2]), float(m[3])))
resume = resumes[0][0] if resumes else None

arr = []
for line in rd("arrivals.log").splitlines():
    p = line.split()
    if len(p) >= 10 and p[4] == "udp" and p[6] == "U27V":
        arr.append((float(p[0]), p[8], int(p[9])))
    elif len(p) >= 6 and p[4] == "tcpsyn":
        arr.append((float(p[0]), "tcp77", 0))


def cnt(kind, t0=None, t1=None):
    sel = [t for t, k, _ in arr if k == kind and (t0 is None or t > t0) and (t1 is None or t <= t1)]
    return len(sel), (max(sel) if sel else None)


res = {"run": os.path.basename(os.path.normpath(d)), "endA": endA, "endB": endB, "t_added": t_added,
       "t_suspend_requested": t_req, "resumes": resumes, "t_workaround": t_wa, "t_end": t_end}
L = []
w = L.append


def rel(t, ref, name):
    return "n/a" if t is None or ref is None else "%s %+.1f s" % (name, t - ref)


env = rd("env.txt").splitlines()
w("run %s" % res["run"])
for line in env[:2]:
    w("  " + line)
w("  internal.py sha256 %s" % (env[3].split()[0] if len(env) > 3 else "?"))
w("")
w("rule A = accept (everything), temporary: stored end %d" % endA)
w("rule B = accept 198.51.100.78, temporary: stored end %d" % endB)
if t_added:
    w("both added at %.1f (A lasts %.0f s, B %.0f s)" % (t_added, endA - t_added, endB - t_added))
if resumes:
    for r, s, lt in resumes:
        w("system sleep booked by dom0: last tick before sleep %.1f, resumed %.1f, slept %.1f s" % (lt, r, s))
    w("suspend requested at %.1f; rule A had %.1f s left when dom0 stopped; A's end is %.1f s %s the resume; B's end is %.1f s %s the resume" % (
        t_req or 0, endA - resumes[0][2], abs(endA - resume), "before" if endA < resume else "after",
        abs(endB - resume), "before" if endB < resume else "after"))
else:
    w("no system sleep in this run")
if t_wa:
    w("workaround (qvm-firewall --reload) at %.1f = %s" % (t_wa, rel(t_wa, resume, "resume")))
w("")
for rule, idx, end in (("A", 0, endA), ("B", 1, endB)):
    w("rule %s removed:" % rule)
    for view in ("dom0list", "qubesdb", "nft"):
        ever, present, t = gone(states(LOGS[view]), HAS[view][idx])
        label = {"dom0list": "dom0 stops listing it (qvm-firewall list)", "qubesdb": "firewall qube QubesDB entry removed",
                 "nft": "firewall qube nftables rule removed"}[view]
        res["%s_%s_removed" % (rule, view)] = t
        if not ever:
            w("  %-44s never seen" % label)
        elif present:
            w("  %-44s STILL PRESENT at the end of the run" % label)
        else:
            w("  %-44s %.1f = %s%s" % (label, t, rel(t, end, "end"), (", " + rel(t, resume, "resume")) if resume else ""))
w("")
w("packets from the client that reached the upstream qube (tcpdump there: %s packets in upstream.pcap):" % rd("pcap-packets.txt").strip())
n_base = sum(cnt(k, None, t_added)[0] for k in ("f77", "f78", "tcp77")) if t_added else None
res["forbidden_before_rules_added"] = n_base
w("  before the temporary rules were added: forbidden kinds %s, allowed flow %d" % (n_base, cnt("ok", None, t_added)[0]))
for kind, label, end in (("f77", "UDP to 198.51.100.77 (allowed only by rule A)", endA),
                         ("tcp77", "TCP SYN to 198.51.100.77:80 (allowed only by rule A)", endA),
                         ("f78", "UDP to 198.51.100.78 (allowed by rule A or B)", endB)):
    n, last = cnt(kind, end)
    res["%s_after_end" % kind] = n
    res["%s_last_after_end" % kind] = (last - end) if last else None
    line = "  %-52s after its rule's end: %5d" % (label, n)
    if last:
        line += ", last one %s" % rel(last, end, "end")
        if resume:
            line += " (%s)" % rel(last, resume, "resume")
    w(line)
    if resume:
        n15, _ = cnt(kind, max(end, resume + 15))
        nr, _ = cnt(kind, resume, None)
        res["%s_after_end_and_resume15" % kind] = n15
        w("  %-52s   of those, later than 15 s after the resume: %d; all arrivals after the resume: %d" % ("", n15, nr))
if resume:
    n, _ = cnt("f78", resume, endB)
    res["f78_between_resume_and_endB"] = n
    w("  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): %d" % n)
    n, _ = cnt("ok", resume)
    res["ok_after_resume"] = n
    w("  allowed flow (UDP 203.0.113.10:9999) after the resume: %d" % n)
n, _ = cnt("ok")
res["ok_total"] = n
w("  allowed flow (UDP 203.0.113.10:9999) in the whole run: %d" % n)
gone_nft = [res.get("A_nft_removed"), res.get("B_nft_removed")]
if t_end and all(gone_nft):
    tail = max(gone_nft) + 5
    n = sum(cnt(k, tail, t_end)[0] for k in ("f77", "f78", "tcp77"))
    res["forbidden_after_rules_left_nft"] = n
    res["tail_seconds"] = t_end - tail
    w("  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (%.0f s): %d" % (t_end - tail, n))
open(os.path.join(d, "summary.txt"), "w").write("\n".join(L) + "\n")
json.dump(res, open(os.path.join(d, "summary.json"), "w"), indent=1)
print("\n".join(L))
