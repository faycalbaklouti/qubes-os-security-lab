#!/usr/bin/env python3
"""EXP-U27-ver finding 02: one table from the run folders (events.log, arrivals.log, fw-state-*.txt).
usage: f2-table.py RUNDIR...   Prints Markdown tables; every number is counted from arrivals.log
(packets decoded in the upstream qube, stamped by dom0) between the events dom0 logged."""
import os
import re
import sys


def events(d):
    out = []
    for line in open(os.path.join(d, "events.log"), errors="replace"):
        p = line.rstrip("\n").split(" ", 2)
        if len(p) == 3:
            out.append((float(p[0]), p[2]))
    return out


def arrivals(d):
    out = []
    for line in open(os.path.join(d, "arrivals.log"), errors="replace"):
        q = line.split()
        try:
            if len(q) >= 10 and q[4] == "udp" and q[6] == "U27V":
                out.append((float(q[0]), q[8]))
            elif len(q) >= 6 and q[4] == "tcpsyn":
                out.append((float(q[0]), "tcp77"))
        except ValueError:
            pass
    return out


def count(arr, a, b):
    c = {"ok": 0, "f77": 0, "f78": 0, "tcp77": 0}
    for t, k in arr:
        if a <= t < b and k in c:
            c[k] += 1
    return c


def state(d, name):
    p = os.path.join(d, "fw-state-%s.txt" % name)
    if not os.path.exists(p):
        return None
    txt = open(p, errors="replace").read()

    def grab(rx):
        m = re.search(rx, txt, re.M)
        return m.group(1).strip() if m else "?"
    tables = grab(r"^nft tables: (.*)$")
    return {
        "fw": grab(r"^qubes-firewall: +(\S+)"), "fwsub": grab(r"^qubes-firewall: .*SubState=(\S+)"),
        "net": grab(r"^qubes-network: +(\S+)"), "netsub": grab(r"^qubes-network: .*SubState=(\S+)"),
        "fwd": grab(r"^ip_forward: (\S+)"),
        "tables": "present" if "table ip qubes-firewall" in tables else "missing",
        "flag": grab(r"^service flag [^:]*: (\S+)"),
    }


def st(s):
    if not s:
        return "-"
    return "%s (%s) / %s (%s) / %s / %s" % (s["fw"], s["fwsub"], s["net"], s["netsub"], s["fwd"], s["tables"])


def find(ev, start):
    for t, label in ev:
        if label.startswith(start):
            return t
    return None


case_rows, step_rows, dis_rows = [], [], []
for d in sys.argv[1:]:
    d = d.rstrip("/")
    name = os.path.basename(d)
    ev, arr = events(d), arrivals(d)
    t_ret = find(ev, "qvm-start returned")
    t_end = find(ev, "end of the failure window")
    t_rep = find(ev, "repaired")
    t_obs = find(ev, "observation end")
    t_boot = find(ev, "starting the firewall qube")
    if t_ret and t_end and t_rep:
        w = count(arr, t_ret, t_end)
        boot = count(arr, t_boot, t_ret)
        rep = count(arr, t_end, t_rep)
        aft = count(arr, t_rep, t_obs)
        first_ok = min((t for t, k in arr if k == "ok" and t >= t_boot), default=None)
        first_bad = min((t for t, k in arr if k != "ok" and t >= t_boot and t < t_end), default=None)
        last_bad = max((t for t, k in arr if k != "ok" and t >= t_boot and t < t_end), default=None)
        mode = [l for _, l in ev if l.startswith("starting the firewall qube")][0].split(":")[-1].strip(" )")
        case_rows.append("| `%s` | %s | %.1f | %d | %d | %d | %d | %s | %s | %s | %d / %d / %d | %d / %d |" % (
            name, mode, t_end - t_ret, w["ok"], w["f77"], w["f78"], w["tcp77"],
            ("%+.1f s" % (first_ok - t_ret)) if first_ok else "never",
            st(state(d, "after-boot")), st(state(d, "plus40")),
            rep["f77"], rep["f78"], rep["tcp77"], aft["ok"], aft["f77"] + aft["f78"] + aft["tcp77"]))
        if boot["f77"] + boot["f78"] + boot["tcp77"]:
            case_rows.append("| | | | | | | | forbidden packets before qvm-start returned: %d / %d / %d, first %+.1f s, last %+.1f s relative to its return | | | | |" % (
                boot["f77"], boot["f78"], boot["tcp77"], first_bad - t_ret, last_bad - t_ret))
    elif any(l.startswith("5 systemctl stop") for _, l in ev):
        names = sorted(f[9:-4] for f in os.listdir(d) if f.startswith("fw-state-") and f.endswith(".txt"))
        for i, (t, label) in enumerate(ev):
            if label.startswith(("collected",)):
                continue
            nxt = ev[i + 1][0] if i + 1 < len(ev) else t
            c = count(arr, t, nxt)
            key = label.split(" ")[0]
            sts = [n for n in names if n.split("-")[0].rstrip("ab") == key] if key.isdigit() else []
            step_rows.append("| `%s` | %s | %.1f | %d | %d | %d | %d | %s |" % (
                name, label, nxt - t, c["ok"], c["f77"], c["f78"], c["tcp77"],
                "; ".join("%s: %s" % (n, st(state(d, n))) for n in sts) or "-"))
    else:
        for i, (t, label) in enumerate(ev):
            if label.startswith("collected"):
                continue
            nxt = ev[i + 1][0] if i + 1 < len(ev) else t
            c = count(arr, t, nxt)
            dis_rows.append("| `%s` | %s | %.1f | %d | %d | %d | %d |" % (name, label, nxt - t, c["ok"], c["f77"], c["f78"], c["tcp77"]))
        for n in ("disabled-after-boot", "disabled-plus15", "restored"):
            s = state(d, n)
            if s:
                dis_rows.append("| `%s` | state %s: %s; service flag %s | | | | | |" % (name, n, st(s), s["flag"]))

print("State columns: qubes-firewall (substate) / qubes-network (substate) / ip_forward / qubes-firewall nft tables.\n")
if case_rows:
    print("| Run | Injected failure | Window (s) | Allowed flow | UDP .77 | UDP .78 | TCP SYN | First allowed packet after qvm-start returned | State after boot | State 40 s later | During the repair restart (UDP .77 / UDP .78 / SYN) | After the repair (allowed / forbidden) |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|")
    print("\n".join(case_rows))
if step_rows:
    print("\n| Run | Step | Seconds | Allowed flow | UDP .77 | UDP .78 | TCP SYN | States recorded in the step |")
    print("|---|---|---|---|---|---|---|---|")
    print("\n".join(step_rows))
if dis_rows:
    print("\n| Run | Step | Seconds | Allowed flow | UDP .77 | UDP .78 | TCP SYN |")
    print("|---|---|---|---|---|---|---|")
    print("\n".join(dis_rows))
