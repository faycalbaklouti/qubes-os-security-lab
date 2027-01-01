#!/usr/bin/env python3
"""Minimal X11 regression test for qubes-gui-daemon FocusIn(NotifyWhileGrabbed).

Run inside a running AppVM (e.g. `untrusted`) while dom0 holds a keyboard grab
(such as a locked screen) and type lowercase letters/digits at the locked dom0
screen. On unpatched qubes-gui-daemon <= 4.3.23, mapping a managed window behind
the grab causes xfwm4 to emit FocusIn(NotifyWhileGrabbed), making qubes-guid
send a full MSG_KEYMAP_NOTIFY containing non-modifier keys held on dom0.
"""
import ctypes
import sys
import time

x11 = ctypes.CDLL("libX11.so.6")
xtst = ctypes.CDLL("libXtst.so.6")

x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultScreen.argtypes = [ctypes.c_void_p]
x11.XRootWindow.restype = ctypes.c_ulong
x11.XRootWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XCreateSimpleWindow.restype = ctypes.c_ulong
x11.XCreateSimpleWindow.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_int,
    ctypes.c_uint, ctypes.c_uint, ctypes.c_uint, ctypes.c_ulong, ctypes.c_ulong,
]
x11.XSelectInput.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_long]
x11.XMapWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XDestroyWindow.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
x11.XQueryKeymap.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
x11.XKeysymToKeycode.restype = ctypes.c_ubyte
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]


def main() -> int:
    duration = float(sys.argv[1]) if len(sys.argv) > 1 else 15.0
    display = x11.XOpenDisplay(None)
    if not display:
        print("failed to open X11 display", file=sys.stderr)
        return 2
    root = x11.XRootWindow(display, x11.XDefaultScreen(display))

    kc_to_ch = {}
    for ch in "abcdefghijklmnopqrstuvwxyz0123456789":
        ks = x11.XStringToKeysym(ch.encode())
        kc = x11.XKeysymToKeycode(display, ks)
        if kc:
            kc_to_ch[kc] = ch
    probe_kcs = sorted(kc_to_ch)
    keymap = (ctypes.c_char * 32)()

    observed = []
    resets = 0
    deadline = time.monotonic() + duration
    try:
        while time.monotonic() < deadline:
            for kc in probe_kcs:
                xtst.XTestFakeKeyEvent(display, kc, 1, 0)
            x11.XSync(display, 0)

            win = x11.XCreateSimpleWindow(display, root, 300, 250, 400, 250, 1, 0, 0xFFFFFF)
            x11.XSelectInput(display, win, 1)
            x11.XMapWindow(display, win)
            x11.XFlush(display)
            time.sleep(0.08)

            x11.XQueryKeymap(display, keymap)
            raw = bytes(keymap)
            still_down = [kc_to_ch[kc] for kc in probe_kcs if raw[kc // 8] & (1 << (kc % 8))]
            x11.XDestroyWindow(display, win)
            x11.XFlush(display)

            if len(still_down) <= 3:
                resets += 1
                for ch in still_down:
                    if not observed or observed[-1] != ch:
                        observed.append(ch)
                        print(f"observed key: {ch}", flush=True)
    finally:
        for kc in probe_kcs:
            xtst.XTestFakeKeyEvent(display, kc, 0, 0)
        x11.XSync(display, 0)

    print(f"done: keymap_resets={resets} observed={''.join(observed)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
