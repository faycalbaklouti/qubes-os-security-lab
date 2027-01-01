#!/usr/bin/env python3
import ctypes, os, subprocess, time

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
x11.XGetGeometry.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong),
                             ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
                             ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint),
                             ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint)]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
x11.XSendEvent.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_long, ctypes.c_void_p]
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]

class XClientMessageEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int), ("serial", ctypes.c_ulong), ("send_event", ctypes.c_int),
        ("display", ctypes.c_void_p), ("window", ctypes.c_ulong), ("message_type", ctypes.c_ulong),
        ("format", ctypes.c_int), ("l", ctypes.c_long * 5),
    ]

XFWM4 = os.environ["XFWM4"]

def get_geom(d, win):
    r = ctypes.c_ulong()
    x, y = ctypes.c_int(), ctypes.c_int()
    w, h, bw, dep = ctypes.c_uint(), ctypes.c_uint(), ctypes.c_uint(), ctypes.c_uint()
    x11.XGetGeometry(d, win, ctypes.byref(r), ctypes.byref(x), ctypes.byref(y), ctypes.byref(w), ctypes.byref(h), ctypes.byref(bw), ctypes.byref(dep))
    return x.value, y.value, w.value, h.value

def get_frame_and_children(d, root, w):
    cur = w
    r, p, ch, n = ctypes.c_ulong(), ctypes.c_ulong(), ctypes.POINTER(ctypes.c_ulong)(), ctypes.c_uint()
    for _ in range(8):
        x11.XQueryTree(d, cur, ctypes.byref(r), ctypes.byref(p), ctypes.byref(ch), ctypes.byref(n))
        if ch: x11.XFree(ch)
        if p.value == root or p.value == 0: break
        cur = p.value
    x11.XQueryTree(d, cur, ctypes.byref(r), ctypes.byref(p), ctypes.byref(ch), ctypes.byref(n))
    kids = []
    for i in range(n.value):
        cw = ch[i]
        if cw != w:
            kids.append((cw, *get_geom(d, cw)))
    if ch: x11.XFree(ch)
    return cur, get_geom(d, cur), kids

def shade_window(d, root, w):
    ev = XClientMessageEvent()
    ev.type = 33
    ev.window = w
    ev.message_type = x11.XInternAtom(d, b"_NET_WM_STATE", 0)
    ev.format = 32
    ev.l[0] = 1
    ev.l[1] = x11.XInternAtom(d, b"_NET_WM_STATE_SHADED", 0)
    x11.XSendEvent(d, root, 0, (1 << 20) | (1 << 19), ctypes.byref(ev))
    x11.XSync(d, 0)
    time.sleep(0.25)

def run_case(name, disp_num, mode):
    disp = f":{disp_num}"
    xvfb = subprocess.Popen(["Xvfb", disp, "-screen", "0", "1024x768x24"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.4)
    env = os.environ.copy()
    env["DISPLAY"] = disp
    env["ASAN_OPTIONS"] = "detect_leaks=0:halt_on_error=1:abort_on_error=0:symbolize=1"
    log_path = os.environ["TRACE_DIR"] + f"/{name}.log"
    logf = open(log_path, "wb")
    wm = subprocess.Popen([XFWM4, "--compositor=off"], env=env, stdout=logf, stderr=subprocess.STDOUT)
    time.sleep(1.1)
    d = x11.XOpenDisplay(disp.encode())
    root = x11.XRootWindow(d, x11.XDefaultScreen(d))

    w = x11.XCreateSimpleWindow(d, root, 200, 200, 400, 300, 0, 0, 0xffffff)
    x11.XStoreName(d, w, b"TESTWIN")
    x11.XMapWindow(d, w)
    x11.XSync(d, 0)
    time.sleep(0.5)

    if mode == "titlebar_btn_real":
        shade_window(d, root, w)
        _, (fx, fy, fw, fh), kids = get_frame_and_children(d, root, w)
        # Filter actual titlebar buttons (w>=18 and w<=30, y==0)
        btns = sorted([k for k in kids if 18 <= k[3] <= 30 and k[2] == 0], key=lambda k: k[1], reverse=True)
        print(f"[{name}] real_btns={btns}", flush=True)
        _, bx, by, bw, bh = btns[0]  # Close button (x=384, y=0, 21x29)
        xtst.XTestFakeMotionEvent(d, -1, fx + bx + bw // 2, fy + by + bh // 2, 0)
        xtst.XTestFakeButtonEvent(d, 1, 1, 0)
        x11.XSync(d, 0)
        time.sleep(0.15)
        x11.XDestroyWindow(d, w)
        x11.XSync(d, 0)
        time.sleep(0.15)
        xtst.XTestFakeButtonEvent(d, 1, 0, 0)
        x11.XSync(d, 0)
    elif mode == "menu_btn_real":
        # Leftmost titlebar button (MENU_BUTTON): Button1 press + immediate DestroyWindow without waiting!
        for attempt in range(25):
            if wm.poll() is not None:
                break
            w2 = x11.XCreateSimpleWindow(d, root, 200, 200, 400, 300, 0, 0, 0xffffff)
            x11.XStoreName(d, w2, b"MENUWIN")
            x11.XMapWindow(d, w2)
            x11.XSync(d, 0)
            time.sleep(0.25)
            _, (fx2, fy2, fw2, fh2), kids2 = get_frame_and_children(d, root, w2)
            left_btns = sorted([k for k in kids2 if 18 <= k[3] <= 30 and k[2] == 0], key=lambda k: k[1])
            if attempt == 0:
                print(f"[{name}] left_btns={left_btns[:2]}", flush=True)
            _, bx, by, bw, bh = left_btns[0]
            # Move to menu button, then queue Button1 Press + DestroyWindow in ONE flush (no Sync between them!)
            xtst.XTestFakeMotionEvent(d, -1, fx2 + bx + bw // 2, fy2 + by + bh // 2, 0)
            x11.XSync(d, 0)
            xtst.XTestFakeButtonEvent(d, 1, 1, 0)
            x11.XDestroyWindow(d, w2)
            xtst.XTestFakeButtonEvent(d, 1, 0, 0)
            x11.XFlush(d)
            time.sleep(0.15)

    time.sleep(0.4)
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
    for l in asan[:8]:
        print("  ", l, flush=True)

run_case("case2_titlebar_btn_real", 71, "titlebar_btn_real")
run_case("case3_menu_btn_real", 72, "menu_btn_real")
