#!/usr/bin/python3
"""usage: keepabove.py LOG  (qube side: a window that asks for keep-above, then fullscreen)"""
import sys
import time
from Xlib import X, Xatom, display, protocol

lg = open(sys.argv[1], "a")
d = display.Display()
r = d.screen().root
A = d.intern_atom
w = r.create_window(400, 220, 480, 300, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
                    background_pixel=0x00ff00, event_mask=X.StructureNotifyMask)
w.set_wm_name("Keep me on top")
w.change_property(A("_NET_WM_STATE"), Xatom.ATOM, 32, [A("_NET_WM_STATE_ABOVE")])
w.map()
d.flush()
print("%.3f mapped with _NET_WM_STATE_ABOVE set" % time.time(), file=lg, flush=True)


def request(state):
    ev = protocol.event.ClientMessage(window=w, client_type=A("_NET_WM_STATE"),
                                      data=(32, [1, A(state), 0, 1, 0]))
    r.send_event(ev, event_mask=X.SubstructureRedirectMask | X.SubstructureNotifyMask)
    d.flush()
    print("%.3f requested %s" % (time.time(), state), file=lg, flush=True)


time.sleep(5)
request("_NET_WM_STATE_ABOVE")
time.sleep(5)
request("_NET_WM_STATE_FULLSCREEN")
time.sleep(7)
w.destroy()
d.flush()
print("%.3f done" % time.time(), file=lg, flush=True)
