#!/usr/bin/env python3
"""EXP-U27-ver finding 02: build the proof README from its two text parts and the run folders.
usage: f2-fill.py HEAD TAIL TABLES RUNS_DIR OUT
The @KEY@ numbers of the text parts are counted here from each run's events.log and arrivals.log."""
import os
import re
import sys

head, tail, tables, runs, out = sys.argv[1:6]


def events(d):
    return [(float(l.split(" ", 2)[0]), l.rstrip("\n").split(" ", 2)[2]) for l in open(os.path.join(d, "events.log"), errors="replace") if len(l.split(" ", 2)) == 3]


def arrivals(d):
    res = []
    for line in open(os.path.join(d, "arrivals.log"), errors="replace"):
        q = line.split()
        try:
            if len(q) >= 10 and q[4] == "udp" and q[6] == "U27V":
                res.append((float(q[0]), q[8]))
            elif len(q) >= 6 and q[4] == "tcpsyn":
                res.append((float(q[0]), "tcp77"))
        except ValueError:
            pass
    return res


def find(ev, start):
    return next(t for t, label in ev if label.startswith(start))


def window(name):
    d = os.path.join(runs, name)
    ev, arr = events(d), arrivals(d)
    t_boot, t_ret, t_end = find(ev, "starting the firewall qube"), find(ev, "qvm-start returned"), find(ev, "end of the failure window")
    c = {"ok": 0, "f77": 0, "f78": 0, "tcp77": 0}
    for t, k in arr:
        if t_ret <= t < t_end:
            c[k] += 1
    first_ok = min((t for t, k in arr if k == "ok" and t >= t_boot), default=None)
    return {"secs": t_end - t_ret, "boot": t_ret - t_boot, "c": c, "first_ok": first_ok - t_ret if first_ok else None}


def forbidden(w):
    return "%d / %d / %d in %.1f s" % (w["c"]["f77"], w["c"]["f78"], w["c"]["tcp77"], w["secs"])


def several(prefix):
    names = sorted(n for n in os.listdir(runs) if n == prefix or n.startswith(prefix + "-"))
    ws = [window(n) for n in names]
    return names, ws


stock_names, stock = several("f2-stock-always")
rev_names, rev = several("f2-final-always")
back = window("f2-reverted2-always")
none_new, none_old = window("f2-final-none"), window("f2-stock-none")
once = window("f2-final-once")


def journal(name, snap):
    keep = re.compile(r"qubes-firewall.service: Main process exited|network-proxy-setup.sh\[\d+\]: qubes-firewall|Failed to start qubes-network|Scheduled restart job"
                      r"|Started qubes-firewall|Starting qubes-network|Finished qubes-network")
    out = []
    for line in open(os.path.join(runs, name, "fw-state-%s.txt" % snap), errors="replace"):
        m = re.match(r"^\w{3} +\d+ (\d\d:\d\d:\d\d\.\d+) \S+ (.*)$", line.rstrip("\n"))
        if m and keep.search(m.group(2)):
            out.append("%s %s" % (m.group(1), m.group(2)))
    return "\n".join(out)

subst = {
    "STOCK": "; ".join(forbidden(w) for w in stock) + (" (%d runs)" % len(stock) if len(stock) > 1 else ""),
    "STOCK_OK": "; ".join(str(w["c"]["ok"]) for w in stock),
    "PATCHED": "; ".join(forbidden(w) for w in rev) + (" (%d runs)" % len(rev) if len(rev) > 1 else ""),
    "PATCHED_OK": "; ".join(str(w["c"]["ok"]) for w in rev) + " (forwarding off)",
    "REVERTED": forbidden(back),
    "REVERTED_OK": str(back["c"]["ok"]),
    "NONE": "%d allowed and %d forbidden packets in %.1f s; first allowed packet %.1f s after `qvm-start` returned (stock: %.1f s)" % (
        none_new["c"]["ok"], none_new["c"]["f77"] + none_new["c"]["f78"] + none_new["c"]["tcp77"], none_new["secs"],
        none_new["first_ok"], none_old["first_ok"]),
    "BOOT_REVIEWED": " and ".join("%.1f" % w["boot"] for w in rev),
    "BOOT_STOCK": " and ".join("%.1f" % w["boot"] for w in stock),
    "ONCE": "%d / %d / %d forbidden packets, %d allowed in the window; first allowed packet %.1f s after `qvm-start` returned" % (
        once["c"]["f77"], once["c"]["f78"], once["c"]["tcp77"], once["c"]["ok"], once["first_ok"]),
    "JOURNAL_ONCE": journal("f2-final-once", "plus20"),
}
text = open(head).read() + open(tables).read().rstrip("\n") + "\n" + open(tail).read()
for key, value in subst.items():
    text = text.replace("@%s@" % key, value)
left = re.findall(r"@[A-Z_]+@", text)
if left:
    sys.exit("placeholders left: %s" % left)
open(out, "w").write(text)
print("\n".join("%s = %s" % kv for kv in subst.items()))
open(os.path.join(os.path.dirname(out), "journal-once.txt"), "w").write(subst["JOURNAL_ONCE"] + "\n")
