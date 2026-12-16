#!/usr/bin/python3
"""diffshot.py A.png B.png X Y W H: share of pixels inside the window rectangle that differ."""
import sys
from PIL import Image, ImageChops

a, b = Image.open(sys.argv[1]).convert("RGB"), Image.open(sys.argv[2]).convert("RGB")
x, y, w, h = map(int, sys.argv[3:7])
box = (x, y, x + w, y + h)
diff = ImageChops.difference(a.crop(box), b.crop(box))
changed = sum(1 for p in diff.getdata() if max(p) > 8)
print(f"{100 * changed / (w * h):.0f}% of the RV3-ANIM window ({w}x{h}) changed")
