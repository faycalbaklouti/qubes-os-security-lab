#!/usr/bin/python3
"""Deny every open qrexec confirmation dialog by closing its window.

Closing the window (WM_DELETE_WINDOW) denies the call: qrexec_policy_agent.py
resolves delete-event with _confirmed still None, so confirm_rpc() returns
False. Prints each dialog it closed and exits 1 if one is still open after 10 s.
"""
import sys
import time

from Xlib import X, display
from Xlib.error import BadDrawable, BadMatch, BadWindow
from Xlib.protocol import event

TITLE = "Operation execution"
ERRORS = (BadWindow, BadDrawable, BadMatch)
d = display.Display()
root = d.screen().root
CLIENTS = d.intern_atom("_NET_CLIENT_LIST")
NET_WM_NAME = d.intern_atom("_NET_WM_NAME")
UTF8 = d.intern_atom("UTF8_STRING")
WM_PROTOCOLS = d.intern_atom("WM_PROTOCOLS")
WM_DELETE_WINDOW = d.intern_atom("WM_DELETE_WINDOW")


def title(win):
    try:
        prop = win.get_full_property(NET_WM_NAME, UTF8)
        return prop.value.decode() if prop else (win.get_wm_name() or "")
    except ERRORS:
        return ""


def dialogs():
    prop = root.get_full_property(CLIENTS, X.AnyPropertyType)
    wins = [d.create_resource_object("window", w) for w in (prop.value if prop else [])]
    return [w for w in wins if TITLE in title(w)]


for win in dialogs():
    win.send_event(
        event.ClientMessage(
            window=win,
            client_type=WM_PROTOCOLS,
            data=(32, [WM_DELETE_WINDOW, X.CurrentTime, 0, 0, 0]),
        ),
        event_mask=X.NoEventMask,
    )
    print(f"closed dialog 0x{win.id:x} (denied)", flush=True)
d.flush()
end = time.monotonic() + 10
while dialogs() and time.monotonic() < end:
    time.sleep(0.2)
left = len(dialogs())
print(f"dialogs still open: {left}")
sys.exit(1 if left else 0)
