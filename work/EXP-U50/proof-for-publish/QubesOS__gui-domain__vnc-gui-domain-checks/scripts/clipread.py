#!/usr/bin/python3
"""Print the CLIPBOARD selection of this qube's X server as UTF8_STRING (or 'none')."""
import time

from Xlib import X, display

d = display.Display()
w = d.screen().root.create_window(0, 0, 1, 1, 0, d.screen().root_depth)
CLIP, UTF8, PROP = (d.intern_atom(n) for n in ("CLIPBOARD", "UTF8_STRING", "U50CLIP"))
w.convert_selection(CLIP, UTF8, PROP, X.CurrentTime)
d.flush()
t0 = time.time()
result = "none (no reply)"
while time.time() - t0 < 3:
    if d.pending_events():
        e = d.next_event()
        if e.type == X.SelectionNotify:
            if e.property == X.NONE:
                result = "none (no owner or refused)"
            else:
                v = w.get_full_property(PROP, X.AnyPropertyType)
                result = v.value.decode(errors="replace") if v else "none (empty)"
            break
    time.sleep(0.02)
print("clipboard:", result)
