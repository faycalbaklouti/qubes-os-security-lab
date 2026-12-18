#!/usr/bin/env python3
import re
import sys

T, outdir = sys.argv[1], sys.argv[2]
files = sys.argv[3:]
for f in files:
    name = f.split("/")[1]
    text = open(T + "/" + f).read()
    lines = text.split("\n")
    zone = [None] * (len(lines) + 2)
    in_models = False
    fence = None
    for i, ln in enumerate(lines, 1):
        s = ln.strip()
        if s.startswith("<!-- models:"):
            in_models = True
        if fence is None and re.match(r"^\s*(```|~~~)", ln):
            fence = re.match(r"^\s*(```|~~~)", ln).group(1)
            zone[i] = "fence"
            continue
        if fence is not None:
            zone[i] = "fence"
            if s.startswith(fence):
                fence = None
            continue
        zone[i] = "models" if in_models else None
        if s.startswith("<!-- /models:"):
            in_models = False
    report = open(outdir + "/" + name + ".txt").read().splitlines()
    fails = [r for r in report if r.startswith("FAIL")]
    counts = {"models": 0, "fence": 0}
    other = []
    for r in fails:
        m = re.search(r"at line (\d+)", r)
        if m and zone[int(m.group(1))] in counts:
            counts[zone[int(m.group(1))]] += 1
        elif "KSM outside" in r or "models-line" in r or "disclosure" in r or not m:
            other.append(r)
        else:
            other.append(r)
    print("%-55s FAIL=%d in-models=%d in-fence=%d other=%d" % (name, len(fails), counts["models"], counts["fence"], len(other)))
    for r in other:
        print("    " + r[:200])
