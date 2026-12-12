#!/usr/bin/python3
"""count.py REC T0 T1: memory/target writes and balances (bursts of target writes <50 ms apart) in [T0,T1]"""
import collections
import sys

rec, t0, t1 = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
times = []
per = collections.Counter()
for line in open(rec, encoding="ascii"):
    p = line.split()
    if len(p) >= 3 and p[0] == "E" and p[2].endswith("/memory/target") and t0 <= float(p[1]) <= t1:
        times.append(float(p[1]))
        per[p[2].split("/")[3]] += 1
times.sort()
bursts = sum(1 for i, t in enumerate(times) if i == 0 or t - times[i - 1] > 0.05)
print("window %.0f s: memory/target writes=%d balances(bursts of writes)=%d domains written=%d"
      % (t1 - t0, len(times), bursts, len(per)))
