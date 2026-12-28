#!/usr/bin/env python3
"""Minimal guest X11 reproducer for xfwm4 managed-window border/titlebar bypass (W5-1-01).
Run inside any AppVM (DISPLAY=:0) with default allow_fullscreen=false.
"""
import ctypes, time

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]; x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XDefaultScreen.argtypes = [ctypes.c_void_p]; x11.XDefaultScreen.restype = ctypes.c_int
x11.XRootWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]; x11.XRootWindow.restype = ctypes.c_ulong
x11.XDisplayWidth.argtypes = [ctypes.c_void_p, ctypes.c_int]; x11.XDisplayWidth.restype = ctypes.c_int
x11.XDisplayHeight.argtypes = [ctypes.c_void_p, ctypes.c_int]; x11.XDisplayHeight.restype = ctypes.c_int
x11.XCreateSimpleWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_int, ctypes.c_uint, ctypes.c_uint, ctypes.c_uint, ctypes.c_ulong, ctypes.c_ulong]
x11.XCreateSimpleWindow.restype = ctypes.c_ulong
x11.XStoreName.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_char_p]
x11.XMapWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XMoveResizeWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_int, ctypes.c_uint, ctypes.c_uint]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XDestroyWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]

dpy = x11.XOpenDisplay(b":0")
scr = x11.XDefaultScreen(dpy)
root = x11.XRootWindow(dpy, scr)
sw, sh = x11.XDisplayWidth(dpy, scr), x11.XDisplayHeight(dpy, scr)
win = x11.XCreateSimpleWindow(dpy, root, 160, 120, 560, 340, 0, 0x000000, 0xCC2222)
x11.XStoreName(dpy, win, b"W5-1-01-TEST-MANAGED")
x11.XMapWindow(dpy, win); x11.XSync(dpy, 0)
time.sleep(2.0)
x11.XMoveResizeWindow(dpy, win, -10, -1, sw + 20, sh + 20); x11.XSync(dpy, 0)
time.sleep(8.0)
x11.XDestroyWindow(dpy, win); x11.XSync(dpy, 0)
x11.XCloseDisplay(dpy)
