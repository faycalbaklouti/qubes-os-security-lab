#!/usr/bin/python3
"""lockmon.py <seconds> <qube> <label>: sample the stacking order of the top-level windows of :0 for <seconds>.

Screensaver windows are mapped override-redirect windows whose WM_CLASS name is xfce4-screensaver; qube popups are
mapped override-redirect windows with _QUBES_VMNAME = <qube>. The summary line counts the samples in which a qube
popup is mapped, in which it is above the bottom-most screensaver window and, in samples without a screensaver
window, in which it is the top-most mapped window. Once a second it also looks one level into the other top-level
windows for a mapped override-redirect window of the qube that isn't a child of the root window."""
import os
import sys
import time

os.environ.setdefault("DISPLAY", ":0")
os.environ.setdefault("XAUTHORITY", "/run/lightdm/user/xauthority")
from Xlib import X, display, error  # noqa: E402

secs, qube, label = float(sys.argv[1]), sys.argv[2], sys.argv[3]
d = display.Display()
root = d.screen().root
A_VM = d.intern_atom("_QUBES_VMNAME")
known = {}


def kind(w):
    if w.id not in known:
        saver = mine = False
        try:
            cls = w.get_wm_class()
            saver = bool(cls) and cls[0] == "xfce4-screensaver"
            p = w.get_full_property(A_VM, X.AnyPropertyType)
            v = p.value if p else b""
            mine = (v.decode(errors="replace") if isinstance(v, bytes) else str(v)) == qube
        except error.XError:
            pass
        known[w.id] = "saver" if saver else "qube" if mine else ""
    return known[w.id]


def viewable_or(w):
    try:
        a = w.get_attributes()
    except error.XError:
        return False, False
    return a.map_state == X.IsViewable, bool(a.override_redirect)


def qube_popups_in_other_windows(children):
    found = 0
    for c in children:
        if known.get(c.id) == "qube":
            continue
        try:
            grand = c.query_tree().children
        except error.XError:
            continue
        for g in grand:
            if kind(g) == "qube" and viewable_or(g) == (True, True):
                found += 1
    return found


samples = locked = mapped = above = unlocked_mapped = top = deep = inside = 0
savers_seen = set()
t0 = last_deep = time.time()
while time.time() - t0 < secs:
    try:
        children = root.query_tree().children
    except error.XError:
        continue
    savers, popups = [], []
    for i, c in enumerate(children):
        k = kind(c)
        if k and viewable_or(c) == (True, True):
            (savers if k == "saver" else popups).append(i)
            if k == "saver":
                savers_seen.add(c.id)
    samples += 1
    locked += bool(savers)
    if popups:
        mapped += 1
        if savers:
            above += max(popups) > min(savers)
        else:
            unlocked_mapped += 1
            top += not any(viewable_or(c)[0] for c in children[max(popups) + 1:])
    if time.time() - last_deep >= 1.0:
        deep += 1
        inside += qube_popups_in_other_windows(children)
        last_deep = time.time()
dt = time.time() - t0
print(f"{label}: {samples} samples in {dt:.1f} s, {locked} with a screensaver window "
      f"({len(savers_seen)} screensaver windows seen); a qube popup was mapped in {mapped}, "
      f"above the bottom-most screensaver window in {above}; without a screensaver window it was mapped in "
      f"{unlocked_mapped} and the top-most window in {top}; qube popups inside another window: {inside} "
      f"in {deep} checks", flush=True)
