#!/usr/bin/env python3
import json
import sys
import time
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gtk, Gdk

def main():
    title = sys.argv[1]
    pos_x = int(sys.argv[2])
    pos_y = int(sys.argv[3])
    log_path = sys.argv[4]
    clip_text = sys.argv[5] if len(sys.argv) > 5 else ""

    logf = open(log_path, "w", buffering=1)

    def rec(kind, **kw):
        row = {"t": round(time.time(), 6), "kind": kind}
        row.update(kw)
        logf.write(json.dumps(row) + "\n")

    win = Gtk.Window(title=title)
    win.set_default_size(360, 180)
    win.move(pos_x, pos_y)
    entry = Gtk.Entry()
    entry.set_text("")
    win.add(entry)

    win.add_events(
        Gdk.EventMask.KEY_PRESS_MASK
        | Gdk.EventMask.KEY_RELEASE_MASK
        | Gdk.EventMask.FOCUS_CHANGE_MASK
        | Gdk.EventMask.BUTTON_PRESS_MASK
    )

    def on_key_press(_w, ev):
        rec("KeyPress", keycode=int(ev.hardware_keycode), keyval=int(ev.keyval),
            name=Gdk.keyval_name(ev.keyval), state=int(ev.state))
        return False

    def on_key_release(_w, ev):
        rec("KeyRelease", keycode=int(ev.hardware_keycode), keyval=int(ev.keyval),
            name=Gdk.keyval_name(ev.keyval), state=int(ev.state))
        return False

    def on_focus_in(_w, _ev):
        rec("FocusIn")
        return False

    def on_focus_out(_w, _ev):
        rec("FocusOut")
        return False

    def on_button(_w, ev):
        rec("ButtonPress", button=int(ev.button), x=float(ev.x), y=float(ev.y))
        return False

    win.connect("key-press-event", on_key_press)
    win.connect("key-release-event", on_key_release)
    win.connect("focus-in-event", on_focus_in)
    win.connect("focus-out-event", on_focus_out)
    win.connect("button-press-event", on_button)
    win.connect("destroy", Gtk.main_quit)

    win.show_all()
    entry.grab_focus()
    if clip_text:
        cb = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
        cb.set_text(clip_text, -1)
        cb.store()
        rec("ClipboardSet", len=len(clip_text))
    rec("Ready", title=title, x=pos_x, y=pos_y)
    Gtk.main()

if __name__ == "__main__":
    main()
