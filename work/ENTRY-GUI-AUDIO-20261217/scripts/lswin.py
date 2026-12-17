#!/usr/bin/python3
"""List or wait for the dom0 X windows that qubes-guid made for one qube.

Usage: lswin.py list VMNAME | lswin.py wait VMNAME TITLE_PART TIMEOUT
"""
import sys
import time

from Xlib import X, display, error

MAP_STATES = ("IsUnmapped", "IsUnviewable", "IsViewable")


def window_title(dpy, win):
    for name in ("_NET_WM_NAME", "WM_NAME"):
        prop = win.get_full_property(dpy.intern_atom(name), X.AnyPropertyType)
        if prop is not None and prop.format == 8:
            return bytes(prop.value).decode(errors="replace")
    return ""


def qube_windows(dpy, vmname):
    atom = dpy.intern_atom("_QUBES_VMNAME", only_if_exists=True)
    found = []
    if atom == X.NONE:
        return found

    def walk(win):
        try:
            children = win.query_tree().children
        except error.XError:
            return
        for child in children:
            try:
                prop = child.get_full_property(atom, X.AnyPropertyType)
                if prop is not None and bytes(prop.value).decode(
                        errors="replace") == vmname:
                    attrs = child.get_attributes()
                    geom = child.get_geometry()
                    found.append((child.id, attrs.map_state, geom.width,
                                  geom.height, window_title(dpy, child)))
            except error.XError:
                pass
            walk(child)

    walk(dpy.screen().root)
    return found


def main():
    mode, vmname = sys.argv[1], sys.argv[2]
    dpy = display.Display()
    if mode == "list":
        wins = qube_windows(dpy, vmname)
        if not wins:
            print("  (no windows)")
        for wid, state, width, height, name in wins:
            print(f"  0x{wid:x} {MAP_STATES[state]} {width}x{height} "
                  f"name={name!r}")
        return 0
    want, timeout = sys.argv[3], float(sys.argv[4])
    start = time.monotonic()
    while time.monotonic() - start < timeout:
        for wid, state, _width, _height, name in qube_windows(dpy, vmname):
            if state == X.IsViewable and want in name:
                print(f"0x{wid:x} {time.monotonic() - start:.2f}")
                return 0
        time.sleep(0.2)
    print(f"TIMEOUT {timeout:.0f}")
    return 1


if __name__ == "__main__":
    sys.exit(main())
