
import gi, sys
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib
icon = Gtk.StatusIcon.new_from_icon_name("dialog-information")
icon.set_tooltip_text("e2e tray icon")
GLib.timeout_add_seconds(int(sys.argv[1]), Gtk.main_quit)
Gtk.main()
