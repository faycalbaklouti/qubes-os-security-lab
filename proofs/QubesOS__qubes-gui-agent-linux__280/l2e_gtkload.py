#!/usr/bin/python3
"""GTK3 test window for gui-agent checks: 'anim' repaints a 480x320 image area 30 times per second
(like an image viewer or video), 'tray' shows a tray icon, 'argb' shows a half-transparent window."""
import sys, gi, math
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib, Gdk
mode = sys.argv[1]
if mode == "tray":
    icon = Gtk.StatusIcon.new_from_icon_name("dialog-information"); icon.set_title("L2E-TRAY"); icon.set_visible(True)
else:
    win = Gtk.Window(title="L2E-" + mode.upper()); win.set_default_size(480, 320)
    if mode == "argb":
        scr = win.get_screen(); v = scr.get_rgba_visual()
        if v: win.set_visual(v)
        win.set_app_paintable(True)
    area = Gtk.DrawingArea(); win.add(area); t = [0]
    def draw(w, cr):
        a = w.get_allocation()
        if mode == "argb":
            cr.set_source_rgba(0.2, 0.4, 0.9, 0.5); cr.paint(); return
        for i in range(0, a.width, 8):
            cr.set_source_rgb((i + t[0] * 4) % 256 / 255, 0.5 + 0.5 * math.sin((i + t[0]) / 30), 0.6)
            cr.rectangle(i, 0, 8, a.height); cr.fill()
    area.connect("draw", draw)
    if mode == "anim":
        def tick():
            t[0] += 1; area.queue_draw(); return True
        GLib.timeout_add(33, tick)
    win.connect("destroy", Gtk.main_quit); win.show_all()
GLib.timeout_add_seconds(int(sys.argv[2]) if len(sys.argv) > 2 else 120, Gtk.main_quit)
Gtk.main()
