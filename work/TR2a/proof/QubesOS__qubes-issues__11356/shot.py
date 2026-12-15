#!/usr/bin/python3
"""Save dom0's whole root window ($DISPLAY) as PNG: shot.py <out.png>"""
import sys
from Xlib import display, X
from PIL import Image
d = display.Display(); root = d.screen().root; g = root.get_geometry()
raw = root.get_image(0, 0, g.width, g.height, X.ZPixmap, 0xffffffff).data
Image.frombytes("RGB", (g.width, g.height), raw, "raw", "BGRX").save(sys.argv[1])
print("shot", sys.argv[1], "%dx%d" % (g.width, g.height))
