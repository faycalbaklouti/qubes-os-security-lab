import sys
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib
w = Gtk.Window(title=sys.argv[1])
w.set_default_size(560, 220)
lab = Gtk.Label()
lab.set_markup('<span size="x-large">dom0-only window (test content)\nSECRET-LOOKING DOM0 TEXT: not from any qube</span>')
w.add(lab)
w.move(80, 80)
w.connect("destroy", Gtk.main_quit)
w.show_all()
GLib.timeout_add_seconds(240, Gtk.main_quit)
Gtk.main()
