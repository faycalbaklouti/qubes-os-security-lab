#!/usr/bin/python3
"""Send synthetic input to the window under test on $DISPLAY via XTEST.
  xtest_input.py moves N X Y W H   : N pointer moves inside the rectangle
  xtest_input.py keys N            : N presses+releases of the 'a' key to the focused window"""
import sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
mode, n = sys.argv[1], int(sys.argv[2])
t = time.monotonic()
if mode == "moves":
    x, y, w, h = map(int, sys.argv[3:7])
    for i in range(n):
        xtest.fake_input(d, X.MotionNotify, x=x + (i * 7) % w, y=y + (i * 13) % h)
        if i % 20 == 0:
            d.sync(); time.sleep(0.002)
else:
    kc = d.keysym_to_keycode(XK.string_to_keysym("a"))
    for i in range(n):
        xtest.fake_input(d, X.KeyPress, kc); xtest.fake_input(d, X.KeyRelease, kc)
        if i % 10 == 0:
            d.sync(); time.sleep(0.005)
d.sync()
print("%s %d sent in %.2f s" % (mode, n, time.monotonic() - t))
