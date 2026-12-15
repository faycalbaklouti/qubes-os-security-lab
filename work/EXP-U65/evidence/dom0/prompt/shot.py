#!/usr/bin/python3
"""Save a PNG of the whole root window of $DISPLAY. usage: shot.py OUT.png"""
import sys

from PIL import Image
from Xlib import X, display

d = display.Display()
root = d.screen().root
g = root.get_geometry()
raw = root.get_image(0, 0, g.width, g.height, X.ZPixmap, 0xffffffff).data
Image.frombytes("RGB", (g.width, g.height), raw, "raw", "BGRX").save(sys.argv[1])
print(sys.argv[1], g.width, g.height)
