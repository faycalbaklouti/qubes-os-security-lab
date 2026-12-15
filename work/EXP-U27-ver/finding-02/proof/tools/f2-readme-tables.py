#!/usr/bin/env python3
"""EXP-U27-ver finding 02: the compact tables of the proof README, computed from the run folders.
usage: f2-readme-tables.py RUNS_DIR [SECOND_LAB_RUNS_DIR] [--variants=stock,final,...]
Counts come from arrivals.log (packets decoded in the upstream qube, stamped by dom0) between the
events dom0 logged; states come from the fw-state-*.txt snapshots taken inside the firewall qube."""
import os
import re
import sys

FILES = {"stock": "stock", "final": "this change", "reverted2": "stock again", "reviewed": "stricter check", "requires": "`Requires=`",
         "reverted": "stock again (after the two alternatives)"}
ORDER = {"stock": 0, "final": 1, "reverted2": 2, "reviewed": 3, "requires": 4, "reverted": 5}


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
    return {"fw": grab(r"^qubes-firewall: +(\S+)"), "fwsub": grab(r"^qubes-firewall: .*SubState=(\S+)"),
            "net": grab(r"^qubes-network: +(\S+)"), "netsub": grab(r"^qubes-network: .*SubState=(\S+)"),
            "fwd": grab(r"^ip_forward: (\S+)"),
            "tables": "present" if "table ip qubes-firewall" in grab(r"^nft tables: (.*)$") else "missing"}


def find(ev, start):
    for t, label in ev:
        if label.startswith(start):
            return t
    return None


def variant(name):
    return name.split("-")[1]


def case(d):
    ev, arr = events(d), arrivals(d)
    t_boot, t_ret, t_end = find(ev, "starting the firewall qube"), find(ev, "qvm-start returned"), find(ev, "end of the failure window")
    w, boot = count(arr, t_ret, t_end), count(arr, t_boot, t_ret)
    first_ok = min((t for t, k in arr if k == "ok" and t >= t_boot), default=None)
    return {"secs": t_end - t_ret, "w": w, "boot": boot, "s40": state(d, "plus40"), "s0": state(d, "after-boot"),
            "first_ok": (first_ok - t_ret) if first_ok is not None and first_ok < t_end else None}


def fb(c):
    return "%d / %d / %d" % (c["f77"], c["f78"], c["tcp77"])


def rows_for(base, mode, lab):
    out = []
    for name in sorted(os.listdir(base)):
        d = os.path.join(base, name)
        if not name.startswith("f2-") or not os.path.exists(os.path.join(d, "events.log")) or variant(name) not in WANT:
            continue
        ev = events(d)
        start = [l for _, l in ev if l.startswith("starting the firewall qube (injected")]
        if not start or not start[0].rstrip(")").endswith(mode):
            continue
        out.append((name, lab, case(d)))
    return sorted(out, key=lambda r: (ORDER.get(variant(r[0]), 9), r[0]))


args = [a for a in sys.argv[1:] if not a.startswith("--variants=")]
WANT = next((a.split("=", 1)[1].split(",") for a in sys.argv[1:] if a.startswith("--variants=")), list(FILES))
base = args[0]
second = args[1] if len(args) > 1 else None

print("### `qubes-firewall` fails on every start\n")
print("| Run | Files | Window (s) | Allowed flow | Forbidden: UDP .77 / UDP .78 / TCP SYN | `ip_forward` 40 s after boot | `qubes-firewall` tables | `qubes-firewall` / `qubes-network` |")
print("|---|---|---|---|---|---|---|---|")
rows = rows_for(base, "always", "B") + (rows_for(second, "always", "C") if second and "stock" in WANT else [])
for name, lab, c in rows:
    s = c["s40"]
    print("| `%s`%s | %s | %.1f | %d | %s | %s | %s | %s (%s) / %s (%s) |" % (
        name, " (lab C)" if lab == "C" else "", FILES[variant(name)], c["secs"], c["w"]["ok"], fb(c["w"]),
        s["fwd"], s["tables"], s["fw"], s["fwsub"], s["net"], s["netsub"]))

print("\n### Only the first start fails; systemd restarts `qubes-firewall` 5 s later\n")
print("| Run | Files | Forbidden from the firewall qube's start to the end of the window: UDP .77 / UDP .78 / TCP SYN | Allowed flow in the window | `ip_forward` / `qubes-network` 40 s after boot |")
print("|---|---|---|---|---|")
for name, lab, c in rows_for(base, "once", "B"):
    s = c["s40"]
    total = {k: c["boot"][k] + c["w"][k] for k in c["w"]}
    print("| `%s` | %s | %s | %d | %s / %s (%s) |" % (name, FILES[variant(name)], fb(total), c["w"]["ok"], s["fwd"], s["net"], s["netsub"]))

print("\n### No failure injected (normal boot)\n")
print("| Run | Files | Window (s) | Allowed flow | Forbidden: UDP .77 / UDP .78 / TCP SYN | First allowed packet after `qvm-start` returned |")
print("|---|---|---|---|---|---|")
for name, lab, c in rows_for(base, "none", "B") + (rows_for(second, "none", "C") if second and "stock" in WANT else []):
    print("| `%s`%s | %s | %.1f | %d | %s | %s |" % (name, " (lab C)" if lab == "C" else "", FILES[variant(name)], c["secs"], c["w"]["ok"], fb(c["w"]),
                                             ("%.1f s" % c["first_ok"]) if c["first_ok"] is not None else "none in the window"))

SNAP = {"3 crash": "3a-just-after-crash", "3 after": "3b-after-auto-restart", "5 systemctl stop": "5a-stopped",
        "5 systemctl start": "5b-started-again", "3 systemctl start qubes-firewall": "3b-ten-seconds-later"}
def step_table(suffix, title):
    runs = [n for n in sorted(os.listdir(base)) if n.endswith(suffix) and os.path.exists(os.path.join(base, n, "events.log")) and variant(n) in WANT]
    runs.sort(key=lambda n: ORDER.get(variant(n), 9))
    if not runs:
        return
    print("\n### %s\n" % title)
    print("Each cell: allowed flow, then UDP .77 / UDP .78 / TCP SYN counted in the step, then forwarding and the `qubes-firewall` tables at the snapshot taken in the step.\n")
    print("| Step | " + " | ".join("%s (`%s`)" % (FILES[variant(n)], n) for n in runs) + " |")
    print("|---|" + "---|" * len(runs))
    data, labels = {}, []
    for n in runs:
        d = os.path.join(base, n)
        ev, arr = events(d), arrivals(d)
        snaps = sorted(f[9:-4] for f in os.listdir(d) if f.startswith("fw-state-") and f.endswith(".txt"))
        for i, (t, label) in enumerate(ev):
            if label.startswith(("collected", "observation end")):
                continue
            c = count(arr, t, ev[i + 1][0])
            snap = next((v for k, v in SNAP.items() if label.startswith(k)), None)
            if snap not in snaps:
                snap = next((s for s in snaps if s.split("-")[0] == label.split(" ")[0]), None)
            s = state(d, snap) if snap else None
            cell = "%d allowed, %s" % (c["ok"], fb(c))
            if s:
                cell += "; forwarding %s, tables %s" % ("on" if s["fwd"] == "1" else "off", s["tables"])
                if s["net"] != "active":
                    cell += ", `qubes-network` %s (%s)" % (s["net"], s["netsub"])
            if label not in labels:
                labels.append(label)
            data[(label, n)] = cell
    for label in labels:
        print("| %s | " % label + " | ".join(data.get((label, n), "-") for n in runs) + " |")


step_table("-mkw", "Stop, start, restart, reload, crash and rule changes on a normally booted firewall qube")
step_table("-netrestart", "`systemctl restart qubes-network` while `qubes-firewall` is stopped by hand")

dis = [n for n in sorted(os.listdir(base)) if n.endswith("-disabled") and os.path.exists(os.path.join(base, n, "events.log")) and variant(n) in WANT]
dis.sort(key=lambda n: ORDER.get(variant(n), 9))
if dis:
    print("\n### `qubes-firewall` service turned off for the net qube (`qvm-features <qube> service.qubes-firewall ''`)\n")
    print("| Run | Files | Seconds observed after `qvm-start` returned | Allowed flow | UDP .77 / UDP .78 / TCP SYN | State 15 s after boot: `qubes-firewall` / `qubes-network` / `ip_forward` |")
    print("|---|---|---|---|---|---|")
    for n in dis:
        d = os.path.join(base, n)
        ev, arr = events(d), arrivals(d)
        t_ret, t_obs = find(ev, "qvm-start returned"), find(ev, "observation end")
        c = count(arr, t_ret, t_obs)
        s = state(d, "disabled-plus15")
        print("| `%s` | %s | %.1f | %d | %s | %s (%s) / %s (%s) / %s |" % (n, FILES[variant(n)], t_obs - t_ret, c["ok"], fb(c), s["fw"], s["fwsub"], s["net"], s["netsub"], s["fwd"]))
