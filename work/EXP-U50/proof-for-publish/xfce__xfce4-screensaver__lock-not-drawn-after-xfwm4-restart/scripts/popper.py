#!/usr/bin/python3
"""Test-qube client: re-map a green override-redirect popup once a second and log every key it receives.

usage: popper.py SECONDS LOGFILE [WxH+X+Y]
"""
import sys
import time

from Xlib import X, display

secs, logpath = float(sys.argv[1]), sys.argv[2]
w, h, x, y = 360, 160, 620, 560
if len(sys.argv) > 3:
    w, rest = sys.argv[3].split("x")
    h, x, y = rest.split("+")
    w, h, x, y = int(w), int(h), int(x), int(y)
lg = open(logpath, "a")


def log(*a):
    print("%.3f" % time.time(), *a, file=lg, flush=True)


d = display.Display()
root = d.screen().root
win = root.create_window(x, y, w, h, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
                         background_pixel=0x00ff00, override_redirect=True,
                         event_mask=X.KeyPressMask | X.ButtonPressMask | X.ExposureMask)
win.set_wm_name("Notification")
log("start", "geometry=%dx%d+%d+%d" % (w, h, x, y))
t0 = time.time()
keys = 0
shown = False
while time.time() - t0 < secs:
    phase = (time.time() - t0) % 1.0
    if phase < 0.6 and not shown:
        win.map()
        win.raise_window()
        d.flush()
        shown = True
        log("map")
    elif phase >= 0.6 and shown:
        win.unmap()
        d.flush()
        shown = False
        log("unmap")
    while d.pending_events():
        e = d.next_event()
        if e.type == X.KeyPress:
            keys += 1
            log("key", e.detail)
        elif e.type == X.ButtonPress:
            log("button", e.detail)
    time.sleep(0.02)
win.unmap()
d.flush()
log("end", "keys=%d" % keys)
