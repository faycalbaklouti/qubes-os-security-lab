#!/usr/bin/env python3
"""QubesOS/qubes-issues#11050 unlock test: label every burst frame as black lock screen, xfce4-screensaver dialog,
lightdm greeter or desktop by its nearest reference screenshot, and print each burst as a run-length sequence.

usage: frames.py <run dir>
"""
import os
import sys

from PIL import Image

RUN = sys.argv[1]
REFS = {
    "black": ["stock-a1-locked", "noxss-a1-locked"],
    "xfce-dialog": ["stock-a1-p1-xfce", "noxss-c1-p1-xfce", "stock-b3-p1-xfce"],
    "greeter": ["stock-d1-p1-greeter", "noxss-d2-p1-greeter", "stock-s1-quick-locked"],
    "desktop": ["stock-a1-end", "noxss-c1-end", "stock-b3-end", "stock-d3-end"],
}
SIZE = (80, 50)


def small(path):
    return list(Image.open(path).convert("L").resize(SIZE).getdata())


refs = [(label, small(os.path.join(RUN, "shots", name + ".png"))) for label, names in REFS.items() for name in names]


def label(path):
    px = small(path)
    dist, best = min((sum(abs(a - b) for a, b in zip(px, ref)) / len(px), lab) for lab, ref in refs)
    return best if dist < 12 else f"other({dist:.0f})"


for burst in sorted(os.listdir(os.path.join(RUN, "frames"))):
    files = sorted(os.listdir(os.path.join(RUN, "frames", burst)))
    seq = []
    for f in files:
        lab = label(os.path.join(RUN, "frames", burst, f))
        if seq and seq[-1][0] == lab:
            seq[-1][1] += 1
        else:
            seq.append([lab, 1])
    print(f"{burst}: " + " -> ".join(f"{lab} x{n}" for lab, n in seq))
