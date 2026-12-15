#!/usr/bin/python3
"""Record the whole dom0 screen (root window of $DISPLAY) as JPEG frames at ~2 fps until <stopfile> exists
or <maxsec> passes.  usage: rec.py <outdir> <stopfile> <maxsec>"""
import os, sys, time
from Xlib import display, X
from PIL import Image
out, stop, maxsec = sys.argv[1], sys.argv[2], float(sys.argv[3])
os.makedirs(out, exist_ok=True)
d = display.Display(); root = d.screen().root; g = root.get_geometry()
t0 = time.monotonic(); n = 0
while time.monotonic() - t0 < maxsec and not os.path.exists(stop):
    t = time.monotonic()
    raw = root.get_image(0, 0, g.width, g.height, X.ZPixmap, 0xffffffff).data
    Image.frombytes("RGB", (g.width, g.height), raw, "raw", "BGRX").save(os.path.join(out, "f%05d.jpg" % n), quality=85)
    n += 1
    time.sleep(max(0, 0.5 - (time.monotonic() - t)))
print("frames", n, "seconds", round(time.monotonic() - t0, 1))
