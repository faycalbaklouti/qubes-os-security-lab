#!/usr/bin/python3
"""GTK3 test windows for the dummyqbs pixmap check, run as the user in the qube.

  gtkload.py anim OUT  480x320 area repainted every 33 ms; after 3 s of warm-up it counts its
                       repaints and the qube Xorg's CPU ticks (utime+stime) for 20 s and writes
                       "frames N xorg_ticks T" to OUT; then it resizes itself to 640x400 (t=24 s),
                       hides (t=27 s), shows again (t=30 s) and quits at t=45 s.
  gtkload.py argb      half-transparent window with an RGBA visual, 120 s
  gtkload.py tray      tray icon, 120 s
  gtkload.py popup     200x120 override-redirect (GTK popup) window at 60,60, 120 s
"""
import os
import sys
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib


def xorg_ticks():
    for pid in os.listdir("/proc"):
        if not pid.isdigit():
            continue
        try:
            with open(f"/proc/{pid}/comm") as f:
                if f.read().strip() != "Xorg":
                    continue
            with open(f"/proc/{pid}/stat") as f:
                fields = f.read().rsplit(")", 1)[1].split()
            return int(fields[11]) + int(fields[12])
        except OSError:
            continue
    raise SystemExit("no Xorg process")


mode = sys.argv[1]
if mode == "tray":
    icon = Gtk.StatusIcon.new_from_icon_name("dialog-information")
    icon.set_title("RV3-TRAY")
    icon.set_visible(True)
elif mode == "popup":
    win = Gtk.Window(type=Gtk.WindowType.POPUP, title="RV3-POPUP")
    win.set_default_size(200, 120)
    win.move(60, 60)
    win.add(Gtk.Label(label="RV3 popup"))
    win.show_all()
else:
    win = Gtk.Window(title="RV3-" + mode.upper())
    win.set_default_size(480, 320)
    if mode == "argb":
        visual = win.get_screen().get_rgba_visual()
        if visual:
            win.set_visual(visual)
        win.set_app_paintable(True)
    area = Gtk.DrawingArea()
    win.add(area)
    state = {"t": 0, "frames": 0, "counting": False}

    def draw(widget, cr):
        if mode == "argb":
            cr.set_source_rgba(0.2, 0.4, 0.9, 0.5)
            cr.paint()
            return
        if state["counting"]:
            state["frames"] += 1
        width = widget.get_allocation().width
        height = widget.get_allocation().height
        for i in range(0, width, 8):
            cr.set_source_rgb((i + state["t"] * 4) % 256 / 255,
                              0.5 + 0.4 * ((i + state["t"]) % 60) / 60, 0.6)
            cr.rectangle(i, 0, 8, height)
            cr.fill()

    area.connect("draw", draw)
    win.show_all()
    if mode == "anim":
        out = sys.argv[2]

        def tick():
            state["t"] += 1
            area.queue_draw()
            return True

        def start():
            state["ticks0"] = xorg_ticks()
            state["counting"] = True

        def stop():
            ticks = xorg_ticks() - state["ticks0"]
            state["counting"] = False
            with open(out, "w") as f:
                f.write(f"frames {state['frames']} xorg_ticks {ticks}\n")

        GLib.timeout_add(33, tick)
        GLib.timeout_add(3000, lambda: start() and False)
        GLib.timeout_add(23000, lambda: stop() and False)
        GLib.timeout_add(24000, lambda: win.resize(640, 400) and False)
        GLib.timeout_add(27000, lambda: win.hide() and False)
        GLib.timeout_add(30000, lambda: win.show_all() and False)
        GLib.timeout_add(45000, lambda: Gtk.main_quit() and False)
if mode != "anim":
    GLib.timeout_add_seconds(120, Gtk.main_quit)
Gtk.main()
