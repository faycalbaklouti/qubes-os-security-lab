#!/usr/bin/python3
"""Describe the xfce4-screensaver top-level windows on $DISPLAY (attributes, depth, own content)."""
from Xlib import X, display
from Xlib.error import BadDrawable, BadMatch, BadWindow

d = display.Display()
root = d.screen().root
for i, w in enumerate(root.query_tree().children):
    try:
        cls = w.get_wm_class()
        name = w.get_wm_name()
        if not ((cls and "screensaver" in " ".join(cls)) or (name and "screensaver" in str(name))):
            continue
        a = w.get_attributes()
        g = w.get_geometry()
        line = "stack#%d id=0x%x name=%r class=%r map_state=%d override_redirect=%d depth=%d class=%d geom=%dx%d+%d+%d" % (
            i, w.id, name, cls, a.map_state, a.override_redirect, g.depth, a.win_class, g.width, g.height, g.x, g.y)
        if a.map_state == X.IsViewable and g.width > 100:
            raw = w.get_image(0, 0, min(g.width, 64), min(g.height, 64), X.ZPixmap, 0xffffffff).data
            px = set(raw[j:j + 3] for j in range(0, len(raw), 4))
            line += " own_content_colors_in_64x64=%d sample=%s" % (len(px), sorted(p.hex() for p in px)[:4])
        print(line)
    except (BadWindow, BadDrawable, BadMatch) as ex:
        print("window vanished:", ex)
