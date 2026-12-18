#!/usr/bin/env python3
import json
import sys
import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gtk, Gdk, GLib

events = []


def emit(obj):
    print(json.dumps(obj), flush=True)


def main():
    icon = Gtk.StatusIcon.new_from_icon_name("dialog-warning")
    icon.set_title("wmdiv-tray-probe")
    icon.set_tooltip_text("wmdiv-tray-probe")
    icon.set_visible(True)

    menu = Gtk.Menu()
    item = Gtk.MenuItem(label="Close probe menu")
    menu.append(item)
    menu.show_all()

    def on_activate(_ic):
        emit({"event": "activate"})

    def on_button_press(_ic, ev):
        emit({"event": "button_press", "button": ev.button})

    icon.connect("activate", on_activate)
    icon.connect("button-press-event", on_button_press)

    def poll_x11():
        dpy = Gdk.Display.get_default()
        if icon.is_embedded():
            ok, _scr, area, _ori = icon.get_geometry()
            emit({"event": "embedded", "ok": ok, "area": [area.x, area.y, area.width, area.height] if ok else None})
            return False
        return True

    def on_event(ev):
        t = ev.type
        if t == Gdk.EventType.KEY_PRESS:
            emit({"event": "key_press", "keyval": int(ev.keyval), "hw_keycode": int(ev.hardware_keycode)})
        elif t == Gdk.EventType.FOCUS_CHANGE:
            emit({"event": "focus_change", "in": bool(ev.in_)})
        Gtk.main_do_event(ev)

    Gdk.Event.handler_set(on_event)
    GLib.timeout_add(150, poll_x11)
    GLib.timeout_add_seconds(60, Gtk.main_quit)
    emit({"event": "started"})
    Gtk.main()


if __name__ == "__main__":
    main()
