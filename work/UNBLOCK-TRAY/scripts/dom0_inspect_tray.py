#!/usr/bin/env python3
"""Inspect real XFCE panel systray & VM tray windows on dom0 :0, plus optional full-screen capture."""
import argparse
import ctypes
import ctypes.util
import os
import subprocess
import sys
import time
import zlib

import gi
gi.require_version("Gdk", "3.0")
gi.require_version("GdkX11", "3.0")
from gi.repository import Gdk, GdkX11

xlib = ctypes.cdll.LoadLibrary(ctypes.util.find_library("X11"))


class XWindowAttributes(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("width", ctypes.c_int),
        ("height", ctypes.c_int),
        ("border_width", ctypes.c_int),
        ("depth", ctypes.c_int),
        ("visual", ctypes.c_void_p),
        ("root", ctypes.c_ulong),
        ("c_class", ctypes.c_int),
        ("bit_gravity", ctypes.c_int),
        ("win_gravity", ctypes.c_int),
        ("backing_store", ctypes.c_int),
        ("backing_planes", ctypes.c_ulong),
        ("backing_pixel", ctypes.c_ulong),
        ("save_under", ctypes.c_int),
        ("colormap", ctypes.c_ulong),
        ("map_installed", ctypes.c_int),
        ("map_state", ctypes.c_int),
        ("all_event_masks", ctypes.c_long),
        ("your_event_mask", ctypes.c_long),
        ("do_not_propagate_mask", ctypes.c_long),
        ("override_redirect", ctypes.c_int),
        ("screen", ctypes.c_void_p),
    ]


xlib.XOpenDisplay.argtypes = [ctypes.c_char_p]
xlib.XOpenDisplay.restype = ctypes.c_void_p
xlib.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
xlib.XDefaultRootWindow.restype = ctypes.c_ulong
xlib.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
xlib.XInternAtom.restype = ctypes.c_ulong
xlib.XGetSelectionOwner.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
xlib.XGetSelectionOwner.restype = ctypes.c_ulong
xlib.XQueryTree.argtypes = [
    ctypes.c_void_p,
    ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)),
    ctypes.POINTER(ctypes.c_uint),
]
xlib.XQueryTree.restype = ctypes.c_int
xlib.XFree.argtypes = [ctypes.c_void_p]
xlib.XGetWindowAttributes.argtypes = [
    ctypes.c_void_p,
    ctypes.c_ulong,
    ctypes.POINTER(XWindowAttributes),
]
xlib.XGetWindowAttributes.restype = ctypes.c_int
xlib.XTranslateCoordinates.argtypes = [
    ctypes.c_void_p,
    ctypes.c_ulong,
    ctypes.c_ulong,
    ctypes.c_int,
    ctypes.c_int,
    ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong),
]
xlib.XTranslateCoordinates.restype = ctypes.c_int
xlib.XGetWindowProperty.argtypes = [
    ctypes.c_void_p,
    ctypes.c_ulong,
    ctypes.c_ulong,
    ctypes.c_long,
    ctypes.c_long,
    ctypes.c_int,
    ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_void_p),
]
xlib.XGetWindowProperty.restype = ctypes.c_int

# Prevent XError crashes when windows disappear mid-tree walk
XErrorHandler = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)
_err_cb = XErrorHandler(lambda d, e: 0)
xlib.XSetErrorHandler(_err_cb)


def get_str_prop(dpy, win, atom):
    act_type = ctypes.c_ulong()
    act_fmt = ctypes.c_int()
    nitems = ctypes.c_ulong()
    bytes_after = ctypes.c_ulong()
    prop = ctypes.c_void_p()
    rc = xlib.XGetWindowProperty(
        dpy,
        win,
        atom,
        0,
        256,
        0,
        0,
        ctypes.byref(act_type),
        ctypes.byref(act_fmt),
        ctypes.byref(nitems),
        ctypes.byref(bytes_after),
        ctypes.byref(prop),
    )
    if rc != 0 or not prop.value or nitems.value == 0:
        if prop.value:
            xlib.XFree(prop)
        return ""
    raw = ctypes.string_at(prop.value, nitems.value)
    xlib.XFree(prop)
    parts = [p.decode("utf-8", "replace") for p in raw.split(b"\x00") if p]
    return ":".join(parts)


def pixbuf_stats(pb):
    if pb is None:
        return "pixbuf=None"
    w, h = pb.get_width(), pb.get_height()
    n_ch = pb.get_n_channels()
    stride = pb.get_rowstride()
    buf = pb.get_pixels()
    rgb_bytes = bytearray()
    colors = set()
    for y in range(h):
        row_off = y * stride
        for x in range(w):
            off = row_off + x * n_ch
            r, g, b = buf[off], buf[off + 1], buf[off + 2]
            rgb_bytes.extend((r, g, b))
            colors.add((r, g, b))

    def px_at(px, py):
        px = max(0, min(w - 1, px))
        py = max(0, min(h - 1, py))
        off = py * stride + px * n_ch
        return f"{buf[off]:02x}{buf[off+1]:02x}{buf[off+2]:02x}"

    crc = zlib.crc32(bytes(rgb_bytes)) & 0xFFFFFFFF
    return (
        f"hash={crc:08x} uniq_colors={len(colors)} "
        f"px00={px_at(0, 0)} px_qtr={px_at(w // 4, h // 4)} px_mid={px_at(w // 2, h // 2)}"
    )


def walk_tree(dpy, root):
    parent_map = {}
    order = []
    stack = [root]
    while stack:
        w = stack.pop()
        order.append(w)
        r_ret = ctypes.c_ulong()
        p_ret = ctypes.c_ulong()
        children = ctypes.POINTER(ctypes.c_ulong)()
        nchild = ctypes.c_uint()
        if xlib.XQueryTree(
            dpy,
            w,
            ctypes.byref(r_ret),
            ctypes.byref(p_ret),
            ctypes.byref(children),
            ctypes.byref(nchild),
        ):
            for i in range(nchild.value):
                c = children[i]
                parent_map[c] = w
                stack.append(c)
            if children:
                xlib.XFree(children)
    return order, parent_map


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vm", default="e2e-tray-app")
    ap.add_argument("--label", default="")
    ap.add_argument("--shot", default="")
    args = ap.parse_args()

    dpy = xlib.XOpenDisplay(b":0")
    if not dpy:
        print("ERROR: cannot open DISPLAY :0", file=sys.stderr)
        sys.exit(1)
    root = xlib.XDefaultRootWindow(dpy)
    a_tray = xlib.XInternAtom(dpy, b"_NET_SYSTEM_TRAY_S0", 0)
    a_vm = xlib.XInternAtom(dpy, b"_QUBES_VMNAME", 0)
    a_vmwin = xlib.XInternAtom(dpy, b"_QUBES_VMWINDOWID", 0)
    a_cls = xlib.XInternAtom(dpy, b"WM_CLASS", 0)
    a_name = xlib.XInternAtom(dpy, b"WM_NAME", 0)
    a_netname = xlib.XInternAtom(dpy, b"_NET_WM_NAME", 0)

    tray_owner = xlib.XGetSelectionOwner(dpy, a_tray)
    tray_owner_name = get_str_prop(dpy, tray_owner, a_netname) or get_str_prop(dpy, tray_owner, a_name) if tray_owner else "None"
    print(f"[TRAY_INSPECT {args.label}] _NET_SYSTEM_TRAY_S0=0x{tray_owner:x} ({tray_owner_name})")

    gdk_disp = GdkX11.X11Display.get_default()
    gdk_root = Gdk.get_default_root_window()

    all_wins, parent_map = walk_tree(dpy, root)
    found = 0
    for w in all_wins:
        vmname = get_str_prop(dpy, w, a_vm)
        if vmname != args.vm:
            continue
        found += 1
        attr = XWindowAttributes()
        xlib.XGetWindowAttributes(dpy, w, ctypes.byref(attr))
        rx, ry = ctypes.c_int(), ctypes.c_int()
        child_ret = ctypes.c_ulong()
        xlib.XTranslateCoordinates(dpy, w, root, 0, 0, ctypes.byref(rx), ctypes.byref(ry), ctypes.byref(child_ret))
        cls = get_str_prop(dpy, w, a_cls)
        nm = get_str_prop(dpy, w, a_netname) or get_str_prop(dpy, w, a_name)

        # Build parent chain to see if embedded under xfce4-panel / wrapper-2.0
        chain = []
        cur = parent_map.get(w, 0)
        while cur and cur != root and len(chain) < 10:
            cn = get_str_prop(dpy, cur, a_cls) or get_str_prop(dpy, cur, a_name)
            chain.append(f"0x{cur:x}({cn})")
            cur = parent_map.get(cur, 0)
        embedded_in_panel = any("wrapper-2.0" in c or "xfce4-panel" in c for c in chain)

        win_stats = "unviewable"
        root_stats = "unviewable"
        if attr.map_state == 2 and attr.width > 0 and attr.height > 0:
            fw = GdkX11.X11Window.foreign_new_for_display(gdk_disp, w)
            pb_w = Gdk.pixbuf_get_from_window(fw, 0, 0, attr.width, attr.height) if fw else None
            win_stats = pixbuf_stats(pb_w)
            if 0 <= rx.value < gdk_root.get_width() and 0 <= ry.value < gdk_root.get_height():
                cw = min(attr.width, gdk_root.get_width() - rx.value)
                ch = min(attr.height, gdk_root.get_height() - ry.value)
                pb_r = Gdk.pixbuf_get_from_window(gdk_root, rx.value, ry.value, cw, ch)
                root_stats = pixbuf_stats(pb_r)

        map_str = {0: "IsUnmapped", 1: "IsUnviewable", 2: "IsViewable"}.get(attr.map_state, str(attr.map_state))
        print(
            f"  VMWIN xid=0x{w:x} class='{cls}' name='{nm}' map={map_str} "
            f"geom={attr.width}x{attr.height}+{rx.value}+{ry.value} "
            f"in_xfce_panel={embedded_in_panel} parents={'->'.join(chain) if chain else 'root'}"
        )
        print(f"    win_pixels : {win_stats}")
        print(f"    root_pixels: {root_stats}")

    if found == 0:
        print(f"  (no X11 windows found for VM {args.vm})")

    if args.shot:
        os.makedirs(os.path.dirname(os.path.abspath(args.shot)), exist_ok=True)
        subprocess.run(["timeout", "5", "xset", "s", "reset"], check=False)
        subprocess.run(["timeout", "5", "xset", "dpms", "force", "on"], check=False)
        time.sleep(0.4)
        rc = subprocess.run(["timeout", "20", "xfce4-screenshooter", "-f", "-s", args.shot], check=False).returncode
        if rc != 0 or not os.path.exists(args.shot):
            pb_full = Gdk.pixbuf_get_from_window(gdk_root, 0, 0, gdk_root.get_width(), gdk_root.get_height())
            pb_full.savev(args.shot, "png", [], [])
        pb_chk = Gdk.pixbuf_get_from_window(gdk_root, 0, 0, gdk_root.get_width(), gdk_root.get_height())
        print(f"  FULLSCREEN_SHOT saved={args.shot} bytes={os.path.getsize(args.shot)} root={gdk_root.get_width()}x{gdk_root.get_height()} {pixbuf_stats(pb_chk)}")


if __name__ == "__main__":
    main()
