#!/usr/bin/env python3
"""Real GTK3 Gtk.StatusIcon tray app inside the guest VM supporting create/show/update/hide/reshow."""
import os
import sys
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import Gtk, GdkPixbuf, GLib

CMD_FILE = "/tmp/tray_cmd"
STATE_FILE = "/tmp/tray_state"


def make_pattern(kind, size=32):
    pb = GdkPixbuf.Pixbuf.new(GdkPixbuf.Colorspace.RGB, False, 8, size, size)
    data = bytearray(size * size * 3)
    for y in range(size):
        for x in range(size):
            # Top-left (0,0) and outer background is pure white (0xFF, 0xFF, 0xFF)
            # so TRAY_BACKGROUND treats (0,0) white as background mask and TRAY_TINT tints nicely.
            fg = False
            if kind == "pattern_a":
                # Bold black '+' cross centered in the icon (away from (0,0))
                if (12 <= x <= 19 and 4 <= y <= 27) or (12 <= y <= 19 and 4 <= x <= 27):
                    fg = True
            elif kind == "pattern_b":
                # Hollow square frame (4..27, thickness 4) + 6x6 center square
                in_outer = 4 <= x <= 27 and 4 <= y <= 27
                in_inner = 8 <= x <= 23 and 8 <= y <= 23
                in_dot = 13 <= x <= 18 and 13 <= y <= 18
                if (in_outer and not in_inner) or in_dot:
                    fg = True
            elif kind == "pattern_c":
                # Three bold horizontal bars
                if 4 <= x <= 27 and ((5 <= y <= 9) or (14 <= y <= 17) or (22 <= y <= 26)):
                    fg = True
            off = (y * size + x) * 3
            if fg:
                # Vivid dark navy/black foreground so luminance contrast is crisp in both tint & bg modes
                data[off : off + 3] = b"\x10\x20\x30"
            else:
                data[off : off + 3] = b"\xff\xff\xff"
    return GdkPixbuf.Pixbuf.new_from_bytes(
        GLib.Bytes.new(bytes(data)),
        GdkPixbuf.Colorspace.RGB,
        False,
        8,
        size,
        size,
        size * 3,
    )


def write_state(msg):
    tmp = STATE_FILE + ".tmp"
    with open(tmp, "w") as f:
        f.write(msg + "\n")
    os.replace(tmp, STATE_FILE)


def main():
    for p in (CMD_FILE, STATE_FILE):
        try:
            os.unlink(p)
        except FileNotFoundError:
            pass

    icon = Gtk.StatusIcon()
    icon.set_title("e2e-gtk-statusicon")
    icon.set_tooltip_text("E2E Tray Verification Icon")
    icon.set_from_pixbuf(make_pattern("pattern_a"))
    icon.set_visible(True)
    last_seq = ""

    def report_initial():
        write_state(f"READY pattern_a embedded={icon.is_embedded()} visible={icon.get_visible()} size={icon.get_size()}")
        return False

    GLib.timeout_add(600, report_initial)

    def poll_cmd():
        nonlocal last_seq
        if not os.path.exists(CMD_FILE):
            return True
        try:
            raw = open(CMD_FILE).read().strip()
        except OSError:
            return True
        if not raw or raw == last_seq:
            return True
        last_seq = raw
        parts = raw.split()
        seq = parts[0]
        cmd = parts[1] if len(parts) > 1 else ""
        if cmd == "update_b":
            icon.set_from_pixbuf(make_pattern("pattern_b"))
            GLib.timeout_add(300, lambda: (write_state(f"ACK {seq} update_b embedded={icon.is_embedded()} visible={icon.get_visible()}"), False)[1])
        elif cmd == "hide":
            icon.set_visible(False)
            GLib.timeout_add(300, lambda: (write_state(f"ACK {seq} hide embedded={icon.is_embedded()} visible={icon.get_visible()}"), False)[1])
        elif cmd == "reshow_c":
            icon.set_from_pixbuf(make_pattern("pattern_c"))
            icon.set_visible(True)
            GLib.timeout_add(500, lambda: (write_state(f"ACK {seq} reshow_c embedded={icon.is_embedded()} visible={icon.get_visible()}"), False)[1])
        elif cmd == "status":
            write_state(f"ACK {seq} status embedded={icon.is_embedded()} visible={icon.get_visible()} size={icon.get_size()}")
        elif cmd == "quit":
            write_state(f"ACK {seq} quit")
            Gtk.main_quit()
            return False
        return True

    GLib.timeout_add(100, poll_cmd)
    Gtk.main()


if __name__ == "__main__":
    main()
