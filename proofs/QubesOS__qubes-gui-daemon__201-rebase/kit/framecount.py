#!/usr/bin/python3
"""framecount.py <seconds> <outdir> <label> [<keep>]: grab full-screen frames of :0 as fast as the X server answers,
count the pixels of the qube's magenta test popup (#ff00ff) in each frame, and keep PNGs of up to <keep> frames that
show it plus up to 10 sample frames (one every 100). Writes <outdir>/<label>-frames.tsv and prints a summary line."""
import os
import sys
import time

os.environ.setdefault("DISPLAY", ":0")
os.environ.setdefault("XAUTHORITY", "/run/lightdm/user/xauthority")
import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402
from Xlib import X, display  # noqa: E402

secs, outdir, label = float(sys.argv[1]), sys.argv[2], sys.argv[3]
keep = int(sys.argv[4]) if len(sys.argv) > 4 else 24
os.makedirs(outdir, exist_ok=True)
d = display.Display()
root = d.screen().root
g = root.get_geometry()
w, h = g.width, g.height
hits, samples = [], []
n = hit = maxpx = 0
with open(os.path.join(outdir, f"{label}-frames.tsv"), "w") as tsv:
    tsv.write("frame\tutc\tmagenta_pixels\n")
    t0 = time.time()
    while time.time() - t0 < secs:
        raw = root.get_image(0, 0, w, h, X.ZPixmap, 0xFFFFFFFF).data
        ts = time.time()
        if len(raw) != w * h * 4:
            sys.exit(f"unexpected image size {len(raw)} for {w}x{h}")
        px = np.frombuffer(raw, dtype=np.uint8).reshape(h, w, 4)
        m = int(np.count_nonzero((px[:, :, 2] > 200) & (px[:, :, 1] < 80) & (px[:, :, 0] > 200)))
        tsv.write("%d\t%s.%03d\t%d\n" % (n, time.strftime("%H:%M:%S", time.gmtime(ts)), int(ts * 1000) % 1000, m))
        if m:
            hit += 1
            maxpx = max(maxpx, m)
            if len(hits) < keep:
                hits.append((n, bytes(raw)))
        elif n % 100 == 0 and len(samples) < 10:
            samples.append((n, bytes(raw)))
        n += 1
    dt = time.time() - t0
for what, frames in (("hit", hits), ("sample", samples)):
    for idx, raw in frames:
        Image.frombuffer("RGB", (w, h), raw, "raw", "BGRX", 0, 1).save(
            os.path.join(outdir, f"{label}-{what}-{idx:05d}.png"))
print(f"{label}: {n} frames in {dt:.1f} s ({n / dt:.1f} fps), {hit} frames show the qube's magenta popup "
      f"(max {maxpx} px)", flush=True)
