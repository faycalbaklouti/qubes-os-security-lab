#!/usr/bin/env python3
import ctypes
import ctypes.util
import json
import select
import sys

x11 = ctypes.CDLL("libX11.so.6")
try:
    xext = ctypes.CDLL("libXext.so.6")
except OSError:
    xext = None

Display_p = ctypes.c_void_p
Window = ctypes.c_ulong
Atom = ctypes.c_ulong
Visual_p = ctypes.c_void_p
Colormap = ctypes.c_ulong

class XSetWindowAttributes(ctypes.Structure):
    _fields_ = [
        ("background_pixmap", ctypes.c_ulong),
        ("background_pixel", ctypes.c_ulong),
        ("border_pixmap", ctypes.c_ulong),
        ("border_pixel", ctypes.c_ulong),
        ("bit_gravity", ctypes.c_int),
        ("win_gravity", ctypes.c_int),
        ("backing_store", ctypes.c_int),
        ("backing_planes", ctypes.c_ulong),
        ("backing_pixel", ctypes.c_ulong),
        ("save_under", ctypes.c_int),
        ("event_mask", ctypes.c_long),
        ("do_not_propagate_mask", ctypes.c_long),
        ("override_redirect", ctypes.c_int),
        ("colormap", Colormap),
        ("cursor", ctypes.c_ulong),
    ]

class XClassHint(ctypes.Structure):
    _fields_ = [("res_name", ctypes.c_char_p), ("res_class", ctypes.c_char_p)]

class XWMHints(ctypes.Structure):
    _fields_ = [
        ("flags", ctypes.c_long),
        ("input", ctypes.c_int),
        ("initial_state", ctypes.c_int),
        ("icon_pixmap", ctypes.c_ulong),
        ("icon_window", Window),
        ("icon_x", ctypes.c_int),
        ("icon_y", ctypes.c_int),
        ("icon_mask", ctypes.c_ulong),
        ("window_group", Window),
    ]

class XWindowChanges(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("width", ctypes.c_int),
        ("height", ctypes.c_int),
        ("border_width", ctypes.c_int),
        ("sibling", Window),
        ("stack_mode", ctypes.c_int),
    ]

class XClientMessageData(ctypes.Union):
    _fields_ = [
        ("b", ctypes.c_char * 20),
        ("s", ctypes.c_short * 10),
        ("l", ctypes.c_long * 5),
    ]

class XClientMessageEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int),
        ("display", Display_p),
        ("window", Window),
        ("message_type", Atom),
        ("format", ctypes.c_int),
        ("data", XClientMessageData),
    ]

class XKeyEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int),
        ("display", Display_p),
        ("window", Window),
        ("root", Window),
        ("subwindow", Window),
        ("time", ctypes.c_ulong),
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("x_root", ctypes.c_int),
        ("y_root", ctypes.c_int),
        ("state", ctypes.c_uint),
        ("keycode", ctypes.c_uint),
        ("same_screen", ctypes.c_int),
    ]

class XButtonEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int),
        ("display", Display_p),
        ("window", Window),
        ("root", Window),
        ("subwindow", Window),
        ("time", ctypes.c_ulong),
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("x_root", ctypes.c_int),
        ("y_root", ctypes.c_int),
        ("state", ctypes.c_uint),
        ("button", ctypes.c_uint),
        ("same_screen", ctypes.c_int),
    ]

class XFocusChangeEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int),
        ("display", Display_p),
        ("window", Window),
        ("mode", ctypes.c_int),
        ("detail", ctypes.c_int),
    ]

class XCrossingEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int),
        ("display", Display_p),
        ("window", Window),
        ("root", Window),
        ("subwindow", Window),
        ("time", ctypes.c_ulong),
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("x_root", ctypes.c_int),
        ("y_root", ctypes.c_int),
        ("mode", ctypes.c_int),
        ("detail", ctypes.c_int),
        ("same_screen", ctypes.c_int),
        ("focus", ctypes.c_int),
        ("state", ctypes.c_uint),
    ]

class XEvent(ctypes.Union):
    _fields_ = [
        ("type", ctypes.c_int),
        ("xkey", XKeyEvent),
        ("xbutton", XButtonEvent),
        ("xfocus", XFocusChangeEvent),
        ("xcrossing", XCrossingEvent),
        ("xclient", XClientMessageEvent),
        ("pad", ctypes.c_long * 24),
    ]

class XRectangle(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_short),
        ("y", ctypes.c_short),
        ("width", ctypes.c_ushort),
        ("height", ctypes.c_ushort),
    ]

class XVisualInfo(ctypes.Structure):
    _fields_ = [
        ("visual", Visual_p),
        ("visualid", ctypes.c_ulong),
        ("screen", ctypes.c_int),
        ("depth", ctypes.c_int),
        ("c_class", ctypes.c_int),
        ("red_mask", ctypes.c_ulong),
        ("green_mask", ctypes.c_ulong),
        ("blue_mask", ctypes.c_ulong),
        ("colormap_size", ctypes.c_int),
        ("bits_per_rgb", ctypes.c_int),
    ]

x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XOpenDisplay.restype = Display_p
x11.XDefaultScreen.argtypes = [Display_p]
x11.XDefaultScreen.restype = ctypes.c_int
x11.XRootWindow.argtypes = [Display_p, ctypes.c_int]
x11.XRootWindow.restype = Window
x11.XBlackPixel.argtypes = [Display_p, ctypes.c_int]
x11.XBlackPixel.restype = ctypes.c_ulong
x11.XWhitePixel.argtypes = [Display_p, ctypes.c_int]
x11.XWhitePixel.restype = ctypes.c_ulong
x11.XCreateWindow.argtypes = [
    Display_p, Window, ctypes.c_int, ctypes.c_int, ctypes.c_uint, ctypes.c_uint,
    ctypes.c_uint, ctypes.c_int, ctypes.c_uint, Visual_p, ctypes.c_ulong,
    ctypes.POINTER(XSetWindowAttributes),
]
x11.XCreateWindow.restype = Window
x11.XCreateColormap.argtypes = [Display_p, Window, Visual_p, ctypes.c_int]
x11.XCreateColormap.restype = Colormap
x11.XMatchVisualInfo.argtypes = [Display_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.POINTER(XVisualInfo)]
x11.XMatchVisualInfo.restype = ctypes.c_int
x11.XMapWindow.argtypes = [Display_p, Window]
x11.XUnmapWindow.argtypes = [Display_p, Window]
x11.XDestroyWindow.argtypes = [Display_p, Window]
x11.XStoreName.argtypes = [Display_p, Window, ctypes.c_char_p]
x11.XInternAtom.argtypes = [Display_p, ctypes.c_char_p, ctypes.c_int]
x11.XInternAtom.restype = Atom
x11.XChangeProperty.argtypes = [
    Display_p, Window, Atom, Atom, ctypes.c_int, ctypes.c_int,
    ctypes.c_void_p, ctypes.c_int,
]
x11.XSendEvent.argtypes = [Display_p, Window, ctypes.c_int, ctypes.c_long, ctypes.POINTER(XEvent)]
x11.XSendEvent.restype = ctypes.c_int
x11.XSetWMProtocols.argtypes = [Display_p, Window, ctypes.POINTER(Atom), ctypes.c_int]
x11.XSetWMHints.argtypes = [Display_p, Window, ctypes.POINTER(XWMHints)]
x11.XSetClassHint.argtypes = [Display_p, Window, ctypes.POINTER(XClassHint)]
x11.XSetTransientForHint.argtypes = [Display_p, Window, Window]
x11.XConfigureWindow.argtypes = [Display_p, Window, ctypes.c_uint, ctypes.POINTER(XWindowChanges)]
x11.XMoveResizeWindow.argtypes = [Display_p, Window, ctypes.c_int, ctypes.c_int, ctypes.c_uint, ctypes.c_uint]
x11.XRaiseWindow.argtypes = [Display_p, Window]
x11.XGetSelectionOwner.argtypes = [Display_p, Atom]
x11.XGetSelectionOwner.restype = Window
x11.XSelectInput.argtypes = [Display_p, Window, ctypes.c_long]
x11.XFlush.argtypes = [Display_p]
x11.XSync.argtypes = [Display_p, ctypes.c_int]
x11.XPending.argtypes = [Display_p]
x11.XPending.restype = ctypes.c_int
x11.XNextEvent.argtypes = [Display_p, ctypes.POINTER(XEvent)]
x11.XConnectionNumber.argtypes = [Display_p]
x11.XConnectionNumber.restype = ctypes.c_int
x11.XLookupString.argtypes = [
    ctypes.POINTER(XKeyEvent), ctypes.c_char_p, ctypes.c_int,
    ctypes.POINTER(ctypes.c_ulong), ctypes.c_void_p,
]
x11.XLookupString.restype = ctypes.c_int
x11.XKeysymToString.argtypes = [ctypes.c_ulong]
x11.XKeysymToString.restype = ctypes.c_char_p

if xext is not None:
    xext.XShapeCombineRectangles.argtypes = [
        Display_p, Window, ctypes.c_int, ctypes.c_int, ctypes.c_int,
        ctypes.POINTER(XRectangle), ctypes.c_int, ctypes.c_int, ctypes.c_int,
    ]

EVENT_MASK = (
    (1 << 0) | (1 << 1) | (1 << 2) | (1 << 3) | (1 << 4) | (1 << 5) |
    (1 << 15) | (1 << 17) | (1 << 21) | (1 << 22)
)
XA_ATOM = 4
XA_CARDINAL = 6
XA_WINDOW = 33
PropModeReplace = 0
CWBackPixel = 1 << 1
CWBorderPixel = 1 << 3
CWEventMask = 1 << 11
CWOverrideRedirect = 1 << 9
CWColormap = 1 << 13
CWStackMode = 1 << 6
Above = 0
SubstructureRedirectMask = 1 << 20
SubstructureNotifyMask = 1 << 19


def main():
    dpy = x11.XOpenDisplay(None)
    if not dpy:
        print(json.dumps({"error": "cannot open display"}), flush=True)
        sys.exit(1)
    scr = x11.XDefaultScreen(dpy)
    root = x11.XRootWindow(dpy, scr)
    xfd = x11.XConnectionNumber(dpy)

    def atom(name):
        return x11.XInternAtom(dpy, name.encode(), 0)

    windows = {}
    win_to_tag = {}
    events = []

    def pump_events():
        while x11.XPending(dpy) > 0:
            ev = XEvent()
            x11.XNextEvent(dpy, ctypes.byref(ev))
            t = ev.type
            if t == 2:
                buf = ctypes.create_string_buffer(32)
                ks = ctypes.c_ulong(0)
                n = x11.XLookupString(ctypes.byref(ev.xkey), buf, 31, ctypes.byref(ks), None)
                ks_name = x11.XKeysymToString(ks)
                events.append({
                    "type": "KeyPress",
                    "tag": win_to_tag.get(ev.xkey.window, hex(ev.xkey.window)),
                    "keycode": ev.xkey.keycode,
                    "state": ev.xkey.state,
                    "keysym": ks_name.decode() if ks_name else hex(ks.value),
                    "text": buf.value[:n].decode("utf-8", errors="replace"),
                })
            elif t == 4:
                events.append({
                    "type": "ButtonPress",
                    "tag": win_to_tag.get(ev.xbutton.window, hex(ev.xbutton.window)),
                    "button": ev.xbutton.button,
                    "x": ev.xbutton.x,
                    "y": ev.xbutton.y,
                })
            elif t == 7:
                events.append({
                    "type": "EnterNotify",
                    "tag": win_to_tag.get(ev.xcrossing.window, hex(ev.xcrossing.window)),
                    "mode": ev.xcrossing.mode,
                    "focus": ev.xcrossing.focus,
                })
            elif t == 9:
                events.append({
                    "type": "FocusIn",
                    "tag": win_to_tag.get(ev.xfocus.window, hex(ev.xfocus.window)),
                    "mode": ev.xfocus.mode,
                    "detail": ev.xfocus.detail,
                })
            elif t == 10:
                events.append({
                    "type": "FocusOut",
                    "tag": win_to_tag.get(ev.xfocus.window, hex(ev.xfocus.window)),
                    "mode": ev.xfocus.mode,
                    "detail": ev.xfocus.detail,
                })

    print(json.dumps({"ready": True, "root": hex(root)}), flush=True)

    while True:
        rlist, _, _ = select.select([sys.stdin, xfd], [], [], 0.2)
        pump_events()
        if sys.stdin not in rlist:
            continue
        line = sys.stdin.readline()
        if not line:
            break
        parts = line.strip().split()
        if not parts:
            continue
        cmd = parts[0]
        resp = {"cmd": cmd, "ok": True}
        try:
            if cmd == "create":
                tag, wtype = parts[1], parts[2]
                x, y, w, h = int(parts[3]), int(parts[4]), int(parts[5]), int(parts[6])
                ovr = int(parts[7]) if len(parts) > 7 else 0
                argb = int(parts[8]) if len(parts) > 8 else 0
                attr = XSetWindowAttributes()
                attr.override_redirect = ovr
                attr.event_mask = EVENT_MASK
                mask = CWOverrideRedirect | CWEventMask | CWBackPixel
                depth = 0
                vis = None
                if argb:
                    vinfo = XVisualInfo()
                    if x11.XMatchVisualInfo(dpy, scr, 32, 4, ctypes.byref(vinfo)):
                        depth = 32
                        vis = vinfo.visual
                        attr.colormap = x11.XCreateColormap(dpy, root, vis, 0)
                        attr.background_pixel = 0
                        attr.border_pixel = 0
                        mask |= CWColormap | CWBorderPixel
                    else:
                        attr.background_pixel = 0xCC0000
                else:
                    attr.background_pixel = 0xCC0000
                wid = x11.XCreateWindow(dpy, root, x, y, w, h, 0, depth, 1, vis, mask, ctypes.byref(attr))
                x11.XStoreName(dpy, wid, f"probe-{tag}".encode())
                if wtype != "normal":
                    ta = atom(f"_NET_WM_WINDOW_TYPE_{wtype.upper()}")
                    arr = (Atom * 1)(ta)
                    x11.XChangeProperty(dpy, wid, atom("_NET_WM_WINDOW_TYPE"), XA_ATOM, 32, PropModeReplace, arr, 1)
                windows[tag] = wid
                win_to_tag[wid] = tag
                x11.XSync(dpy, 0)
                resp["winid"] = hex(wid)
            elif cmd == "map":
                wid = windows[parts[1]]
                x11.XMapWindow(dpy, wid)
                x11.XSync(dpy, 0)
            elif cmd == "unmap":
                wid = windows[parts[1]]
                x11.XUnmapWindow(dpy, wid)
                x11.XSync(dpy, 0)
            elif cmd == "destroy":
                tag = parts[1]
                wid = windows.pop(tag)
                win_to_tag.pop(wid, None)
                x11.XDestroyWindow(dpy, wid)
                x11.XSync(dpy, 0)
            elif cmd == "net_active":
                wid = windows[parts[1]]
                src = int(parts[2])
                ts = int(parts[3], 0)
                ev = XEvent()
                ev.xclient.type = 33
                ev.xclient.window = wid
                ev.xclient.message_type = atom("_NET_ACTIVE_WINDOW")
                ev.xclient.format = 32
                ev.xclient.data.l[0] = src
                ev.xclient.data.l[1] = ts
                ev.xclient.data.l[2] = 0
                x11.XSendEvent(dpy, root, 0, SubstructureRedirectMask | SubstructureNotifyMask, ctypes.byref(ev))
                x11.XSync(dpy, 0)
            elif cmd == "set_user_time":
                wid = windows[parts[1]]
                ts = ctypes.c_ulong(int(parts[2], 0))
                x11.XChangeProperty(dpy, wid, atom("_NET_WM_USER_TIME"), XA_CARDINAL, 32, PropModeReplace, ctypes.byref(ts), 1)
                x11.XSync(dpy, 0)
            elif cmd == "set_take_focus":
                wid = windows[parts[1]]
                inp = int(parts[2])
                protos = (Atom * 2)(atom("WM_DELETE_WINDOW"), atom("WM_TAKE_FOCUS"))
                x11.XSetWMProtocols(dpy, wid, protos, 2)
                hints = XWMHints()
                hints.flags = 1
                hints.input = inp
                x11.XSetWMHints(dpy, wid, ctypes.byref(hints))
                x11.XSync(dpy, 0)
            elif cmd == "set_urgency":
                wid = windows[parts[1]]
                hints = XWMHints()
                hints.flags = (1 << 8) | 1
                hints.input = 1
                x11.XSetWMHints(dpy, wid, ctypes.byref(hints))
                x11.XSync(dpy, 0)
            elif cmd == "set_wm_state":
                wid = windows[parts[1]]
                aname = parts[2]
                mode = parts[3]
                sa = atom(aname)
                if mode == "prop":
                    arr = (Atom * 1)(sa)
                    x11.XChangeProperty(dpy, wid, atom("_NET_WM_STATE"), XA_ATOM, 32, PropModeReplace, arr, 1)
                else:
                    ev = XEvent()
                    ev.xclient.type = 33
                    ev.xclient.window = wid
                    ev.xclient.message_type = atom("_NET_WM_STATE")
                    ev.xclient.format = 32
                    ev.xclient.data.l[0] = 1 if mode == "add" else 0
                    ev.xclient.data.l[1] = sa
                    ev.xclient.data.l[2] = 0
                    ev.xclient.data.l[3] = 1
                    x11.XSendEvent(dpy, root, 0, SubstructureRedirectMask | SubstructureNotifyMask, ctypes.byref(ev))
                x11.XSync(dpy, 0)
            elif cmd == "raise":
                wid = windows[parts[1]]
                ch = XWindowChanges()
                ch.stack_mode = Above
                x11.XConfigureWindow(dpy, wid, CWStackMode, ctypes.byref(ch))
                x11.XRaiseWindow(dpy, wid)
                x11.XSync(dpy, 0)
            elif cmd == "configure":
                wid = windows[parts[1]]
                x11.XMoveResizeWindow(dpy, wid, int(parts[2]), int(parts[3]), int(parts[4]), int(parts[5]))
                x11.XSync(dpy, 0)
            elif cmd == "set_transient":
                wid = windows[parts[1]]
                target = windows[parts[2]] if parts[2] in windows else int(parts[2], 0)
                x11.XSetTransientForHint(dpy, wid, target)
                x11.XSync(dpy, 0)
            elif cmd == "set_leader":
                wid = windows[parts[1]]
                target = Window(windows[parts[2]] if parts[2] in windows else int(parts[2], 0))
                x11.XChangeProperty(dpy, wid, atom("WM_CLIENT_LEADER"), XA_WINDOW, 32, PropModeReplace, ctypes.byref(target), 1)
                x11.XSync(dpy, 0)
            elif cmd == "set_class":
                wid = windows[parts[1]]
                ch = XClassHint()
                ch.res_name = parts[2].encode()
                ch.res_class = parts[3].encode()
                x11.XSetClassHint(dpy, wid, ctypes.byref(ch))
                x11.XSync(dpy, 0)
            elif cmd == "set_opacity":
                wid = windows[parts[1]]
                val = ctypes.c_ulong(int(parts[2], 0))
                x11.XChangeProperty(dpy, wid, atom("_NET_WM_WINDOW_OPACITY"), XA_CARDINAL, 32, PropModeReplace, ctypes.byref(val), 1)
                x11.XSync(dpy, 0)
            elif cmd == "set_shape":
                wid = windows[parts[1]]
                if xext is not None:
                    rects = (XRectangle * 1)(XRectangle(0, 0, 1, 1))
                    xext.XShapeCombineRectangles(dpy, wid, 0, 0, 0, rects, 1, 0, 0)
                    xext.XShapeCombineRectangles(dpy, wid, 2, 0, 0, rects, 0, 0, 0)
                    x11.XSync(dpy, 0)
                else:
                    resp["ok"] = False
                    resp["error"] = "no libXext"
            elif cmd == "dock":
                wid = windows[parts[1]]
                info = (ctypes.c_ulong * 2)(0, 1)
                x11.XChangeProperty(dpy, wid, atom("_XEMBED_INFO"), atom("_XEMBED_INFO"), 32, PropModeReplace, info, 2)
                tray = x11.XGetSelectionOwner(dpy, atom(f"_NET_SYSTEM_TRAY_S{scr}"))
                resp["tray_owner"] = hex(tray)
                if tray:
                    ev = XEvent()
                    ev.xclient.type = 33
                    ev.xclient.window = tray
                    ev.xclient.message_type = atom("_NET_SYSTEM_TRAY_OPCODE")
                    ev.xclient.format = 32
                    ev.xclient.data.l[0] = 0
                    ev.xclient.data.l[1] = 0
                    ev.xclient.data.l[2] = wid
                    x11.XSendEvent(dpy, tray, 0, 0, ctypes.byref(ev))
                x11.XSync(dpy, 0)
            elif cmd == "drain":
                pump_events()
                resp["events"] = events[:]
                events.clear()
            elif cmd == "quit":
                print(json.dumps(resp), flush=True)
                break
            else:
                resp["ok"] = False
                resp["error"] = f"unknown cmd {cmd}"
        except Exception as exc:
            resp["ok"] = False
            resp["error"] = str(exc)
        pump_events()
        print(json.dumps(resp), flush=True)


if __name__ == "__main__":
    main()
