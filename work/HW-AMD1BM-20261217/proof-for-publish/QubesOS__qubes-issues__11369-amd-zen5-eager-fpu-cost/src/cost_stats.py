#!/usr/bin/env python3
import json
import math
import re
import statistics
import sys
from pathlib import Path


def t975(df):
    z = 1.959963984540054
    if df <= 0:
        return float("nan")
    g1 = (z ** 3 + z) / 4
    g2 = (5 * z ** 5 + 16 * z ** 3 + 3 * z) / 96
    g3 = (3 * z ** 7 + 19 * z ** 5 + 17 * z ** 3 - 15 * z) / 384
    g4 = (79 * z ** 9 + 776 * z ** 7 + 1482 * z ** 5 - 1920 * z ** 3 - 945 * z) / 92160
    return z + g1 / df + g2 / df ** 2 + g3 / df ** 3 + g4 / df ** 4


def describe(xs):
    n = len(xs)
    mean = statistics.fmean(xs)
    sd = statistics.stdev(xs) if n > 1 else 0.0
    half = t975(n - 1) * sd / math.sqrt(n) if n > 1 else float("nan")
    return {"n": n, "mean": mean, "sd": sd, "ci95_low": mean - half, "ci95_high": mean + half,
            "min": min(xs), "median": statistics.median(xs), "max": max(xs)}


def welch(a, b):
    ma, mb = statistics.fmean(a), statistics.fmean(b)
    va, vb = statistics.variance(a), statistics.variance(b)
    se = math.sqrt(va / len(a) + vb / len(b))
    df = (va / len(a) + vb / len(b)) ** 2 / (
        (va / len(a)) ** 2 / (len(a) - 1) + (vb / len(b)) ** 2 / (len(b) - 1)) if se else float("inf")
    half = t975(df) * se
    d = mb - ma
    return {"diff_b_minus_a": d, "ci95_low": d - half, "ci95_high": d + half,
            "rel_pct": 100.0 * d / ma, "rel_ci95_low_pct": 100.0 * (d - half) / ma,
            "rel_ci95_high_pct": 100.0 * (d + half) / ma, "df": df}


def boot_means_diff(a_boots, b_boots):
    a = [statistics.fmean(v) for v in a_boots]
    b = [statistics.fmean(v) for v in b_boots]
    out = {"lazy_boot_means": a, "eager_boot_means": b}
    if len(a) > 1 and len(b) > 1:
        out.update({"between_boots": welch(a, b)})
    return out


def parse_boot(logdir, tag):
    m = {}

    def add(key, val):
        m.setdefault(key, []).append(val)

    cost = logdir / f"{tag}-cost-ondemand.overhead"
    if cost.exists():
        text = cost.read_text(errors="replace")
        for op, thr, ns in re.findall(r"^RUN (\w+) (\d+) \d+ ([\d.]+)$", text, re.M):
            add(f"hcall_{op}_{thr}t_ns", float(ns))
        for ms in re.findall(r"^QREXEC .* ms=(\d+)e-3$", text, re.M):
            add("qrexec_dom0_to_qube_true_ms", int(ms) / 1000.0)
        for n, ms in re.findall(r"^BULK i=\d+ bytes=(\d+) ms=(\d+)$", text, re.M):
            add("qrexec_1GiB_qube_to_dom0_MBps", int(n) / int(ms) / 1000.0)
        for ms in re.findall(r"^START i=\d+ ms=(\d+)$", text, re.M):
            add("qube_start_ms", float(ms))
    for gov in ("ondemand", "performance"):
        pp = logdir / f"{tag}-pp-{gov}.pp"
        if pp.exists():
            for arm, mean, p50, p99 in re.findall(
                    r"^PP arm=(\S+) i=\d+ PINGPONG n=\d+ warmup=\d+ mean_ns=(\d+) p10_ns=\d+ p50_ns=(\d+) p90_ns=\d+ p99_ns=(\d+)",
                    pp.read_text(errors="replace"), re.M):
                add(f"pingpong_{arm}_{gov}_mean_us", int(mean) / 1000.0)
                add(f"pingpong_{arm}_{gov}_p50_us", int(p50) / 1000.0)
                add(f"pingpong_{arm}_{gov}_p99_us", int(p99) / 1000.0)
        fpu = logdir / f"{tag}-fpu-{gov}.fpu"
        if fpu.exists():
            for line in fpu.read_text(errors="replace").splitlines():
                f = dict(kv.split("=", 1) for kv in line.split()[1:] if "=" in kv)
                if not f.get("a"):
                    continue
                arm = f["arm"]
                add(f"fpu_{arm}_{gov}_a_Mblocks", int(f["a"]) / 1e6)
                if f.get("b"):
                    add(f"fpu_{arm}_{gov}_b_Mblocks", int(f["b"]) / 1e6)
                    add(f"fpu_{arm}_{gov}_sum_Mblocks", (int(f["a"]) + int(f["b"])) / 1e6)
                if f.get("wakeups"):
                    add(f"fpu_{arm}_{gov}_wakeups_k", int(f["wakeups"]) / 1e3)
                    add(f"fpu_{arm}_{gov}_mean_late_us", int(f["mean_late_ns"]) / 1e3)
    return m


def main():
    logdir = Path(sys.argv[1])
    lazy = sys.argv[2].split(",")
    eager = sys.argv[3].split(",")
    boots = {t: parse_boot(logdir, t) for t in lazy + eager}
    metrics = sorted({k for b in boots.values() for k in b})
    result = {"lazy_boots": lazy, "eager_boots": eager, "metrics": {}}
    for k in metrics:
        a = [x for t in lazy for x in boots[t].get(k, [])]
        b = [x for t in eager for x in boots[t].get(k, [])]
        entry = {"per_boot": {t: describe(boots[t][k]) for t in lazy + eager if len(boots[t].get(k, [])) > 0}}
        if len(a) > 1 and len(b) > 1:
            entry["lazy_pooled"] = describe(a)
            entry["eager_pooled"] = describe(b)
            entry["eager_minus_lazy_runs"] = welch(a, b)
            entry.update(boot_means_diff([boots[t][k] for t in lazy if boots[t].get(k)],
                                         [boots[t][k] for t in eager if boots[t].get(k)]))
        result["metrics"][k] = entry
    json.dump(result, sys.stdout, indent=1)
    print()


if __name__ == "__main__":
    main()
