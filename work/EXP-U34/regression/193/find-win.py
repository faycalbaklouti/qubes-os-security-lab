#!/usr/bin/python3
import sys
import time

from Xlib import X, display, error

name, timeout = sys.argv[1], float(sys.argv[2])
d = display.Display()
root = d.screen().root
NET_WM_NAME = d.intern_atom("_NET_WM_NAME")
UTF8 = d.intern_atom("UTF8_STRING")


def title(w):
    p = w.get_full_property(NET_WM_NAME, UTF8)
    if p and p.value:
        v = p.value
        return v.decode("utf-8", "replace") if isinstance(v, bytes) else str(v)
    n = w.get_wm_name()
    return n.decode("latin-1") if isinstance(n, bytes) else n


def walk(w, out):
    try:
        children = w.query_tree().children
    except error.XError:
        return
    for c in children:
        try:
            n = title(c)
            if n and name in n:
                a = c.get_attributes()
                g = c.get_geometry()
                parent = c.query_tree().parent
                out.append(
                    "window %s name=%r override_redirect=%d mapped=%s parent_is_root=%s geometry=%dx%d+%d+%d"
                    % (hex(c.id), n, a.override_redirect, a.map_state == X.IsViewable,
                       parent.id == root.id, g.width, g.height, g.x, g.y))
        except error.XError:
            continue
        walk(c, out)


end = time.time() + timeout
while time.time() < end:
    found = []
    walk(root, found)
    if found:
        print("\n".join(found))
        sys.exit(0)
    time.sleep(2)
print("no window named %r within %d s" % (name, timeout))
sys.exit(1)
