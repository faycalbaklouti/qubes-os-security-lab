#!/usr/bin/env python3
import re, subprocess, sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
lines = text.split("\n")
zone = {}
inside = None
fence = None
for i, ln in enumerate(lines, 1):
    m = re.match(r"<!-- models: (.+?) -->", ln)
    if m: inside = m.group(1)
    if fence is None and re.match(r"^(```|~~~)", ln):
        fence = ln[:3]; zone[i] = "fence"; continue
    if fence is not None:
        zone[i] = "fence"
        if ln.startswith(fence): fence = None
        continue
    if inside: zone[i] = "pipeline"
    if inside and re.match(r"<!-- /models: ", ln): inside = None
out = subprocess.run([sys.argv[2], "--kind", "issue", "--repo", "faycalbaklouti/qubes-os-security-lab", path], capture_output=True, text=True).stdout
counts = {}
kept = []
for ln in out.splitlines():
    if not re.match(r"^(FAIL|WARN)", ln):
        continue
    m = re.search(r"(?:at line|line) (\d+)", ln)
    z = zone.get(int(m.group(1))) if m else None
    if z:
        counts[(ln[:4], z)] = counts.get((ln[:4], z), 0) + 1
    else:
        kept.append(ln[:300])
for k, v in sorted(counts.items()):
    print("EXEMPT %s in %s: %d" % (k[0], k[1], v))
for ln in kept:
    print(ln)
print("open: %d FAIL, %d WARN" % (sum(1 for x in kept if x.startswith("FAIL")), sum(1 for x in kept if x.startswith("WARN"))))
