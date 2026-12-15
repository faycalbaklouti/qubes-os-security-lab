import json
import sys
import time
import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GdkX11", "3.0")
from gi.repository import Gtk, Gdk, GdkX11


def pump(sec):
    t0 = time.monotonic()
    while time.monotonic() - t0 < sec:
        while Gtk.events_pending():
            Gtk.main_iteration()
        time.sleep(0.01)


def main():
    mode = sys.argv[1]
    disp = Gdk.Display.get_default()

    w1 = Gtk.Window(title="GTK FSP Probe 1")
    w1.set_default_size(260, 120)
    w1.move(480, 300)
    w1.set_keep_above(True)
    btn = Gtk.Button(label="Dismiss")
    w1.add(btn)
    w1.show_all()
    pump(0.6)
    ut_initial = GdkX11.X11Display.get_user_time(disp)
    print("PROBE1_SHOWN", json.dumps({"gdk_user_time": int(ut_initial)}), flush=True)

    line = sys.stdin.readline().strip()
    if mode == "synth_key_dismiss":
        ev = Gdk.Event.new(Gdk.EventType.KEY_PRESS)
        ev.key.window = w1.get_window()
        ev.key.time = int(line)
        ev.key.keyval = Gdk.KEY_Escape
        Gtk.main_do_event(ev)
    elif mode == "synth_btn_dismiss":
        ev = Gdk.Event.new(Gdk.EventType.BUTTON_PRESS)
        ev.button.window = btn.get_window()
        ev.button.time = int(line)
        ev.button.button = 1
        Gtk.main_do_event(ev)
    elif mode == "stale_delay":
        ev = Gdk.Event.new(Gdk.EventType.KEY_PRESS)
        ev.key.window = w1.get_window()
        ev.key.time = int(line)
        ev.key.keyval = Gdk.KEY_Escape
        Gtk.main_do_event(ev)

    w1.close()
    pump(0.3)
    ut_after_w1 = GdkX11.X11Display.get_user_time(disp)

    if mode == "stale_delay":
        sys.stdin.readline()

    w2 = Gtk.Window(title="GTK FSP Probe 2")
    w2.set_default_size(260, 120)
    w2.move(480, 300)
    w2.set_keep_above(True)
    w2.show_all()
    pump(0.6)
    print("PROBE2_SHOWN", json.dumps({"gdk_user_time_after_w1": int(ut_after_w1)}), flush=True)
    sys.stdin.readline()
    w2.close()
    pump(0.2)


if __name__ == "__main__":
    main()
