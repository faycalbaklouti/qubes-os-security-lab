import os
import sys

os.environ.setdefault("DISPLAY", ":0")
os.environ.setdefault("XAUTHORITY", "/run/lightdm/user/xauthority")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from Xlib import display
import t42_dom0_measure as m

d = display.Display()
root = d.screen().root
g = root.get_geometry()
raw, px = m.grab_root(d, g.width, g.height)
if len(sys.argv) > 1:
    m.save_png(sys.argv[1], raw, g.width, g.height)
black = sum(1 for p in px if p == 0) / len(px)
print("black=%.3f colours=%d" % (black, len(set(px))))
