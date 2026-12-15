#!/usr/bin/python3
from Xlib import X, display

STATUS = {0: "GrabSuccess", 1: "AlreadyGrabbed", 2: "GrabInvalidTime", 3: "GrabNotViewable", 4: "GrabFrozen"}
d = display.Display()
root = d.screen().root
kb = root.grab_keyboard(False, X.GrabModeAsync, X.GrabModeAsync, X.CurrentTime)
if kb == 0:
    d.ungrab_keyboard(X.CurrentTime)
ptr = root.grab_pointer(False, 0, X.GrabModeAsync, X.GrabModeAsync, X.NONE, X.NONE, X.CurrentTime)
if ptr == 0:
    d.ungrab_pointer(X.CurrentTime)
d.sync()
print("keyboard grab:", STATUS.get(kb, kb), "| pointer grab:", STATUS.get(ptr, ptr))
