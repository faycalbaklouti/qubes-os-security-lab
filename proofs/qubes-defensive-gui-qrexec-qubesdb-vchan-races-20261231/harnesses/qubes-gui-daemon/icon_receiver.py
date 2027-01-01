#!/usr/bin/python3
"""Check for window-icon-updater/icon-receiver against a real X server (Xvfb).

A qube's window can be destroyed after icon-receiver found it and before an
X request about it reaches the server. X answers such a request with a
BadWindow error, which xcffib raises from poll_for_event(). That must not
stop the receiver from handling the events behind it.

Usage: icon_receiver.py <path to icon-receiver>
"""
import importlib.machinery
import importlib.util
import struct
import sys
import types

import xcffib
import xcffib.xproto as xproto

failures = 0


def check(cond, what):
    global failures
    print("%s: %s" % ("ok" if cond else "FAIL", what))
    if not cond:
        failures += 1


def stub_module(name, **attrs):
    module = types.ModuleType(name)
    module.__dict__.update(attrs)
    sys.modules[name] = module
    return module


class QubesException(Exception):
    pass


# icon-receiver imports the Qubes libraries for the parts that this test
# does not touch
stub_module("qubesimgconverter", ICON_MAXSIZE=1024, Image=object)
stub_module("qubesadmin", Qubes=lambda: types.SimpleNamespace())
stub_module("qubesadmin.exc", QubesException=QubesException)
try:
    import numpy  # noqa: F401
except ImportError:
    stub_module("numpy")


def load_receiver(path):
    loader = importlib.machinery.SourceFileLoader("icon_receiver", path)
    spec = importlib.util.spec_from_loader("icon_receiver", loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def intern(conn, name):
    return conn.core.InternAtom(False, len(name), name).reply().atom


def make_qube_window(conn, root, vmname, remote_id):
    """Create a window that looks like one that gui-daemon made."""
    wid = conn.generate_id()
    conn.core.CreateWindow(
        xproto.WindowClass.CopyFromParent, wid, root, 0, 0, 10, 10, 0,
        xproto.WindowClass.InputOutput, xcffib.CopyFromParent, 0, [])
    conn.core.ChangeProperty(
        xproto.PropMode.Replace, wid, intern(conn, "_QUBES_VMNAME"),
        xproto.Atom.STRING, 8, len(vmname), vmname)
    conn.core.ChangeProperty(
        xproto.PropMode.Replace, wid, intern(conn, "_QUBES_VMWINDOWID"),
        xproto.Atom.WINDOW, 32, 1, struct.pack("I", remote_id))
    conn.flush()
    return wid


def main(path):
    receiver = load_receiver(path).IconReceiver()
    other = xcffib.connect()
    root = other.get_setup().roots[0].root

    gone = make_qube_window(other, root, b"work", 0x100)
    kept = make_qube_window(other, root, b"work", 0x101)
    other.core.GetInputFocus().reply()
    receiver.refresh_windows_mapping()
    check(set(receiver.local2remote_window_map) == {gone, kept},
          "both windows are known to the receiver")

    # the window goes away, the receiver does not know yet and sets an icon
    other.core.DestroyWindow(gone)
    other.core.GetInputFocus().reply()
    receiver.set_icon_for_window(gone, struct.pack("III", 1, 1, 0))
    # round trip, so that the BadWindow error has arrived
    receiver.conn.core.GetInputFocus().reply()
    # and a second window goes away behind the error
    other.core.DestroyWindow(kept)
    other.core.GetInputFocus().reply()
    receiver.conn.core.GetInputFocus().reply()

    try:
        receiver.handle_pending_events()
        raised = None
    except xproto.WindowError as err:
        raised = err
    check(raised is None,
          "an error about a destroyed window does not escape")
    check(kept not in receiver.local2remote_window_map,
          "one call also forgets the destroyed window behind the error")
    print("receiver checks %s" % ("FAILED" if failures else "passed"))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
