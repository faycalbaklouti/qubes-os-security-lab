#!/usr/bin/env python3
import glob
import os
import re
import sys

TOP = "/srv/qubes-lab/runs/EXP-U56/fuzz"
LINE = re.compile(r"^#(\d+): cov: (\d+) ft: (\d+) corp: (\d+) exec/s: (\d+) "
                  r"oom/timeout/crash: (\d+)/(\d+)/(\d+) time: (\d+)s")


def last_stats(log):
    last = None
    with open(log, errors="replace") as f:
        for line in f:
            m = LINE.match(line)
            if m:
                last = [int(x) for x in m.groups()]
    return last


def meta(path):
    d = {}
    with open(path, errors="replace") as f:
        for line in f:
            parts = line.split()
            for k in ("start", "end", "seconds", "workers"):
                if k in parts:
                    d[k] = parts[parts.index(k) + 1]
            if line.startswith("FUZZ-DONE"):
                d["done"] = True
    return d


rows = []
for run in sorted(glob.glob(f"{TOP}/run-*")):
    name = os.path.basename(run)
    segs = []
    for tag in ("seg1", "seg2", ""):
        log = f"{run}/fuzz-{tag}.log" if tag else f"{run}/fuzz.log"
        mt = f"{run}/meta-{tag}.txt" if tag else f"{run}/meta.txt"
        if os.path.exists(log) and os.path.exists(mt):
            segs.append((tag or "last", meta(mt), last_stats(log)))
    execs = sum(s[2][0] for s in segs if s[2])
    secs = sum(s[2][8] for s in segs if s[2])
    ooms = sum(s[2][5] for s in segs if s[2])
    tmos = sum(s[2][6] for s in segs if s[2])
    crs = sum(s[2][7] for s in segs if s[2])
    fin = segs[-1][2] if segs and segs[-1][2] else [0] * 9
    arts = sorted(os.listdir(f"{run}/artifacts")) if os.path.isdir(f"{run}/artifacts") else []
    corpus = len(os.listdir(f"{run}/corpus")) if os.path.isdir(f"{run}/corpus") else 0
    done = all(s[1].get("done") for s in segs)
    rows.append((name, len(segs), secs, execs, fin[1], fin[2], corpus, ooms, tmos, crs, len(arts), done))
    for s in segs:
        print(f"{name} {s[0]}: {s[1]} stats {s[2]}", file=sys.stderr)
    for a in arts:
        print(f"{name} artifact {a} {os.path.getsize(os.path.join(run, 'artifacts', a))} bytes", file=sys.stderr)

print("| Campaign | Segments | Fuzzing time (s) | Executions | Final cov | Final ft | Corpus files | OOM | Timeouts | Crashes | Artifacts | Done |")
print("|---|---|---|---|---|---|---|---|---|---|---|---|")
for r in rows:
    print("| `%s` | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %s |" % r)
