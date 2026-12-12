#!/usr/bin/python3
"""Print viewable override-redirect top-level windows on $DISPLAY: id x y w h [class]. Optional argv[1]: WM_CLASS substring filter."""
import sys
from Xlib import display, X
d = display.Display()
root = d.screen().root
flt = sys.argv[1] if len(sys.argv) > 1 else None
for w in root.query_tree().children:
    try:
        a = w.get_attributes()
        if not a.override_redirect or a.map_state != X.IsViewable:
            continue
        g = w.get_geometry()
        cls = w.get_wm_class() or ("", "")
        if flt and not any(flt in c for c in cls):
            continue
        print(hex(w.id), g.x, g.y, g.width, g.height, cls[0])
    except Exception:
        pass
