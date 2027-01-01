#!/usr/bin/env python3
import ctypes, os, signal, subprocess, sys, time

x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")

x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultScreen.argtypes = [ctypes.c_void_p]
x11.XRootWindow.restype = ctypes.c_ulong
x11.XRootWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XCreateSimpleWindow.restype = ctypes.c_ulong
x11.XCreateSimpleWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_int,
                                    ctypes.c_uint, ctypes.c_uint, ctypes.c_uint, ctypes.c_ulong, ctypes.c_ulong]
x11.XStoreName.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_char_p]
x11.XMapWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XDestroyWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong),
                           ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)),
                           ctypes.POINTER(ctypes.c_uint)]
x11.XFree.argtypes = [ctypes.c_void_p]
x11.XTranslateCoordinates.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int, ctypes.c_int,
                                      ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_ulong)]
x11.XGetGeometry.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong),
                             ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
                             ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint),
                             ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint)]
x11.XKeysymToKeycode.restype = ctypes.c_ubyte
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
x11.XSendEvent.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_long, ctypes.c_void_p]
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]

class XClientMessageEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int), ("serial", ctypes.c_ulong), ("send_event", ctypes.c_int),
        ("display", ctypes.c_void_p), ("window", ctypes.c_ulong), ("message_type", ctypes.c_ulong),
        ("format", ctypes.c_int), ("l", ctypes.c_long * 5),
    ]

XFWM4 = os.environ["XFWM4"]

def get_frame_geom(d, root, w):
    cur = w
    r, p, ch, n = ctypes.c_ulong(), ctypes.c_ulong(), ctypes.POINTER(ctypes.c_ulong)(), ctypes.c_uint()
    for _ in range(8):
        x11.XQueryTree(d, cur, ctypes.byref(r), ctypes.byref(p), ctypes.byref(ch), ctypes.byref(n))
        if ch: x11.XFree(ch)
        if p.value == root or p.value == 0:
            break
        cur = p.value
    x, y, bw, dep = ctypes.c_int(), ctypes.c_int(), ctypes.c_uint(), ctypes.c_uint()
    ww, hh = ctypes.c_uint(), ctypes.c_uint()
    x11.XGetGeometry(d, cur, ctypes.byref(r), ctypes.byref(x), ctypes.byref(y), ctypes.byref(ww), ctypes.byref(hh), ctypes.byref(bw), ctypes.byref(dep))
    return cur, x.value, y.value, ww.value, hh.value

def run_case(name, disp_num, mode):
    disp = f":{disp_num}"
    xvfb = subprocess.Popen(["Xvfb", disp, "-screen", "0", "1024x768x24"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.5)
    env = os.environ.copy()
    env["DISPLAY"] = disp
    env["ASAN_OPTIONS"] = "detect_leaks=0:halt_on_error=1:abort_on_error=0:symbolize=1"
    env["UBSAN_OPTIONS"] = "print_stacktrace=1"
    log_path = os.environ["TRACE_DIR"] + f"/{name}.log"
    logf = open(log_path, "wb")
    wm = subprocess.Popen([XFWM4, "--compositor=off"], env=env, stdout=logf, stderr=subprocess.STDOUT)
    time.sleep(1.2)
    d = x11.XOpenDisplay(disp.encode())
    assert d, f"cannot open {disp}"
    root = x11.XRootWindow(d, x11.XDefaultScreen(d))

    # Create window and wait for xfwm4 to reparent it
    w = x11.XCreateSimpleWindow(d, root, 200, 200, 400, 300, 0, 0, 0xffffff)
    x11.XStoreName(d, w, b"TESTWIN")
    x11.XMapWindow(d, w)
    x11.XSync(d, 0)
    time.sleep(0.6)
    frame, fx, fy, fw, fh = get_frame_geom(d, root, w)
    print(f"[{name}] frame=0x{frame:x} geom={fx},{fy} {fw}x{fh}", flush=True)

    if mode == "move_escape":
        # Drag titlebar -> Escape (enters clientButtonReleaseFilter!) -> Destroy -> ButtonRelease
        xtst.XTestFakeMotionEvent(d, -1, fx + fw // 2, fy + 10, 0)
        xtst.XTestFakeButtonEvent(d, 1, 1, 0)
        x11.XSync(d, 0)
        time.sleep(0.1)
        xtst.XTestFakeMotionEvent(d, -1, fx + fw // 2 + 25, fy + 25, 0)
        x11.XSync(d, 0)
        time.sleep(0.1)
        esc = x11.XKeysymToKeycode(d, x11.XStringToKeysym(b"Escape"))
        xtst.XTestFakeKeyEvent(d, esc, 1, 0)
        xtst.XTestFakeKeyEvent(d, esc, 0, 0)
        x11.XSync(d, 0)
        time.sleep(0.15)
        x11.XDestroyWindow(d, w)
        x11.XSync(d, 0)
        time.sleep(0.15)
        xtst.XTestFakeButtonEvent(d, 1, 0, 0)
        x11.XSync(d, 0)
    elif mode == "move_destroy":
        # Start drag move, then send DestroyNotify + Motion back-to-back without flush gap
        xtst.XTestFakeMotionEvent(d, -1, fx + fw // 2, fy + 10, 0)
        xtst.XTestFakeButtonEvent(d, 1, 1, 0)
        x11.XSync(d, 0)
        time.sleep(0.08)
        xtst.XTestFakeMotionEvent(d, -1, fx + fw // 2 + 30, fy + 30, 0)
        x11.XSync(d, 0)
        time.sleep(0.08)
        # Shade first or queue destroy+motion tightly
        x11.XDestroyWindow(d, w)
        xtst.XTestFakeMotionEvent(d, -1, fx + fw // 2 + 50, fy + 50, 0)
        xtst.XTestFakeMotionEvent(d, -1, fx + fw // 2 + 70, fy + 70, 0)
        xtst.XTestFakeButtonEvent(d, 1, 0, 0)
        x11.XSync(d, 0)
    elif mode == "titlebar_button":
        # Press Close button (top-right corner of frame: fx + fw - 10, fy + 10), destroy before release!
        for dx in (10, 26, 42):
            if wm.poll() is not None:
                break
            w2 = x11.XCreateSimpleWindow(d, root, 200, 200, 400, 300, 0, 0, 0xffffff)
            x11.XStoreName(d, w2, b"BTNWIN")
            x11.XMapWindow(d, w2)
            x11.XSync(d, 0)
            time.sleep(0.4)
            f2, fx2, fy2, fw2, fh2 = get_frame_geom(d, root, w2)
            xtst.XTestFakeMotionEvent(d, -1, fx2 + fw2 - dx, fy2 + 12, 0)
            xtst.XTestFakeButtonEvent(d, 1, 1, 0)
            x11.XSync(d, 0)
            time.sleep(0.15)
            x11.XDestroyWindow(d, w2)
            x11.XSync(d, 0)
            time.sleep(0.15)
            xtst.XTestFakeButtonEvent(d, 1, 0, 0)
            x11.XSync(d, 0)
            time.sleep(0.2)
    elif mode == "menu_popup":
        # Right-click titlebar + immediate destroy in same burst
        for attempt in range(8):
            if wm.poll() is not None:
                break
            w2 = x11.XCreateSimpleWindow(d, root, 200, 200, 400, 300, 0, 0, 0xffffff)
            x11.XStoreName(d, w2, b"MENUWIN")
            x11.XMapWindow(d, w2)
            x11.XSync(d, 0)
            time.sleep(0.35)
            f2, fx2, fy2, fw2, fh2 = get_frame_geom(d, root, w2)
            xtst.XTestFakeMotionEvent(d, -1, fx2 + 12, fy2 + 12, 0)
            xtst.XTestFakeButtonEvent(d, 1, 1, 0)
            x11.XDestroyWindow(d, w2)
            xtst.XTestFakeButtonEvent(d, 1, 0, 0)
            x11.XFlush(d)
            time.sleep(0.25)

    time.sleep(0.5)
    rc = wm.poll()
    if rc is None:
        wm.terminate()
        try: wm.wait(timeout=3)
        except Exception: wm.kill()
    xvfb.terminate()
    xvfb.wait()
    logf.close()
    txt = open(log_path, errors="replace").read()
    asan = [l for l in txt.splitlines() if "ERROR: AddressSanitizer" in l or "SUMMARY: AddressSanitizer" in l or "READ of size" in l or "WRITE of size" in l or "#0 " in l or "#1 " in l]
    print(f"[{name}] wm_rc={rc} asan_hits={len(asan)}", flush=True)
    for l in asan[:10]:
        print("  ", l, flush=True)

for idx, (nm, md) in enumerate([
    ("case1a_move_escape", "move_escape"),
    ("case1b_move_destroy", "move_destroy"),
    ("case2_titlebar_button", "titlebar_button"),
    ("case3_menu_popup", "menu_popup"),
], start=51):
    run_case(nm, idx, md)
