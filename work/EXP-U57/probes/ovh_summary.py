#!/usr/bin/env python3
import re
import statistics
import sys


def spread(xs):
    xs = sorted(xs)
    return {"n": len(xs), "min": xs[0], "median": statistics.median(xs), "max": xs[-1],
            "mean": statistics.mean(xs),
            "sd": statistics.stdev(xs) if len(xs) > 1 else 0.0}


def fmt(s, unit):
    return (f"min {s['min']:.1f} / median {s['median']:.1f} / max {s['max']:.1f} {unit} "
            f"(mean {s['mean']:.1f}, sd {s['sd']:.1f}, n={s['n']})")


for path in sys.argv[1:]:
    text = open(path).read()
    print(f"== {path.rsplit('/', 1)[-1]}")
    runs = {}
    for op, thr, ns in re.findall(r"^RUN (\w+) (\d+) \d+ ([\d.]+)$", text, re.M):
        runs.setdefault(f"{op}_{thr}t", []).append(float(ns))
    for k, v in runs.items():
        print(f"  hcall {k:10s} ns/call: {fmt(spread(v), 'ns')}")
    q = [float(x) / 1000.0 for x in re.findall(r"^QREXEC .* ms=(\d+)e-3$", text, re.M)]
    if q:
        print(f"  qrexec 'true' ms: {fmt(spread(q), 'ms')}")
        for r in (1, 2, 3):
            rr = [float(x) / 1000.0 for x in re.findall(rf"^QREXEC round={r} i=\d+ ms=(\d+)e-3$", text, re.M)]
            if rr:
                print(f"    round {r} mean {statistics.mean(rr):.1f} ms")
    b = [(int(n), int(ms)) for n, ms in re.findall(r"^BULK i=\d+ bytes=(\d+) ms=(\d+)$", text, re.M)]
    if b:
        print(f"  qrexec 1 GiB MB/s: {fmt(spread([n / ms / 1000 for n, ms in b]), 'MB/s')}")
    s = [int(x) for x in re.findall(r"^START i=\d+ ms=(\d+)$", text, re.M)]
    if s:
        print(f"  qube start ms: {fmt(spread([float(x) for x in s]), 'ms')}")
