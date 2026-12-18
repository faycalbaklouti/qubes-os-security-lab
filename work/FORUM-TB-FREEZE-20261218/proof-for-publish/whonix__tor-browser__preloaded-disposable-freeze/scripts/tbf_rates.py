#!/usr/bin/python3
"""Count launch outcomes per batch label from logs/*.jsonl (superseded logs are
in subdirectories and are not read). Prints a Markdown table."""
import collections
import glob
import json
import os
import sys

logdir = sys.argv[1] if len(sys.argv) > 1 else "logs"
rows = collections.OrderedDict()
for path in sorted(glob.glob(os.path.join(logdir, "*.jsonl")), key=os.path.getmtime):
    label = os.path.basename(path)[:-6]
    c = collections.Counter()
    small = 0
    pauses = []
    for line in open(path):
        r = json.loads(line)
        c[r.get("verdict")] += 1
        geo = ((r.get("detect") or {}).get("window") or {}).get("geometry")
        if geo and (geo[2] < 1000 or geo[3] < 700):
            small += 1
        if r.get("paused_for_s") is not None:
            pauses.append(r["paused_for_s"])
    rows[label] = (c, small, pauses)

print("| batch | launches | frozen | ok | small window | other | pause (s) |")
print("|---|---|---|---|---|---|---|")
for label, (c, small, pauses) in rows.items():
    n = sum(c.values())
    other = n - c["frozen"] - c["ok"]
    p = "%d-%d" % (min(pauses), max(pauses)) if pauses else "-"
    print("| %s | %d | %d | %d | %d | %d | %s |" % (label, n, c["frozen"], c["ok"], small, other, p))
