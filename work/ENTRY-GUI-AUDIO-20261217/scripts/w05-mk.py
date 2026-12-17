#!/usr/bin/python3
# Row W05 harness (throwaway qube): windows 0 and 1 share an ASCII title with Pango markup;
# only window 0 then asks for attention, window 1 is the control.
import ctypes
import sys

import gi

gi.require_version('Gtk', '3.0')
gi.require_version('GdkX11', '3.0')
from gi.repository import GdkX11, GLib, Gtk  # noqa: E402,F401

N = int(sys.argv[1]) if len(sys.argv) > 1 else 24
MARK = 'EGA<span foreground="red" size="x-large">RED</span>&#x263A;&#x2588;'
CLIENT_MESSAGE = 33
NET_WM_STATE_ADD = 1
SOURCE_APPLICATION = 1
SUBSTRUCTURE_NOTIFY_MASK = 1 << 19
SUBSTRUCTURE_REDIRECT_MASK = 1 << 20


class XClientMessageEvent(ctypes.Structure):
    _fields_ = [('type', ctypes.c_int), ('serial', ctypes.c_ulong),
                ('send_event', ctypes.c_int), ('display', ctypes.c_void_p),
                ('window', ctypes.c_ulong), ('message_type', ctypes.c_ulong),
                ('format', ctypes.c_int), ('data', ctypes.c_long * 5)]


class XEvent(ctypes.Union):
    _fields_ = [('xclient', XClientMessageEvent), ('pad', ctypes.c_long * 24)]


wins = []


def make(i):
    w = Gtk.Window(title=MARK if i < 2 else 'egamk-%02d' % i)
    w.set_default_size(220, 90)
    w.add(Gtk.Label(label='egamk window %d' % i))
    w.show_all()
    wins.append(w)
    print('window %d 0x%x' % (i, w.get_window().get_xid()), flush=True)
    return False


def attention():
    x = ctypes.CDLL('libX11.so.6')
    x.XOpenDisplay.restype = ctypes.c_void_p
    x.XOpenDisplay.argtypes = [ctypes.c_char_p]
    x.XInternAtom.restype = ctypes.c_ulong
    x.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
    x.XDefaultRootWindow.restype = ctypes.c_ulong
    x.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
    x.XSendEvent.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int,
                             ctypes.c_long, ctypes.c_void_p]
    x.XFlush.argtypes = [ctypes.c_void_p]
    dpy = x.XOpenDisplay(None)
    ev = XEvent()
    ev.xclient.type = CLIENT_MESSAGE
    ev.xclient.send_event = 1
    ev.xclient.display = dpy
    ev.xclient.window = wins[0].get_window().get_xid()
    ev.xclient.message_type = x.XInternAtom(dpy, b'_NET_WM_STATE', 0)
    ev.xclient.format = 32
    ev.xclient.data[0] = NET_WM_STATE_ADD
    ev.xclient.data[1] = x.XInternAtom(dpy, b'_NET_WM_STATE_DEMANDS_ATTENTION', 0)
    ev.xclient.data[2] = 0
    ev.xclient.data[3] = SOURCE_APPLICATION
    mask = SUBSTRUCTURE_NOTIFY_MASK | SUBSTRUCTURE_REDIRECT_MASK
    rc = x.XSendEvent(dpy, x.XDefaultRootWindow(dpy), 0, mask, ctypes.byref(ev))
    x.XFlush(dpy)
    print('attention sent for 0x%x rc=%d' % (ev.xclient.window, rc), flush=True)
    return False


for n in range(N):
    GLib.timeout_add(300 * (n + 1), make, n)
GLib.timeout_add(300 * (N + 1) + 3000, attention)
Gtk.main()
