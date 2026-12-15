import sys
import gi
gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GLib, Gtk


def run_popup_qa(width, height, hold_ms):
    popup = Gtk.Window(type=Gtk.WindowType.POPUP)
    popup.set_default_size(width, height)
    popup.set_size_request(width, height)
    label = Gtk.Label(label="QA popup stacking sample")
    popup.add(label)
    screen = Gdk.Screen.get_default()
    pos_x = max(0, (screen.get_width() - width) // 2)
    pos_y = max(0, (screen.get_height() - height) // 2)
    popup.move(pos_x, pos_y)
    popup.show_all()
    Gdk.flush()
    print(f"POPUP_SHOWN geom={width}x{height}+{pos_x}+{pos_y}", flush=True)
    GLib.timeout_add(hold_ms, Gtk.main_quit)
    Gtk.main()
    print("POPUP_CLOSED", flush=True)


if __name__ == "__main__":
    w = int(sys.argv[1]) if len(sys.argv) > 1 else 360
    h = int(sys.argv[2]) if len(sys.argv) > 2 else 200
    ms = int(sys.argv[3]) if len(sys.argv) > 3 else 3500
    run_popup_qa(w, h, ms)
