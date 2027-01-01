#!/usr/bin/env python3
"""Normal-use regression run for xfwm4: drag-move, Escape cancel, Alt+right-button
resize and the Close, Minimize and Maximize titlebar buttons, on Xvfb with XTest input.

Usage: XFWM4=<binary> TRACE_DIR=<dir> run_regression.py

Every wait is an X event (ConfigureNotify, MapNotify/UnmapNotify, DestroyNotify,
PropertyNotify) or the end of a process, with a bounded timeout.  No sleeps.
"""
import ctypes, os, select, subprocess, sys, time

x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")
U = ctypes.c_ulong

x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
x11.XDefaultScreen.argtypes = [ctypes.c_void_p]
x11.XRootWindow.restype = U
x11.XRootWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XCreateSimpleWindow.restype = U
x11.XCreateSimpleWindow.argtypes = [ctypes.c_void_p, U, ctypes.c_int, ctypes.c_int, ctypes.c_uint,
                                    ctypes.c_uint, ctypes.c_uint, U, U]
x11.XStoreName.argtypes = [ctypes.c_void_p, U, ctypes.c_char_p]
x11.XMapWindow.argtypes = [ctypes.c_void_p, U]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XSelectInput.argtypes = [ctypes.c_void_p, U, ctypes.c_long]
x11.XConnectionNumber.argtypes = [ctypes.c_void_p]
x11.XPending.argtypes = [ctypes.c_void_p]
x11.XNextEvent.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
x11.XQueryTree.argtypes = [ctypes.c_void_p, U, ctypes.POINTER(U), ctypes.POINTER(U),
                           ctypes.POINTER(ctypes.POINTER(U)), ctypes.POINTER(ctypes.c_uint)]
x11.XFree.argtypes = [ctypes.c_void_p]
x11.XGetGeometry.argtypes = [ctypes.c_void_p, U, ctypes.POINTER(U), ctypes.POINTER(ctypes.c_int),
                             ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_uint),
                             ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint),
                             ctypes.POINTER(ctypes.c_uint)]
x11.XTranslateCoordinates.argtypes = [ctypes.c_void_p, U, U, ctypes.c_int, ctypes.c_int,
                                      ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
                                      ctypes.POINTER(U)]
x11.XInternAtom.restype = U
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
x11.XKeysymToKeycode.restype = ctypes.c_ubyte
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, U]
x11.XStringToKeysym.restype = U
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, U, U, ctypes.c_long, ctypes.c_long, ctypes.c_int, U,
                                   ctypes.POINTER(U), ctypes.POINTER(ctypes.c_int),
                                   ctypes.POINTER(U), ctypes.POINTER(U), ctypes.POINTER(ctypes.c_void_p)]
x11.XDestroyWindow.argtypes = [ctypes.c_void_p, U]
x11.XSendEvent.argtypes = [ctypes.c_void_p, U, ctypes.c_int, ctypes.c_long, ctypes.c_void_p]
xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, U]
xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, U]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, U]

StructureNotifyMask, SubstructureNotifyMask, PropertyChangeMask = 1 << 17, 1 << 19, 1 << 22
DestroyNotify, UnmapNotify, MapNotify, ConfigureNotify = 17, 18, 19, 22
XFWM4 = os.environ["XFWM4"]
TRACE_DIR = os.environ["TRACE_DIR"]
TIMEOUT = 10.0


class Fail(Exception):
    pass


class XClientMessageEvent(ctypes.Structure):
    _fields_ = [("type", ctypes.c_int), ("serial", U), ("send_event", ctypes.c_int),
                ("display", ctypes.c_void_p), ("window", U), ("message_type", U),
                ("format", ctypes.c_int), ("l", ctypes.c_long * 5)]


class Session:
    """One Xvfb plus one xfwm4, with a control connection that watches root and its test windows."""

    def __init__(self, name):
        self.name = name
        r, w = os.pipe()
        self.xvfb = subprocess.Popen(["Xvfb", "-displayfd", str(w), "-screen", "0", "1024x768x24"],
                                     pass_fds=(w,), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.close(w)
        self.disp = ":" + os.read(r, 16).decode().strip()   # Xvfb writes the number when it is ready
        os.close(r)
        self.d = x11.XOpenDisplay(self.disp.encode())
        assert self.d, f"cannot open {self.disp}: Xvfb rc={self.xvfb.poll()}, sockets={os.listdir('/tmp/.X11-unix')}"
        self.root = x11.XRootWindow(self.d, x11.XDefaultScreen(self.d))
        self.destroyed = set()
        self.unmapped = set()
        self.wm_check = x11.XInternAtom(self.d, b"_NET_SUPPORTING_WM_CHECK", 0)
        x11.XSelectInput(self.d, self.root, SubstructureNotifyMask | PropertyChangeMask)
        env = dict(os.environ, DISPLAY=self.disp,
                   ASAN_OPTIONS="detect_leaks=0:halt_on_error=1:abort_on_error=0:symbolize=1")
        self.logpath = f"{TRACE_DIR}/regression-{name}-xfwm4.log"
        self.log = open(self.logpath, "wb")
        self.wm = subprocess.Popen([XFWM4, "--compositor=off"], env=env, stdout=self.log,
                                   stderr=subprocess.STDOUT)
        self.wait(self.wm_running, "xfwm4 to become the window manager")
        self.clients = []

    def wm_running(self):
        if self.wm.poll() is not None:
            raise Fail(f"xfwm4 exited early rc={self.wm.returncode}")
        typ, fmt, n, after, data = U(), ctypes.c_int(), U(), U(), ctypes.c_void_p()
        x11.XGetWindowProperty(self.d, self.root, self.wm_check, 0, 1, 0, 0, ctypes.byref(typ),
                               ctypes.byref(fmt), ctypes.byref(n), ctypes.byref(after), ctypes.byref(data))
        if data.value:
            x11.XFree(data)
        return n.value > 0

    def drain(self):
        buf = ctypes.create_string_buffer(192)
        while x11.XPending(self.d):
            x11.XNextEvent(self.d, buf)
            typ = int.from_bytes(buf.raw[0:4], "little", signed=True)
            win = int.from_bytes(buf.raw[40:48], "little")
            if typ == DestroyNotify:
                self.destroyed.add(win)
            elif typ == UnmapNotify:
                self.unmapped.add(win)
            elif typ == MapNotify:
                self.unmapped.discard(win)

    def wait(self, pred, what, timeout=TIMEOUT):
        """Re-evaluate pred after every batch of X events until it holds or the timeout ends."""
        end = time.monotonic() + timeout
        fd = x11.XConnectionNumber(self.d)
        while True:
            self.drain()
            if pred():
                return
            left = end - time.monotonic()
            if left <= 0:
                raise Fail("timeout waiting for " + what)
            select.select([fd], [], [], left)

    def new_client(self, title, x=200, y=200, w=400, h=300):
        cd = x11.XOpenDisplay(self.disp.encode())    # own connection: the server can kill it (Close)
        win = x11.XCreateSimpleWindow(cd, x11.XRootWindow(cd, x11.XDefaultScreen(cd)), x, y, w, h, 0, 0, 0xffffff)
        x11.XStoreName(cd, win, title.encode())
        x11.XSelectInput(self.d, win, StructureNotifyMask)
        x11.XMapWindow(cd, win)
        x11.XSync(cd, 0)
        self.clients.append(cd)
        self.last = win
        self.wait(lambda: self.frame_of(win) != self.root, "window to be framed")
        self.wait(lambda: self.geom(win)[2:] == (w, h) and win not in self.unmapped, "window to settle")
        return win

    def frame_of(self, win):
        r, p, ch, n = U(), U(), ctypes.POINTER(U)(), ctypes.c_uint()
        x11.XQueryTree(self.d, win, ctypes.byref(r), ctypes.byref(p), ctypes.byref(ch), ctypes.byref(n))
        if ch:
            x11.XFree(ch)
        return p.value

    def geom(self, win):
        """x, y (root coordinates), width, height of a window."""
        r, x, y, w, h, bw, dep = U(), ctypes.c_int(), ctypes.c_int(), ctypes.c_uint(), ctypes.c_uint(), \
            ctypes.c_uint(), ctypes.c_uint()
        x11.XGetGeometry(self.d, win, ctypes.byref(r), ctypes.byref(x), ctypes.byref(y), ctypes.byref(w),
                         ctypes.byref(h), ctypes.byref(bw), ctypes.byref(dep))
        rx, ry, child = ctypes.c_int(), ctypes.c_int(), U()
        x11.XTranslateCoordinates(self.d, win, self.root, 0, 0, ctypes.byref(rx), ctypes.byref(ry),
                                  ctypes.byref(child))
        return rx.value, ry.value, w.value, h.value

    def frame_geom_and_buttons(self, win):
        frame = self.frame_of(win)
        r, p, ch, n = U(), U(), ctypes.POINTER(U)(), ctypes.c_uint()
        x11.XQueryTree(self.d, frame, ctypes.byref(r), ctypes.byref(p), ctypes.byref(ch), ctypes.byref(n))
        kids = [ch[i] for i in range(n.value)]
        if ch:
            x11.XFree(ch)
        btns = []
        for k in kids:
            if k == win:
                continue
            x, y, w, h = self.geom(k)
            fx, fy = self.geom(frame)[:2]
            if 18 <= w <= 30 and y == fy:                # titlebar buttons
                btns.append((x - fx, w, h))
        btns.sort(reverse=True)                          # right to left: Close, Maximize, Minimize
        return frame, self.geom(frame), btns

    def sync(self):
        x11.XSync(self.d, 0)

    def shade(self, win):
        ev = XClientMessageEvent()
        ev.type, ev.window, ev.format = 33, win, 32
        ev.message_type = x11.XInternAtom(self.d, b"_NET_WM_STATE", 0)
        ev.l[0], ev.l[1] = 1, x11.XInternAtom(self.d, b"_NET_WM_STATE_SHADED", 0)
        x11.XSendEvent(self.d, self.root, 0, SubstructureNotifyMask | (1 << 20), ctypes.byref(ev))
        x11.XFlush(self.d)
        frame = self.frame_of(win)
        h0 = self.geom(frame)[3]
        self.wait(lambda: self.geom(frame)[3] < h0, "window to be shaded")

    def destroy_client(self, win):
        cd = self.clients[-1]
        x11.XDestroyWindow(cd, win)
        x11.XSync(cd, 0)

    def nudge_until(self, tx, ty, pred, what):
        """Move the pointer to (tx, ty), then one pixel to the right and back, until pred holds.

        Motion sent before xfwm4 has grabbed the pointer is not seen by the drag loop; a
        new motion is, so repeat it until the client reacts."""
        end = time.monotonic() + TIMEOUT
        step = 0
        while True:
            self.pointer(tx + step % 2, ty)
            step += 1
            try:
                self.wait(pred, what, timeout=0.5)
                return
            except Fail:
                if time.monotonic() > end:
                    raise

    def pointer(self, x, y):
        xtst.XTestFakeMotionEvent(self.d, -1, x, y, 0)
        x11.XFlush(self.d)

    def button(self, b, down):
        xtst.XTestFakeButtonEvent(self.d, b, 1 if down else 0, 0)
        x11.XFlush(self.d)

    def key(self, name, down):
        kc = x11.XKeysymToKeycode(self.d, x11.XStringToKeysym(name.encode()))
        xtst.XTestFakeKeyEvent(self.d, kc, 1 if down else 0, 0)
        x11.XFlush(self.d)

    def close(self):
        alive = self.wm.poll() is None
        if alive:
            self.wm.terminate()
            try:
                self.wm.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.wm.kill()
        rc = self.wm.wait()
        self.xvfb.terminate()
        self.xvfb.wait()
        self.log.close()
        txt = open(self.logpath, errors="replace").read()
        asan = "ERROR: AddressSanitizer" in txt or "runtime error:" in txt
        return alive, rc, asan


def titlebar_point(s, win):
    frame, (fx, fy, fw, fh), btns = s.frame_geom_and_buttons(win)
    return fx + fw // 2, fy + 10


def sc_move(s):
    win = s.new_client("MOVE")
    x0, y0, w0, h0 = s.geom(win)
    px, py = titlebar_point(s, win)
    s.pointer(px, py)
    s.button(1, True)
    s.nudge_until(px + 60, py + 40, lambda: s.geom(win)[1] == y0 + 40 and s.geom(win)[0] - x0 in (60, 61),
                  "client to follow the pointer (+60,+40)")
    s.button(1, False)
    s.sync()
    x1, y1, w1, h1 = s.geom(win)
    if (x1 - x0 not in (60, 61)) or y1 != y0 + 40 or (w1, h1) != (w0, h0):
        raise Fail(f"moved to {(x1, y1)} size {(w1, h1)}, wanted {(x0 + 60, y0 + 40)} size {(w0, h0)}")
    return f"({x0},{y0}) -> ({x1},{y1}), size {w1}x{h1} unchanged"


def sc_escape(s):
    win = s.new_client("ESCAPE")
    x0, y0, w0, h0 = s.geom(win)
    px, py = titlebar_point(s, win)
    s.pointer(px, py)
    s.button(1, True)
    s.nudge_until(px + 60, py + 40, lambda: s.geom(win)[1] == y0 + 40 and s.geom(win)[0] - x0 in (60, 61),
                  "client to follow the pointer (+60,+40)")
    s.key("Escape", True)
    s.key("Escape", False)
    s.wait(lambda: s.geom(win)[:2] == (x0, y0), "Escape to put the client back")
    s.button(1, False)
    s.sync()
    x1, y1, w1, h1 = s.geom(win)
    if (x1, y1, w1, h1) != (x0, y0, w0, h0):
        raise Fail(f"after Escape {(x1, y1, w1, h1)}, wanted {(x0, y0, w0, h0)}")
    return f"dragged to ({x0 + 60},{y0 + 40}), Escape -> ({x1},{y1}) size {w1}x{h1}, original restored"


def sc_resize(s):
    win = s.new_client("RESIZE")
    x0, y0, w0, h0 = s.geom(win)
    cx, cy = x0 + w0 - 20, y0 + h0 - 20
    s.pointer(cx, cy)
    s.key("Alt_L", True)
    s.button(3, True)
    s.nudge_until(cx + 80, cy + 60, lambda: s.geom(win)[2] > w0 and s.geom(win)[3] > h0, "client to grow")
    s.button(3, False)
    s.key("Alt_L", False)
    s.sync()
    x1, y1, w1, h1 = s.geom(win)
    if not (w1 > w0 and h1 > h0):
        raise Fail(f"size {w0}x{h0} -> {w1}x{h1}")
    return f"size {w0}x{h0} -> {w1}x{h1}"


def click_button(s, win, index):
    frame, (fx, fy, fw, fh), btns = s.frame_geom_and_buttons(win)
    if len(btns) <= index:
        raise Fail(f"found only {len(btns)} titlebar buttons: {btns}")
    bx, bw, bh = btns[index]
    s.pointer(fx + bx + bw // 2, fy + bh // 2)
    s.button(1, True)
    s.button(1, False)
    return frame


def sc_close(s):
    win = s.new_client("CLOSE")
    frame = click_button(s, win, 0)
    s.wait(lambda: frame in s.destroyed, "frame of the closed window to be destroyed")
    return "Close button: the window's frame was destroyed, xfwm4 kept running"


def sc_minimize(s):
    win = s.new_client("MINIMIZE")
    click_button(s, win, 2)
    s.wait(lambda: win in s.unmapped, "client to be unmapped")
    return "Minimize button: the client window was unmapped (iconified), xfwm4 kept running"


def sc_maximize(s):
    win = s.new_client("MAXIMIZE")
    x0, y0, w0, h0 = s.geom(win)
    click_button(s, win, 1)
    s.wait(lambda: s.geom(win)[2] > 900 and s.geom(win)[3] > 600, "client to be maximized")
    x1, y1, w1, h1 = s.geom(win)
    return f"Maximize button: {w0}x{h0} -> {w1}x{h1}"


def gone_and_usable(s, frame):
    s.wait(lambda: frame in s.destroyed, "frame of the destroyed window to be destroyed")
    after = s.new_client("AFTER")
    if s.frame_of(after) == s.root:
        raise Fail("xfwm4 does not frame a new window")
    return "frame destroyed, and xfwm4 framed and settled a new window"


def lc_move_escape_destroy(s):
    win = s.new_client("LC-ESC")
    x0, y0, w0, h0 = s.geom(win)
    frame = s.frame_of(win)
    px, py = titlebar_point(s, win)
    s.pointer(px, py)
    s.button(1, True)
    s.nudge_until(px + 60, py + 40, lambda: s.geom(win)[0] - x0 in (60, 61), "client to follow the pointer")
    s.key("Escape", True)
    s.key("Escape", False)
    s.wait(lambda: s.geom(win)[:2] == (x0, y0), "Escape to put the client back")
    s.destroy_client(win)
    s.button(1, False)
    return "drag, Escape, destroy, release: " + gone_and_usable(s, frame)


def lc_shaded_move_destroy(s):
    win = s.new_client("LC-SHMOVE")
    frame = s.frame_of(win)
    s.shade(win)
    fx, fy, fw, fh = s.geom(frame)
    s.pointer(fx + fw // 2, fy + fh // 2)
    s.button(1, True)
    s.nudge_until(fx + fw // 2 + 60, fy + fh // 2 + 40, lambda: s.geom(frame)[0] - fx in (60, 61),
                  "shaded frame to follow the pointer")
    s.destroy_client(win)
    s.pointer(fx + fw // 2 + 90, fy + fh // 2 + 60)
    s.button(1, False)
    return "shaded, drag, destroy, motion, release: " + gone_and_usable(s, frame)


def lc_shaded_resize_destroy(s):
    win = s.new_client("LC-SHRESIZE")
    frame = s.frame_of(win)
    s.shade(win)
    fx, fy, fw, fh = s.geom(frame)
    s.pointer(fx + fw - 4, fy + fh // 2)
    s.key("Alt_L", True)
    s.button(3, True)
    s.nudge_until(fx + fw + 30, fy + fh // 2 + 10, lambda: s.geom(frame)[2] != fw, "shaded frame to resize")
    s.destroy_client(win)
    s.pointer(fx + fw + 60, fy + fh // 2 + 20)
    s.button(3, False)
    s.key("Alt_L", False)
    return "shaded, Alt+right-button resize, destroy, motion, release: " + gone_and_usable(s, frame)


def lc_shaded_button_destroy(s):
    win = s.new_client("LC-SHBTN")
    frame = s.frame_of(win)
    s.shade(win)
    fr, (fx, fy, fw, fh), btns = s.frame_geom_and_buttons(win)
    bx, bw, bh = btns[0]
    s.pointer(fx + bx + bw // 2, fy + bh // 2)
    s.button(1, True)
    s.sync()
    s.destroy_client(win)
    s.button(1, False)
    return "shaded, press Close, destroy, release: " + gone_and_usable(s, frame)


def main():
    failures = 0
    scenarios = [("move", sc_move), ("escape", sc_escape), ("resize", sc_resize),
                 ("close", sc_close), ("minimize", sc_minimize), ("maximize", sc_maximize)]
    if os.environ.get("LIFECYCLE"):
        scenarios += [("lifecycle_move_escape_destroy", lc_move_escape_destroy),
                      ("lifecycle_shaded_move_destroy", lc_shaded_move_destroy),
                      ("lifecycle_shaded_resize_destroy", lc_shaded_resize_destroy),
                      ("lifecycle_shaded_button_destroy", lc_shaded_button_destroy)]
    for name, fn in scenarios:
        s = Session(name)
        try:
            detail = fn(s)
            res = "PASS"
        except Fail as e:
            detail, res = f"{e} (client geometry at that point: {s.geom(s.last)})", "FAIL"
        alive, rc, asan = s.close()
        if res == "PASS" and (not alive or asan):
            res, detail = "FAIL", f"xfwm4 alive={alive} rc={rc} sanitizer_report={asan}"
        if res == "FAIL":
            failures += 1
        print(f"[{res}] {name}: {detail}; xfwm4 alive at end={alive}, sanitizer report={asan}", flush=True)
    print(f"regression failures: {failures}")
    sys.exit(1 if failures else 0)


main()
