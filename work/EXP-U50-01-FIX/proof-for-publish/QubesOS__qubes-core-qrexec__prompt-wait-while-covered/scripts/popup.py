#!/usr/bin/python3
"""usage: popup.py before|after|gone|none

Shows a window, then a popup (override-redirect) over the screen centre, and
copies a file to another qube so that dom0 asks for confirmation.
  before  map the popup, start the copy 0.3 s later
  after   start the copy, map the popup when this window loses the focus
  gone    as after, and hide the popup 2 s after mapping it
  none    start the copy, show no popup
"""
import subprocess
import sys
import time

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GLib, Gtk

MODE = sys.argv[1]
WIDTH, HEIGHT = 620, 330
T0 = time.monotonic()
state = {"focused": False, "copy": False, "shown": False}


def log(msg):
    print("%.3f %s" % (time.monotonic() - T0, msg), flush=True)


popup = Gtk.Window(type=Gtk.WindowType.POPUP)
popup.set_size_request(WIDTH, HEIGHT)
popup.add(Gtk.Label(label="Popup of the test qube"))
geom = Gdk.Display.get_default().get_monitor(0).get_geometry()
popup.move((geom.width - WIDTH) // 2, (geom.height - HEIGHT) // 2)


def show_popup():
    popup.show_all()
    state["shown"] = True
    log("popup mapped")
    if MODE == "gone":
        GLib.timeout_add(2000, hide_popup)
    return False


def hide_popup():
    popup.hide()
    log("popup hidden")
    return False


def start_copy():
    state["copy"] = True
    log("copy started")
    subprocess.Popen(["qvm-copy", "/home/user/testfile.txt"])
    return False


def focus_in(_widget, _event):
    if not state["focused"]:
        state["focused"] = True
        log("window focused")
        if MODE == "before":
            show_popup()
        GLib.timeout_add(300, start_copy)
    return False


def focus_out(_widget, _event):
    if MODE in ("after", "gone") and state["copy"] and not state["shown"]:
        log("window lost the focus")
        show_popup()
    return False


win = Gtk.Window(title="Test window")
win.set_default_size(560, 360)
win.add(Gtk.Label(label="Test window of the qube"))
win.connect("focus-in-event", focus_in)
win.connect("focus-out-event", focus_out)
win.show_all()
GLib.timeout_add(9000, Gtk.main_quit)
Gtk.main()
log("done")
