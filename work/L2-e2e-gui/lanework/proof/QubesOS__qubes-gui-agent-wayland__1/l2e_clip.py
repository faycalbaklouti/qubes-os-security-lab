#!/usr/bin/python3
"""Clipboard helper for throwaway test qubes (GTK3).
  l2e_clip.py src W H   : own the X CLIPBOARD with a WxH RGB image, show window "L2E-SRC"
  l2e_clip.py dst       : show window "L2E-DST"; every second print what the X CLIPBOARD holds
                          (text, or image size + sha256) and show it in the window
"""
import hashlib, sys
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, Gdk, GdkPixbuf, GLib

mode = sys.argv[1]
win = Gtk.Window(title="L2E-SRC" if mode.startswith("src") else "L2E-DST")
win.set_default_size(460, 340)
box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
label = Gtk.Label(label="")
label.set_line_wrap(True)
img = Gtk.Image()
box.pack_start(label, False, False, 6)
box.pack_start(img, True, True, 0)
win.add(box)
win.connect("destroy", Gtk.main_quit)
cb = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)

if mode == "src":
    w, h = int(sys.argv[2]), int(sys.argv[3])
    data = bytearray(w * h * 3)
    # gradient: red grows with x, green with y (fast build)
    rowr = bytes(x * 255 // w for x in range(w))
    for y in range(h):
        g = y * 255 // h
        line = bytearray(w * 3)
        line[0::3] = rowr
        line[1::3] = bytes([g]) * w
        line[2::3] = bytes([160]) * w
        data[y * w * 3:(y + 1) * w * 3] = line
    pb = GdkPixbuf.Pixbuf.new_from_bytes(GLib.Bytes.new(bytes(data)), GdkPixbuf.Colorspace.RGB, False, 8, w, h, w * 3)
    cb.set_image(pb)
    raw = pb.get_pixels()
    label.set_text("L2E source qube: clipboard holds a %dx%d image\nsha256(RGB)=%s" % (w, h, hashlib.sha256(raw).hexdigest()[:16]))
    img.set_from_pixbuf(pb.scale_simple(320, 200, GdkPixbuf.InterpType.BILINEAR))
    print("SRC image %dx%d rgb_sha=%s" % (w, h, hashlib.sha256(raw).hexdigest()[:16]), flush=True)
elif mode == "srcbig":
    n = int(sys.argv[2])
    text = "".join("l2e-wayland-clipboard-line-%06d\n" % i for i in range(n // 34 + 1))[:n]
    cb.set_text(text, -1)
    label.set_text("L2E source qube: clipboard holds %d bytes of text\nsha256=%s" % (len(text.encode()), hashlib.sha256(text.encode()).hexdigest()[:16]))
    print("SRC bigtext %d bytes sha256=%s" % (len(text.encode()), hashlib.sha256(text.encode()).hexdigest()), flush=True)
    def _refocus(*a):
        cb.set_text(text, -1)
        print("SRC bigtext set again on focus-in", flush=True)
        return False
    win.connect("focus-in-event", _refocus)
elif mode == "srct":
    cb.set_text(sys.argv[2], -1)
    label.set_text("L2E source qube: clipboard holds text %r" % sys.argv[2])
    print("SRC text %r" % sys.argv[2], flush=True)
else:
    last = [None]
    def poll():
        targets = cb.wait_for_targets()
        names = [str(t) for t in (targets[1] if targets and targets[0] else [])]
        if any(n.startswith("image/") for n in names):
            pb = cb.wait_for_image()
            if pb is not None:
                s = "IMAGE %dx%d" % (pb.get_width(), pb.get_height())
                if s != last[0]:
                    img.set_from_pixbuf(pb.scale_simple(320, 200, GdkPixbuf.InterpType.BILINEAR))
                desc = s
            else:
                desc = "IMAGE (unreadable)"
        else:
            t = cb.wait_for_text()
            desc = "TEXT %r" % (t[:80] if t else t)
            if desc != last[0]:
                img.clear()
        if desc != last[0]:
            print("DST clipboard now: %s targets=%s" % (desc, ",".join(n for n in names if "/" in n or n in ("UTF8_STRING", "STRING"))[:200]), flush=True)
            label.set_text("L2E destination qube, clipboard now:\n" + desc)
            last[0] = desc
        return True
    GLib.timeout_add(1000, poll)
win.show_all()
GLib.timeout_add_seconds(300, Gtk.main_quit)
Gtk.main()
