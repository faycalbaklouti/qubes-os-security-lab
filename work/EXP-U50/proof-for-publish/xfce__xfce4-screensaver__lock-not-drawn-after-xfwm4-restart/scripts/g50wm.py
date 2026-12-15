#!/usr/bin/python3
"""Kill the GUI domain's window manager once and record the whole screen and which qube windows keep a frame.

usage: g50wm.py OUTDIR SIGNAL SECONDS   (run as root in the GUI domain)
"""
import os
import signal
import subprocess
import sys
import time

from PIL import Image
from Xlib import X, display
from Xlib.error import BadDrawable, BadWindow

out, signame, secs = sys.argv[1], sys.argv[2], float(sys.argv[3])
os.makedirs(os.path.join(out, "frames"), exist_ok=True)
os.environ.update(DISPLAY=":0", XAUTHORITY="/run/lightdm/user/xauthority")
d = display.Display()
root = d.screen().root
geo = root.get_geometry()
VMNAME = d.intern_atom("_QUBES_VMNAME")
lg = open(os.path.join(out, "wm.log"), "w")


def log(*a):
    print("%.3f" % time.time(), *a, file=lg, flush=True)


def wm_pids():
    return subprocess.run(["pgrep", "-x", "xfwm4"], capture_output=True, text=True).stdout.split()


def qube_windows():
    framed, bare = [], []
    for w in root.query_tree().children:
        try:
            if w.get_attributes().map_state != X.IsViewable:
                continue
            p = w.get_full_property(VMNAME, X.AnyPropertyType)
            if p:
                bare.append(p.value.decode())
                continue
            for c in w.query_tree().children:
                p = c.get_full_property(VMNAME, X.AnyPropertyType)
                if p:
                    framed.append(p.value.decode())
        except (BadWindow, BadDrawable):
            continue
    return framed, bare


log("start", "xfwm4", wm_pids(), "qube windows framed/bare", qube_windows())
t0 = time.time()
n = 0
killed = False
while time.time() - t0 < secs:
    t = time.time()
    if not killed and t - t0 > 2:
        for p in wm_pids():
            os.kill(int(p), getattr(signal, "SIG" + signame))
            log("kill", signame, p)
        killed = True
    raw = root.get_image(0, 0, geo.width, geo.height, X.ZPixmap, 0xffffffff).data
    Image.frombytes("RGB", (geo.width, geo.height), raw, "raw", "BGRX").save(
        os.path.join(out, "frames", "f%05d.png" % n), compress_level=1)
    framed, bare = qube_windows()
    log("frame", n, "xfwm4", wm_pids(), "framed", framed, "bare", bare)
    n += 1
    time.sleep(max(0, 0.25 - (time.time() - t)))
log("end", "xfwm4", wm_pids())
