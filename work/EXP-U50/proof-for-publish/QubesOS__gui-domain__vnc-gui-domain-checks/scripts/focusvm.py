#!/usr/bin/python3
"""Print the X id of the first mapped client window that qubes-guid created for qube VMNAME.

usage: focusvm.py VMNAME
"""
import sys

from Xlib import X, display
from Xlib.error import BadDrawable, BadMatch, BadWindow

d = display.Display()
atom = d.intern_atom("_QUBES_VMNAME")


def walk(win, depth):
    try:
        kids = win.query_tree().children
    except (BadWindow, BadDrawable):
        return None
    for c in kids:
        try:
            p = c.get_full_property(atom, X.AnyPropertyType)
            if p and p.value.decode() == sys.argv[1] and c.get_attributes().map_state == X.IsViewable:
                return c.id
        except (BadWindow, BadDrawable, BadMatch):
            continue
        if depth:
            found = walk(c, depth - 1)
            if found:
                return found
    return None


wid = walk(d.screen().root, 2)
if not wid:
    sys.exit("no mapped window of %s" % sys.argv[1])
print(wid)
