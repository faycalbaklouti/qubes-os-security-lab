#!/usr/bin/python3
"""Print key events that reach one X window. Usage: keylisten.py WINDOW_ID SECONDS"""
import select
import sys
import time

from Xlib import X, display

dpy = display.Display()
win = dpy.create_resource_object("window", int(sys.argv[1], 0))
win.change_attributes(event_mask=X.KeyPressMask | X.KeyReleaseMask |
                      X.FocusChangeMask)
dpy.sync()
end = time.monotonic() + float(sys.argv[2])
while time.monotonic() < end:
    if not dpy.pending_events():
        select.select([dpy], [], [], 0.2)
    while dpy.pending_events():
        ev = dpy.next_event()
        kind = {X.KeyPress: "KeyPress", X.KeyRelease: "KeyRelease",
                X.FocusIn: "FocusIn", X.FocusOut: "FocusOut"}.get(
                    ev.type, str(ev.type))
        detail = getattr(ev, "detail", "")
        state = getattr(ev, "state", "")
        print(f"{kind} window=0x{ev.window.id:x} detail={detail} "
              f"state={state} send_event={ev.send_event}", flush=True)
