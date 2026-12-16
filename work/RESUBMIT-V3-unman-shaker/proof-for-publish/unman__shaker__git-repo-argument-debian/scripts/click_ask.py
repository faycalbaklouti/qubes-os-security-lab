#!/usr/bin/python3
"""Act as the user at the dom0 screen for one qrexec "ask" prompt.

usage: click_ask.py SHOT.png
Waits up to 60 s for the confirmation dialog, then for its OK button to be
enabled: qrexec_policy_agent.py keeps OK disabled until the window has held
the focus for 1 s (FocusStealingHelper). Enabled is read from the screen: the
OK label turns from grey to dark on the dialog's light background. Before
GTK has drawn the dialog the area shows the dark desktop, so both are checked.
Saves a whole-screen PNG and presses Enter
in the Target box, which has the focus; if the dialog stays open, clicks OK
with the mouse. Reports which input answered the prompt.
"""
import sys
import time

from PIL import Image
from Xlib import X, XK, display
from Xlib.error import BadDrawable, BadMatch, BadWindow
from Xlib.ext import xtest

TITLE = "Operation execution"
ERRORS = (BadWindow, BadDrawable, BadMatch)
OK_AREA = (-100, -44, -14, -14)
OK_CENTER = (-57, -29)
DARK_PIXELS_WHEN_ENABLED = 20
LIGHT_SHARE_WHEN_DRAWN = 0.6
d = display.Display()
root = d.screen().root
CLIENTS = d.intern_atom("_NET_CLIENT_LIST")
ACTIVE = d.intern_atom("_NET_ACTIVE_WINDOW")
NET_WM_NAME = d.intern_atom("_NET_WM_NAME")
UTF8 = d.intern_atom("UTF8_STRING")
T0 = time.monotonic()


def log(msg):
    print(f"{time.monotonic() - T0:7.2f}s {msg}", flush=True)


def title(win):
    try:
        prop = win.get_full_property(NET_WM_NAME, UTF8)
        return prop.value.decode() if prop else ""
    except ERRORS:
        return ""


def find_dialog():
    prop = root.get_full_property(CLIENTS, X.AnyPropertyType)
    for wid in prop.value if prop else []:
        win = d.create_resource_object("window", wid)
        if TITLE in title(win):
            return win
    return None


def focus_ids():
    active = root.get_full_property(ACTIVE, X.AnyPropertyType)
    focus = d.get_input_focus().focus
    return (active.value[0] if active else 0), getattr(focus, "id", focus)


def wait_for(pred, seconds):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        value = pred()
        if value:
            return value
        time.sleep(0.1)
    return None


def grab(x, y, width, height):
    raw = root.get_image(x, y, width, height, X.ZPixmap, 0xFFFFFFFF)
    return Image.frombytes("RGB", (width, height), raw.data, "raw", "BGRX")


def click(x, y):
    xtest.fake_input(d, X.MotionNotify, x=x, y=y)
    xtest.fake_input(d, X.ButtonPress, 1)
    xtest.fake_input(d, X.ButtonRelease, 1)
    d.sync()


def press_enter():
    key = d.keysym_to_keycode(XK.string_to_keysym("Return"))
    xtest.fake_input(d, X.KeyPress, key)
    xtest.fake_input(d, X.KeyRelease, key)
    d.sync()


dialog = wait_for(find_dialog, 60)
if dialog is None:
    log("no confirmation dialog within 60 s")
    sys.exit(1)
origin = root.translate_coords(dialog, 0, 0)
geo = dialog.get_geometry()
right, bottom = origin.x + geo.width, origin.y + geo.height
active, focus = focus_ids()
log(f"dialog mapped: 0x{dialog.id:x} {title(dialog)!r} at {origin.x},{origin.y} {geo.width}x{geo.height}; "
    f"active window 0x{active:x}, keyboard focus 0x{focus:x}")
x0, y0, x1, y1 = right + OK_AREA[0], bottom + OK_AREA[1], right + OK_AREA[2], bottom + OK_AREA[3]


def ok_enabled():
    values = list(grab(x0, y0, x1 - x0, y1 - y0).convert("L").getdata())
    drawn = sum(1 for value in values if value > 200) > LIGHT_SHARE_WHEN_DRAWN * len(values)
    return drawn and sum(1 for value in values if value < 100) > DARK_PIXELS_WHEN_ENABLED


if not wait_for(ok_enabled, 20):
    active, focus = focus_ids()
    log(f"OK still disabled after 20 s (active window 0x{active:x}, keyboard focus 0x{focus:x})")
    sys.exit(1)
log("OK is enabled")
screen = root.get_geometry()
grab(0, 0, screen.width, screen.height).save(sys.argv[1])
log(f"whole screen saved: {sys.argv[1]} ({screen.width}x{screen.height})")
active, focus = focus_ids()
press_enter()
log(f"pressed Enter (active window 0x{active:x}, keyboard focus 0x{focus:x})")
if wait_for(lambda: find_dialog() is None, 3):
    log("dialog closed after Enter")
    sys.exit(0)
click(right + OK_CENTER[0], bottom + OK_CENTER[1])
log(f"dialog still open after Enter; clicked OK at {right + OK_CENTER[0]},{bottom + OK_CENTER[1]}")
closed = wait_for(lambda: find_dialog() is None, 5)
log("dialog closed after the click on OK" if closed else "dialog still open 5 s after the click")
sys.exit(0 if closed else 1)
