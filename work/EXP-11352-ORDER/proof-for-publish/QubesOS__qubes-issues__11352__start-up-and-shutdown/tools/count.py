#!/usr/bin/python3
"""start-up-and-shutdown analysis: per run, count what reached the upstream qube
between each pair of consecutive dom0 events.

usage: count.py RUNS_DIR [RUN ...]
Reads RUNS_DIR/all-events.log and RUNS_DIR/arrivals.log (both stamped with
dom0's clock). Writes RUNS_DIR/RUN/phases.txt and prints one summary line per
run: allowed and forbidden packets (UDP .77 / UDP .78 / TCP SYN) in the run.
"""
import collections
import os
import sys

runs_dir = sys.argv[1]
wanted = set(sys.argv[2:])

events = collections.OrderedDict()
for line in open(os.path.join(runs_dir, "all-events.log"), errors="replace"):
    parts = line.rstrip("\n").split(" ", 3)
    if len(parts) < 4:
        continue
    try:
        t = float(parts[0])
    except ValueError:
        continue
    run, text = parts[2], parts[3]
    if run == "setup":
        continue
    events.setdefault(run, []).append((t, text))

arrivals = []
for line in open(os.path.join(runs_dir, "arrivals.log"), errors="replace"):
    q = line.split()
    try:
        t = float(q[0])
    except (ValueError, IndexError):
        continue
    if len(q) >= 10 and q[4] == "udp" and q[6] == "O352":
        arrivals.append((t, q[8]))
    elif len(q) >= 6 and q[4] == "tcpsyn":
        arrivals.append((t, "tcp"))
arrivals.sort()


def count(a, b):
    c = collections.Counter(k for t, k in arrivals if a <= t < b)
    return c["ok"], c["f77"], c["f78"], c["tcp"]


for run, evs in events.items():
    if wanted and run not in wanted:
        continue
    t0 = evs[0][0]
    rows = []
    for i, (t, text) in enumerate(evs):
        nxt = evs[i + 1][0] if i + 1 < len(evs) else t
        ok, f77, f78, tcp = count(t, nxt)
        rows.append("%7.2f  %6.2f  ok=%-4d forbidden=%d/%d/%d  %s" % (t - t0, nxt - t, ok, f77, f78, tcp, text))
    tot = count(evs[0][0], evs[-1][0])
    first_ok = next((t - t0 for t, k in arrivals if evs[0][0] <= t < evs[-1][0] and k == "ok"), None)
    summary = "%s: allowed=%d forbidden=%d/%d/%d (UDP .77 / UDP .78 / TCP SYN) first_allowed_at=%s" % (
        run, tot[0], tot[1], tot[2], tot[3], "%.2fs" % first_ok if first_ok is not None else "-")
    d = os.path.join(runs_dir, run)
    if os.path.isdir(d):
        with open(os.path.join(d, "phases.txt"), "w") as f:
            f.write("seconds from run start, seconds to next event, arrivals at the upstream qube in that interval, event\n")
            f.write("\n".join(rows) + "\n" + summary + "\n")
    print(summary)
