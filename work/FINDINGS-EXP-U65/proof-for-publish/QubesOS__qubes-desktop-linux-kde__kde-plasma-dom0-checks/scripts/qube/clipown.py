#!/usr/bin/python3
"""Own the CLIPBOARD selection with TEXT for SECONDS, serving UTF8_STRING/STRING/TARGETS.

usage: clipown.py TEXT SECONDS
"""
import sys
import time

from Xlib import X, Xatom, display
from Xlib.protocol import event

text, secs = sys.argv[1].encode(), float(sys.argv[2])
d = display.Display()
w = d.screen().root.create_window(0, 0, 1, 1, 0, d.screen().root_depth)
CLIP, UTF8, TARGETS = (d.intern_atom(n) for n in ("CLIPBOARD", "UTF8_STRING", "TARGETS"))
w.set_selection_owner(CLIP, X.CurrentTime)
d.flush()
print("owner set:", d.get_selection_owner(CLIP) == w, flush=True)
t0 = time.time()
while time.time() - t0 < secs:
    while d.pending_events():
        e = d.next_event()
        if e.type == X.SelectionRequest:
            prop = e.property or e.target
            if e.target == TARGETS:
                e.requestor.change_property(prop, Xatom.ATOM, 32, [TARGETS, UTF8, Xatom.STRING])
            elif e.target in (UTF8, Xatom.STRING):
                e.requestor.change_property(prop, e.target, 8, text)
            else:
                prop = X.NONE
            e.requestor.send_event(event.SelectionNotify(time=e.time, requestor=e.requestor,
                                                         selection=e.selection, target=e.target,
                                                         property=prop))
            d.flush()
            print("served", d.get_atom_name(e.target), flush=True)
        elif e.type == X.SelectionClear:
            print("lost ownership", flush=True)
    time.sleep(0.02)
