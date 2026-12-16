#!/usr/bin/python3
"""standin.py <seconds>: map a full-screen override-redirect window whose WM_CLASS is that of
xfce4-screensaver's lock window on $DISPLAY, raise it to the top, print its id, keep it for <seconds>."""
import ctypes
import ctypes.util
import sys
import time

x = ctypes.cdll.LoadLibrary(ctypes.util.find_library("X11"))


class XSetWindowAttributes(ctypes.Structure):
    _fields_ = [("background_pixmap", ctypes.c_ulong), ("background_pixel", ctypes.c_ulong),
                ("border_pixmap", ctypes.c_ulong), ("border_pixel", ctypes.c_ulong),
                ("bit_gravity", ctypes.c_int), ("win_gravity", ctypes.c_int),
                ("backing_store", ctypes.c_int), ("backing_planes", ctypes.c_ulong),
                ("backing_pixel", ctypes.c_ulong), ("save_under", ctypes.c_int),
                ("event_mask", ctypes.c_long), ("do_not_propagate_mask", ctypes.c_long),
                ("override_redirect", ctypes.c_int), ("colormap", ctypes.c_ulong),
                ("cursor", ctypes.c_ulong)]


class XClassHint(ctypes.Structure):
    _fields_ = [("res_name", ctypes.c_char_p), ("res_class", ctypes.c_char_p)]


x.XOpenDisplay.restype = ctypes.c_void_p
x.XOpenDisplay.argtypes = [ctypes.c_char_p]
x.XDefaultRootWindow.restype = ctypes.c_ulong
x.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x.XDisplayWidth.argtypes = [ctypes.c_void_p, ctypes.c_int]
x.XDisplayHeight.argtypes = [ctypes.c_void_p, ctypes.c_int]
x.XCreateWindow.restype = ctypes.c_ulong
x.XCreateWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_int, ctypes.c_uint,
                            ctypes.c_uint, ctypes.c_uint, ctypes.c_int, ctypes.c_uint, ctypes.c_void_p,
                            ctypes.c_ulong, ctypes.POINTER(XSetWindowAttributes)]
x.XSetClassHint.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(XClassHint)]
x.XMapRaised.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x.XFlush.argtypes = [ctypes.c_void_p]
d = x.XOpenDisplay(None)
if not d:
    sys.exit("cannot open display")
root = x.XDefaultRootWindow(d)
attrs = XSetWindowAttributes(background_pixel=0, override_redirect=1)
CW_BACK_PIXEL, CW_OVERRIDE_REDIRECT = 1 << 1, 1 << 9
w = x.XCreateWindow(d, root, 0, 0, x.XDisplayWidth(d, 0), x.XDisplayHeight(d, 0), 0, 0, 1, None,
                    CW_BACK_PIXEL | CW_OVERRIDE_REDIRECT, ctypes.byref(attrs))
hint = XClassHint(b"xfce4-screensaver", b"Xfce4-screensaver")
x.XSetClassHint(d, w, ctypes.byref(hint))
x.XMapRaised(d, w)
x.XFlush(d)
print("stand-in locker window 0x%x" % w, flush=True)
time.sleep(float(sys.argv[1]))
