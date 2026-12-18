#!/usr/bin/env python3
"""Decode the receiver logs of the re-check.

xin runs: per 1 ms bin, the share of XGETBV(1) reads with bit 2 (AVX state
in use).  freq runs: per 1 ms bin, the core clock in MHz.

Covert runs send a 16-bit preamble and a 64-bit payload.  The decoder finds
the start by correlating with the preamble only, takes the threshold (and,
for freq, the polarity) from the preamble slots, then decodes the payload.
Passive runs (20 windows) are aligned on the first window, which is always
active, and use a fixed rule decided before the runs: a window is active
when at least 1% of its reads show AVX state in use.
"""
import json
import math
import re
import sys

PRE_LEN = 16
PASSIVE_THRESHOLD = 0.01


def parse_meta(path):
    meta = {}
    for line in open(path, errors="replace"):
        m = re.match(r"run=(\w+) (.*)", line)
        if m:
            meta["run"] = m.group(1)
            for kv in m.group(2).split():
                k, v = kv.split("=", 1)
                meta[k] = v
        for key in ("boot_id", "ksm_run"):
            m = re.search(key + r"=(\S+)", line)
            if m:
                meta[key] = m.group(1)
    return meta


def parse_rx(path):
    head, bins, summary = {}, [], {}
    for line in open(path, errors="replace"):
        f = line.split()
        if not f:
            continue
        if f[0] == "META":
            head = dict(kv.split("=", 1) for kv in f[1:])
        elif f[0] == "BIN":
            bins.append([int(x) for x in f[2:]])
        elif f[0] == "SUMMARY":
            summary = dict(kv.split("=", 1) for kv in f[1:])
    return head, bins, summary


def binom_tail(k, n):
    """P(X >= k) for X ~ Binomial(n, 1/2)."""
    return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n


def series(kind, head, bins):
    if kind == "xin":
        return [(a / r) if r else None for r, a in bins]
    tsc_mhz = int(head["tsc_per_ms"]) / 1000.0
    return [(a / t * tsc_mhz) if t else None for a, t, _ in bins]


def slot_mean(s, start, slot):
    lo = start + max(1, int(slot * 0.2))
    hi = start + max(lo - start + 1, int(slot * 0.8))
    vals = [v for v in s[lo:hi] if v is not None]
    return sum(vals) / len(vals) if vals else None


def decode_covert(kind, s, bits, slot):
    n = len(bits)
    pre = bits[:PRE_LEN]
    best = None
    for lag in range(0, len(s) - n * slot):
        means = [slot_mean(s, lag + k * slot, slot) for k in range(PRE_LEN)]
        if any(m is None for m in means):
            continue
        avg = sum(means) / PRE_LEN
        score = sum((m - avg) * (1 if b == "1" else -1) for m, b in zip(means, pre))
        key = score if kind == "xin" else abs(score)
        if best is None or key > best[0]:
            best = (key, lag, score)
    if best is None:
        return {"error": "no alignment"}
    _, lag, score = best
    means = [slot_mean(s, lag + k * slot, slot) for k in range(n)]
    one = [m for m, b in zip(means[:PRE_LEN], pre) if b == "1"]
    zero = [m for m, b in zip(means[:PRE_LEN], pre) if b == "0"]
    m1, m0 = sum(one) / len(one), sum(zero) / len(zero)
    thr = (m1 + m0) / 2
    positive = m1 >= m0
    payload = bits[PRE_LEN:]
    got = "".join(
        ("1" if (m > thr) == positive else "0") if m is not None else "?"
        for m in means[PRE_LEN:])
    correct = sum(1 for a, b in zip(got, payload) if a == b)
    pay1 = [m for m, b in zip(means[PRE_LEN:], payload) if b == "1" and m is not None]
    pay0 = [m for m, b in zip(means[PRE_LEN:], payload) if b == "0" and m is not None]
    return {
        "lag_ms": lag, "pre_score": round(score, 6),
        "pre_mean_1": round(m1, 6), "pre_mean_0": round(m0, 6),
        "threshold": round(thr, 6), "polarity": "busy-higher" if positive else "busy-lower",
        "payload_mean_1": round(sum(pay1) / len(pay1), 6) if pay1 else None,
        "payload_mean_0": round(sum(pay0) / len(pay0), 6) if pay0 else None,
        "decoded": got, "expected": payload,
        "correct": correct, "nbits": len(payload),
        "p_chance": binom_tail(correct, len(payload)),
        "bps": round(1000.0 / slot, 2),
    }


def decode_passive(s, bits, slot):
    lag = next((i for i, v in enumerate(s) if i >= 300 and v is not None and v > 0.5), None)
    if lag is None:
        means = []
        got = "0" * len(bits)
    else:
        means = [slot_mean(s, lag + k * slot, slot) for k in range(len(bits))]
        got = "".join("1" if (m or 0) >= PASSIVE_THRESHOLD else "0" for m in means)
    tp = sum(1 for a, b in zip(got, bits) if a == b == "1")
    tn = sum(1 for a, b in zip(got, bits) if a == b == "0")
    fp = sum(1 for a, b in zip(got, bits) if a == "1" and b == "0")
    fn = sum(1 for a, b in zip(got, bits) if a == "0" and b == "1")
    return {
        "edge_ms": lag, "window_means": [round(m, 6) if m is not None else None for m in means],
        "decoded": got, "expected": bits, "correct": tp + tn, "nbits": len(bits),
        "tp": tp, "tn": tn, "fp": fp, "fn": fn,
        "p_chance": binom_tail(tp + tn, len(bits)),
    }


def line(res):
    parts = [f"RUN {res['label']}", f"boot={(res.get('boot_id') or '?')[:8]}"]
    if res["kind"] == "xin" and res["avx_reads"] == 0:
        parts.append("decoded=no-signal")
    elif "correct" in res:
        parts.append(f"decoded={res['correct']}/{res['nbits']}")
    if res["kind"] == "xin":
        parts.append(f"avx_reads={res['avx_reads']}/{res['reads']}")
        if "fp" in res:
            parts.append(f"false_positives={res['fp']}")
    elif res.get("payload_mean_1") is not None:
        parts.append(f"busy_minus_idle_mhz={res['payload_mean_1'] - res['payload_mean_0']:+.0f}")
    return " ".join(parts)


def main():
    lines_only = sys.argv[1:2] == ["--lines"]
    out = []
    for base in sys.argv[2 if lines_only else 1:]:
        meta = parse_meta(base + ".meta")
        head, bins, summary = parse_rx(base + ".rx")
        kind = meta.get("run")
        slot = int(meta["slot_ms"])
        bits = meta["bits"]
        s = series(kind, head, bins)
        res = {"label": base.rsplit("/", 1)[-1], "kind": kind, "boot_id": meta.get("boot_id"),
               "ksm_run": meta.get("ksm_run"), "slot_ms": slot}
        if kind == "xin":
            reads = sum(r for r, _ in bins)
            avx = sum(a for _, a in bins)
            res.update({"reads": reads, "avx_reads": avx, "xcr0": head.get("xcr0"),
                        "xinuse_start": head.get("xinuse_start"),
                        "switches": summary.get("switches"),
                        "avx_switches": summary.get("avx_switches"),
                        "or_mask": summary.get("or_mask")})
            if "passive" in res["label"]:
                res.update(decode_passive(s, bits, slot))
            else:
                res.update(decode_covert(kind, s, bits, slot))
        else:
            dropped = sum(d for _, _, d in bins)
            res.update({"tsc_per_ms": head.get("tsc_per_ms"), "dropped_blocks": dropped})
            res.update(decode_covert(kind, s, bits, slot))
        out.append(res)
    if lines_only:
        for res in out:
            print(line(res))
        return
    json.dump(out, sys.stdout, indent=1)
    print()


if __name__ == "__main__":
    main()
