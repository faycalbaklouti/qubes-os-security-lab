#!/usr/bin/env python3
import ctypes, os

libX11 = ctypes.CDLL("libX11.so.6")
libX11.XOpenDisplay.restype = ctypes.c_void_p
libX11.XOpenDisplay.argtypes = [ctypes.c_char_p]
libX11.XDefaultRootWindow.restype = ctypes.c_ulong
libX11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
libX11.XQueryPointer.restype = ctypes.c_int
libX11.XQueryPointer.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_uint),
]
libX11.XCloseDisplay.argtypes = [ctypes.c_void_p]

dpy = libX11.XOpenDisplay(os.environ.get("DISPLAY", ":0").encode())
if not dpy:
    print("ERR_NO_DISPLAY")
    raise SystemExit(1)
root = libX11.XDefaultRootWindow(dpy)
root_ret = ctypes.c_ulong()
child_ret = ctypes.c_ulong()
rx = ctypes.c_int(); ry = ctypes.c_int()
wx = ctypes.c_int(); wy = ctypes.c_int()
mask = ctypes.c_uint()
libX11.XQueryPointer(
    dpy, root,
    ctypes.byref(root_ret), ctypes.byref(child_ret),
    ctypes.byref(rx), ctypes.byref(ry),
    ctypes.byref(wx), ctypes.byref(wy),
    ctypes.byref(mask),
)
libX11.XCloseDisplay(dpy)
print(f"x={rx.value} y={ry.value} mask=0x{mask.value:x}")
