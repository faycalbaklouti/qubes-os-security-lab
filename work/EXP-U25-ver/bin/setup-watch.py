#!/usr/bin/env python3
# EXP-U25-ver: watch a lab's Initial Setup: click OK on an error dialog (nested-lab qube start failures), report when it ends.
import subprocess, sys, time
from PIL import Image
lab = sys.argv[1]; W = "/srv/qubes-lab/runs/EXP-U25-ver"
t0 = time.time(); clicks = 0
while time.time() - t0 < 3000:
    p = f"{W}/shots/{lab}-poll.png"
    if subprocess.run([f"{W}/bin/ui.py", lab, "shot", p], capture_output=True).returncode == 0:
        im = Image.open(p).convert("RGB")
        right, left = im.getpixel((800, 100)), im.getpixel((50, 500))
        setup = right[0] > 225 and right[1] > 225 and right[2] > 220 and left[2] > left[0] + 35
        if not setup:
            print(f"SETUP_DONE {lab} after {int(time.time()-t0)}s, dialogs clicked: {clicks}", flush=True); break
        bar = [im.getpixel((x, 323)) for x in (450, 560, 760)]
        if all(min(c) >= 252 for c in bar):
            im.save(f"{W}/shots/{lab}-setup-dialog-{clicks}.png")
            subprocess.run([f"{W}/bin/ui.py", lab, "click", "639", "468"], capture_output=True); clicks += 1
            print(f"dialog clicked on {lab} at {int(time.time()-t0)}s", flush=True)
    time.sleep(12)
