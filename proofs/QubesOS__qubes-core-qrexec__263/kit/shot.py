#!/usr/bin/env python3
import sys

import gi

gi.require_version("Gdk", "3.0")
from gi.repository import Gdk  # noqa: E402

root = Gdk.get_default_root_window()
width, height = root.get_width(), root.get_height()
pixbuf = Gdk.pixbuf_get_from_window(root, 0, 0, width, height)
pixbuf.savev(sys.argv[1], "png", [], [])
pixels = pixbuf.get_pixels()
step = pixbuf.get_n_channels()
colours = {bytes(pixels[i : i + 3]) for i in range(0, len(pixels), step * 97)}
print("saved %s %dx%d, %d distinct colours sampled" % (sys.argv[1], width, height, len(colours)))
