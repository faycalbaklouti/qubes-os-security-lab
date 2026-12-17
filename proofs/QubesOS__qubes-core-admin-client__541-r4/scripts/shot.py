#!/usr/bin/python3
"""Save the whole X screen of DISPLAY as a PNG file (argv[1])."""
import sys

from PIL import Image
from Xlib import X, display

root = display.Display().screen().root
geometry = root.get_geometry()
raw = root.get_image(0, 0, geometry.width, geometry.height, X.ZPixmap,
                     0xffffffff)
Image.frombytes('RGB', (geometry.width, geometry.height), raw.data, 'raw',
                'BGRX').save(sys.argv[1])
