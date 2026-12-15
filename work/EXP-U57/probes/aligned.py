#!/usr/bin/env python3
"""Per-slot means aligned by the wall-clock start stamps of sender and
receiver (both qubes take their clock from dom0), with no preamble search.
Prints busy and idle slot means, their difference, and the per-bin spread,
so a null result can be told apart from a broken decoder."""
import re
import statistics
import sys

for base in sys.argv[1:]:
    meta = open(base + ".meta").read()
    kind = re.search(r"^run=(\w+)", meta, re.M).group(1)
    slot = int(re.search(r"slot_ms=(\d+)", meta).group(1))
    bits = re.search(r"bits=([01]+)", meta).group(1)
    rx = open(base + ".rx").read()
    tx = open(base + ".tx").read()
    rx_rt = float(re.search(r"start_realtime=([\d.]+)", rx).group(1)) if kind == "freq" else None
    tx_rt = float(re.search(r"start_realtime=([\d.]+)", tx).group(1))
    tpm = int(re.search(r"tsc_per_ms=(\d+)", rx).group(1))
    vals = []
    for line in rx.splitlines():
        f = line.split()
        if f and f[0] == "BIN":
            if kind == "freq":
                adds, ticks = int(f[2]), int(f[3])
                vals.append(adds / ticks * tpm / 1000.0 if ticks else None)
            else:
                r, a = int(f[2]), int(f[3])
                vals.append(a / r if r else None)
    if rx_rt is None:
        print(base, "no receiver wall-clock stamp")
        continue
    lag = int(round((tx_rt - rx_rt) * 1000))
    busy, idle = [], []
    for k, b in enumerate(bits):
        lo, hi = lag + k * slot + slot // 5, lag + k * slot + slot * 4 // 5
        seg = [v for v in vals[lo:hi] if v is not None]
        if seg:
            (busy if b == "1" else idle).append(statistics.mean(seg))
    allv = [v for v in vals if v is not None]
    print(f"{base.rsplit('/', 1)[-1]:28s} lag={lag}ms busy={statistics.mean(busy):.2f} "
          f"idle={statistics.mean(idle):.2f} delta={statistics.mean(busy) - statistics.mean(idle):+.2f} "
          f"slot_sd_busy={statistics.pstdev(busy):.2f} slot_sd_idle={statistics.pstdev(idle):.2f} "
          f"bins_min={min(allv):.1f} bins_p50={statistics.median(allv):.1f} bins_max={max(allv):.1f}")
