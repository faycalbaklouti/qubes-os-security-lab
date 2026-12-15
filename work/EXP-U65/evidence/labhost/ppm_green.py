#!/usr/bin/env python3
"""usage: ppm_green.py DIR X Y W H  (per frame: pixels of exactly 0x00ff00 inside the rectangle; also writes DIR/green.tsv)"""
import glob, os, sys
d, x, y, w, h = sys.argv[1], *map(int, sys.argv[2:6])
rows = []
for p in sorted(glob.glob(os.path.join(d, "f*.ppm"))):
    data = open(p, "rb").read()
    parts = data.split(b"\n", 3)
    width, height = map(int, parts[1].split())
    px = parts[3]
    hit = 0
    for yy in range(y, min(y + h, height)):
        row = px[(yy * width + x) * 3:(yy * width + min(x + w, width)) * 3]
        hit += sum(1 for i in range(0, len(row), 3) if row[i] == 0 and row[i + 1] == 255 and row[i + 2] == 0)
    rows.append((os.path.basename(p), hit))
with open(os.path.join(d, "green.tsv"), "w") as f:
    for n, hit in rows:
        f.write("%s\t%d\n" % (n, hit))
seen = [n for n, hit in rows if hit > 0]
print("frames %d with_popup_pixels %d max_pixels %d first %s" % (len(rows), len(seen), max([h for _, h in rows] or [0]), seen[:8]))
