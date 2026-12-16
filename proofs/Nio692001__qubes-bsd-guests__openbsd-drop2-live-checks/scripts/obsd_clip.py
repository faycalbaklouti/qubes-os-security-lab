#!/usr/local/bin/python3
import ctypes, ctypes.util, os, select, sys, time

libname = ctypes.util.find_library("X11") or "/usr/X11R6/lib/libX11.so.19.0"
if not os.path.exists(libname) and os.path.exists("/usr/lib64/libX11.so.6"):
    libname = "/usr/lib64/libX11.so.6"
x11 = ctypes.CDLL(libname)

class XSelectionRequestEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int), ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int), ("display", ctypes.c_void_p),
        ("owner", ctypes.c_ulong), ("requestor", ctypes.c_ulong),
        ("selection", ctypes.c_ulong), ("target", ctypes.c_ulong),
        ("property", ctypes.c_ulong), ("time", ctypes.c_ulong),
    ]

class XSelectionEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int), ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int), ("display", ctypes.c_void_p),
        ("requestor", ctypes.c_ulong), ("selection", ctypes.c_ulong),
        ("target", ctypes.c_ulong), ("property", ctypes.c_ulong),
        ("time", ctypes.c_ulong),
    ]

class XEvent(ctypes.Union):
    _fields_ = [
        ("type", ctypes.c_int),
        ("xselectionrequest", XSelectionRequestEvent),
        ("xselection", XSelectionEvent),
        ("pad", ctypes.c_long * 24),
    ]

x11.XOpenDisplay.argtypes = [ctypes.c_char_p]; x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XDefaultScreen.argtypes = [ctypes.c_void_p]; x11.XDefaultScreen.restype = ctypes.c_int
x11.XRootWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]; x11.XRootWindow.restype = ctypes.c_ulong
x11.XCreateSimpleWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_int, ctypes.c_uint, ctypes.c_uint, ctypes.c_uint, ctypes.c_ulong, ctypes.c_ulong]
x11.XCreateSimpleWindow.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]; x11.XInternAtom.restype = ctypes.c_ulong
x11.XSetSelectionOwner.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong]
x11.XGetSelectionOwner.argtypes = [ctypes.c_void_p, ctypes.c_ulong]; x11.XGetSelectionOwner.restype = ctypes.c_ulong
x11.XConvertSelection.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong]
x11.XChangeProperty.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int, ctypes.c_int, ctypes.c_void_p, ctypes.c_int]
x11.XSendEvent.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_long, ctypes.c_void_p]
x11.XNextEvent.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
x11.XPending.argtypes = [ctypes.c_void_p]; x11.XPending.restype = ctypes.c_int
x11.XConnectionNumber.argtypes = [ctypes.c_void_p]; x11.XConnectionNumber.restype = ctypes.c_int
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XGetWindowProperty.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_long, ctypes.c_long,
    ctypes.c_int, ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_void_p),
]
x11.XFree.argtypes = [ctypes.c_void_p]
x11.XStoreName.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_char_p]
x11.XMapWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]

XA_ATOM = 4
XA_STRING = 31
SelectionClear = 29
SelectionRequest = 30
SelectionNotify = 31

dpy = x11.XOpenDisplay(None)
if not dpy:
    print("FAIL: XOpenDisplay failed", file=sys.stderr); sys.exit(1)
scr = x11.XDefaultScreen(dpy)
root = x11.XRootWindow(dpy, scr)
win = x11.XCreateSimpleWindow(dpy, root, 10, 10, 200, 100, 1, 0, 0xffffff)
a_clip = x11.XInternAtom(dpy, b"CLIPBOARD", 0)
a_utf8 = x11.XInternAtom(dpy, b"UTF8_STRING", 0)
a_targets = x11.XInternAtom(dpy, b"TARGETS", 0)
a_prop = x11.XInternAtom(dpy, b"TEST_01_SEL", 0)

mode = sys.argv[1]
if mode == "serve":
    payload = sys.argv[2].encode("utf-8")
    dur = float(sys.argv[3]) if len(sys.argv) > 3 else 20.0
    title = sys.argv[4].encode("utf-8") if len(sys.argv) > 4 else b"TEST_01_WIN"
    x11.XStoreName(dpy, win, title)
    x11.XMapWindow(dpy, win)
    x11.XSetSelectionOwner(dpy, a_clip, win, 0)
    x11.XFlush(dpy)
    own = x11.XGetSelectionOwner(dpy, a_clip)
    print(f"SERVING win={win} owner={own} bytes={len(payload)}", flush=True)
    fd = x11.XConnectionNumber(dpy)
    end = time.monotonic() + dur
    ev = XEvent()
    served = 0
    while time.monotonic() < end:
        while x11.XPending(dpy):
            x11.XNextEvent(dpy, ctypes.byref(ev))
            if ev.type == SelectionRequest:
                req = ev.xselectionrequest
                rep = XEvent()
                rep.xselection.type = SelectionNotify
                rep.xselection.requestor = req.requestor
                rep.xselection.selection = req.selection
                rep.xselection.target = req.target
                rep.xselection.time = req.time
                prop = req.property or req.target
                if req.target == a_targets:
                    arr = (ctypes.c_ulong * 3)(a_targets, a_utf8, XA_STRING)
                    x11.XChangeProperty(dpy, req.requestor, prop, XA_ATOM, 32, 0, arr, 3)
                    rep.xselection.property = prop
                elif req.target in (a_utf8, XA_STRING):
                    x11.XChangeProperty(dpy, req.requestor, prop, req.target, 8, 0, payload, len(payload))
                    rep.xselection.property = prop
                    served += 1
                    print(f"SERVED target={req.target} count={served}", flush=True)
                else:
                    rep.xselection.property = 0
                x11.XSendEvent(dpy, req.requestor, 0, 0, ctypes.byref(rep))
                x11.XFlush(dpy)
            elif ev.type == SelectionClear:
                print("LOST_OWNERSHIP", flush=True)
                break
        left = end - time.monotonic()
        if left <= 0: break
        select.select([fd], [], [], min(0.2, left))
    x11.XCloseDisplay(dpy)
elif mode == "get":
    own = x11.XGetSelectionOwner(dpy, a_clip)
    print(f"OWNER={own}", file=sys.stderr)
    if own == 0:
        print("NO_OWNER")
        sys.exit(2)
    x11.XConvertSelection(dpy, a_clip, a_utf8, a_prop, win, 0)
    x11.XFlush(dpy)
    fd = x11.XConnectionNumber(dpy)
    end = time.monotonic() + 5.0
    ev = XEvent()
    got = None
    while time.monotonic() < end:
        while x11.XPending(dpy):
            x11.XNextEvent(dpy, ctypes.byref(ev))
            if ev.type == SelectionNotify:
                sel = ev.xselection
                if sel.property == 0:
                    if sel.target == a_utf8:
                        x11.XConvertSelection(dpy, a_clip, XA_STRING, a_prop, win, 0)
                        x11.XFlush(dpy)
                        continue
                    print("EMPTY_SELECTION")
                    sys.exit(3)
                atype = ctypes.c_ulong(); afmt = ctypes.c_int()
                nitems = ctypes.c_ulong(); bafter = ctypes.c_ulong()
                data = ctypes.c_void_p()
                x11.XGetWindowProperty(dpy, win, sel.property, 0, 65536, 1, 0,
                    ctypes.byref(atype), ctypes.byref(afmt), ctypes.byref(nitems),
                    ctypes.byref(bafter), ctypes.byref(data))
                if data.value:
                    got = ctypes.string_at(data.value, nitems.value)
                    x11.XFree(data)
                break
        if got is not None: break
        left = end - time.monotonic()
        if left <= 0: break
        select.select([fd], [], [], min(0.2, left))
    if got is None:
        print("TIMEOUT")
        sys.exit(4)
    print(got.decode("utf-8", errors="replace"))
    x11.XCloseDisplay(dpy)
elif mode == "win":
    title = sys.argv[2].encode("utf-8") if len(sys.argv) > 2 else b"TEST_01_WIN"
    dur = float(sys.argv[3]) if len(sys.argv) > 3 else 30.0
    x11.XStoreName(dpy, win, title)
    x11.XMapWindow(dpy, win)
    x11.XFlush(dpy)
    print(f"MAPPED win={win} title={title.decode()}", flush=True)
    time.sleep(dur)
    x11.XCloseDisplay(dpy)
