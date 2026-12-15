#!/usr/bin/env python3
import re
import sys

def parse_journal(path):
    rows = []
    for line in open(path, encoding="utf-8", errors="replace"):
        m = re.match(r"\[\s*([\d.]+)\].*?]:\s*(.*)", line)
        if m:
            rows.append((float(m.group(1)), m.group(2).rstrip()))
    return rows

def parse_rec(path):
    events = []
    for line in open(path, encoding="ascii", errors="replace"):
        p = line.split()
        if len(p) >= 4 and p[0] == "E":
            events.append((float(p[1]), p[2], p[3]))
    return events

def analyze(logdir, arm):
    j = parse_journal(f"{logdir}/journal-B-{arm}.txt")
    q = parse_journal(f"{logdir}/qubesd-B-{arm}.txt")
    ev = parse_rec(f"{logdir}/rec-B-{arm}.txt")
    print(f"=== reboot analysis: {arm} ===")
    for t, s in q:
        if any(k in s for k in ("Reboot requested", "AttributeError", "Starting domain after", "save_mem", "claim_mem", "Couldn't send")):
            print(f"  qubesd [{t:.3f}] {s}")
    t_save = t_claim = None
    for t, s in j:
        if any(k in s for k in ("data=b'save", "data=b'claim", "save_mem(", "claim_mem(", "holds ", "skipping domain", "domain was removed", "releasing reserved", "Traceback", "TypeError", "balance postponed", "mem-set domain")):
            if "save_mem(" in s and t_save is None:
                t_save = t
            if "claim_mem(" in s and t_claim is None:
                t_claim = t
            if "mem-set domain" not in s or (t_save and (t_claim is None or t <= t_claim + 2)):
                print(f"  qmemman [{t:.3f}] {s}")
    if t_save and t_claim:
        print(f"  reboot reservation window: {t_save:.3f} .. {t_claim:.3f} ({t_claim - t_save:.2f} s)")
        before = {}
        during = {}
        for t, p, v in ev:
            if p.endswith("/memory/target") and v.isdigit():
                dom = p.split("/")[3]
                mib = int(v) // 1024
                if t < t_save:
                    before[dom] = mib
                elif t_save <= t <= t_claim:
                    during.setdefault(dom, []).append((t - t_save, mib))
        print("  targets just before save_mem (MiB):", before)
        print("  target writes during [save_mem, claim_mem]:", {d: (len(vs), min(m for _, m in vs), max(m for _, m in vs)) for d, vs in during.items()})

if __name__ == "__main__":
    logdir = sys.argv[1]
    for arm in sys.argv[2:]:
        analyze(logdir, arm)
