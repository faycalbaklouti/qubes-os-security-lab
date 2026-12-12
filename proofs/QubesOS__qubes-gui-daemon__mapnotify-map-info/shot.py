#!/usr/bin/env python3
"""Save the whole X root window (the full dom0 screen) as PNG.
usage: DISPLAY=:0 python3 shot.py out.png"""
import sys
import gi
gi.require_version('Gdk', '3.0')
from gi.repository import Gdk  # noqa: E402

root = Gdk.get_default_root_window()
w, h = root.get_width(), root.get_height()
pb = Gdk.pixbuf_get_from_window(root, 0, 0, w, h)
pb.savev(sys.argv[1], 'png', [], [])
print('saved %s %dx%d' % (sys.argv[1], w, h))
