#!/usr/bin/python3
# VM side of the IF9 lock-screen test: map a bright override-redirect popup (like a
# messenger toast) in the middle of the screen, then unmap it, in a loop.
import sys, gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib, Gdk
period_ms = int(sys.argv[1]) if len(sys.argv) > 1 else 200
shown_ms = int(sys.argv[2]) if len(sys.argv) > 2 else 100
w = Gtk.Window(type=Gtk.WindowType.POPUP)
w.set_default_size(480, 160)
w.move(400, 320)
lbl = Gtk.Label()
lbl.set_markup('<span size="xx-large" foreground="black" weight="bold">VM POPUP: private message</span>')
w.add(lbl)
css = Gtk.CssProvider(); css.load_from_data(b"window { background-color: #ff00ff; }")
Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), css, Gtk.STYLE_PROVIDER_PRIORITY_USER)
count = [0]
def show():
    w.show_all(); count[0] += 1
    GLib.timeout_add(shown_ms, hide)
    return False
def hide():
    w.hide()
    if count[0] % 50 == 0:
        print("maps", count[0], flush=True)
    GLib.timeout_add(period_ms - shown_ms, show)
    return False
GLib.idle_add(show)
Gtk.main()
