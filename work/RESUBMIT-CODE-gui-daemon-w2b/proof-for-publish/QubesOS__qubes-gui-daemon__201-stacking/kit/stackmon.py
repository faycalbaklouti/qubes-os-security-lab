#!/usr/bin/python3
"""stackmon.py <seconds> <locker window id>: sample the stacking order of $DISPLAY's top-level
windows as fast as possible; count the samples in which an override-redirect window other than the
locker is mapped, and those in which such a window is mapped above the locker."""
import ctypes
import ctypes.util
import sys
import time

secs, locker = float(sys.argv[1]), int(sys.argv[2], 0)
x = ctypes.cdll.LoadLibrary(ctypes.util.find_library("X11"))


class XWindowAttributes(ctypes.Structure):
    _fields_ = [("x", ctypes.c_int), ("y", ctypes.c_int), ("width", ctypes.c_int), ("height", ctypes.c_int),
                ("border_width", ctypes.c_int), ("depth", ctypes.c_int), ("visual", ctypes.c_void_p),
                ("root", ctypes.c_ulong), ("c_class", ctypes.c_int), ("bit_gravity", ctypes.c_int),
                ("win_gravity", ctypes.c_int), ("backing_store", ctypes.c_int), ("backing_planes", ctypes.c_ulong),
                ("backing_pixel", ctypes.c_ulong), ("save_under", ctypes.c_int), ("colormap", ctypes.c_ulong),
                ("map_installed", ctypes.c_int), ("map_state", ctypes.c_int), ("all_event_masks", ctypes.c_long),
                ("your_event_mask", ctypes.c_long), ("do_not_propagate_mask", ctypes.c_long),
                ("override_redirect", ctypes.c_int), ("screen", ctypes.c_void_p)]


x.XOpenDisplay.restype = ctypes.c_void_p
x.XOpenDisplay.argtypes = [ctypes.c_char_p]
x.XDefaultRootWindow.restype = ctypes.c_ulong
x.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
                         ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)), ctypes.POINTER(ctypes.c_uint)]
x.XGetWindowAttributes.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(XWindowAttributes)]
x.XFree.argtypes = [ctypes.c_void_p]
d = x.XOpenDisplay(None)
if not d:
    sys.exit("cannot open display")
root = x.XDefaultRootWindow(d)
samples = mapped = above = 0
t0 = time.time()
while time.time() - t0 < secs:
    r, p, ch, n = ctypes.c_ulong(), ctypes.c_ulong(), ctypes.POINTER(ctypes.c_ulong)(), ctypes.c_uint()
    if not x.XQueryTree(d, root, ctypes.byref(r), ctypes.byref(p), ctypes.byref(ch), ctypes.byref(n)):
        continue
    order = [ch[i] for i in range(n.value)]
    if n.value:
        x.XFree(ch)
    if locker not in order:
        continue
    lpos = order.index(locker)
    shown = up = False
    for i, w in enumerate(order):
        if w == locker:
            continue
        a = XWindowAttributes()
        if x.XGetWindowAttributes(d, w, ctypes.byref(a)) and a.override_redirect and a.map_state == 2:
            shown = True
            up = up or i > lpos
    samples += 1
    mapped += shown
    above += up
dt = time.time() - t0
print(f"{samples} samples in {dt:.1f} s: a qube popup was mapped in {mapped}, "
      f"and mapped above the stand-in locker in {above}")
