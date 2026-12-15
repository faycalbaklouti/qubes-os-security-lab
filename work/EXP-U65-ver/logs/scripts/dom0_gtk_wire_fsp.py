import json
import os
import subprocess
import sys
import time


def get_kwin_env():
    pid = subprocess.check_output(["pgrep", "-u", "user", "-x", "kwin_x11"], text=True).strip().splitlines()[0]
    raw = open(f"/proc/{pid}/environ", "rb").read().split(b"\0")
    env = {}
    for item in raw:
        if b"=" in item:
            k, v = item.split(b"=", 1)
            env[k.decode("utf-8", "replace")] = v.decode("utf-8", "replace")
    return env


KWIN_ENV = get_kwin_env()
os.environ["DISPLAY"] = KWIN_ENV.get("DISPLAY", ":0")
if "XAUTHORITY" in KWIN_ENV:
    os.environ["XAUTHORITY"] = KWIN_ENV["XAUTHORITY"]

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GdkX11", "3.0")
from gi.repository import Gtk, Gdk, GdkX11
from Xlib import X, XK, Xatom, display
from Xlib.error import XError
from Xlib.ext import xtest
from Xlib.protocol import event as xevent


def run_child_probe():
    disp = Gdk.Display.get_default()

    def pump(sec):
        t0 = time.monotonic()
        while time.monotonic() - t0 < sec:
            while Gtk.events_pending():
                Gtk.main_iteration()
            time.sleep(0.01)

    closed = {"w1": False}

    w1 = Gtk.Window(title="GTK Wire Probe 1")
    w1.set_default_size(240, 110)
    w1.move(500, 320)
    w1.set_keep_above(True)
    btn = Gtk.Button(label="Cancel")
    btn.connect("clicked", lambda _b: w1.close())

    def on_key(_w, ev):
        if ev.keyval == Gdk.KEY_Escape:
            w1.close()
            return True
        return False

    def on_del(_w, _ev):
        closed["w1"] = True
        return False

    w1.connect("key-press-event", on_key)
    w1.connect("delete-event", on_del)
    w1.add(btn)
    w1.show_all()
    pump(0.45)

    xid1 = w1.get_window().get_xid()
    ut0 = int(GdkX11.X11Display.get_user_time(disp))
    print(json.dumps({"stage": "w1_shown", "xid": xid1, "gdk_user_time": ut0}), flush=True)

    t_wait = time.monotonic()
    while not closed["w1"] and time.monotonic() - t_wait < 8.0:
        while Gtk.events_pending():
            Gtk.main_iteration()
        time.sleep(0.01)

    pump(0.2)
    ut1 = int(GdkX11.X11Display.get_user_time(disp))
    print(json.dumps({"stage": "w1_closed", "gdk_user_time": ut1}), flush=True)

    sys.stdin.readline()

    w2 = Gtk.Window(title="GTK Wire Probe 2")
    w2.set_default_size(240, 110)
    w2.move(500, 320)
    w2.set_keep_above(True)
    w2.show_all()
    pump(0.45)
    xid2 = w2.get_window().get_xid()
    ut2 = int(GdkX11.X11Display.get_user_time(disp))
    print(json.dumps({"stage": "w2_shown", "xid": xid2, "gdk_user_time": ut2}), flush=True)

    sys.stdin.readline()
    w2.close()
    pump(0.15)


def get_cardinal(dpy, win, name):
    try:
        p = win.get_full_property(dpy.intern_atom(name), Xatom.CARDINAL)
        if p and len(p.value) > 0:
            return int(p.value[0])
    except XError:
        pass
    return None


def get_wm_state(dpy, win):
    out = []
    try:
        p = win.get_full_property(dpy.intern_atom("_NET_WM_STATE"), Xatom.ATOM)
        if p and p.value:
            for a in p.value:
                out.append(dpy.get_atom_name(a))
    except XError:
        pass
    return out


def get_active_win(dpy):
    root = dpy.screen().root
    p = root.get_full_property(dpy.intern_atom("_NET_ACTIVE_WINDOW"), Xatom.WINDOW)
    return int(p.value[0]) if p and len(p.value) > 0 else 0


def abs_geom(dpy, win):
    root = dpy.screen().root
    g = win.get_geometry()
    tr = root.translate_coords(win, 0, 0)
    return {"x": tr.x, "y": tr.y, "w": g.width, "h": g.height}


def set_kwin_fsp(level):
    dbus_addr = KWIN_ENV.get("DBUS_SESSION_BUS_ADDRESS", "unix:path=/run/user/1000/bus")
    if level is None:
        cmd = f"DBUS_SESSION_BUS_ADDRESS={dbus_addr} kwriteconfig6 --file kwinrc --group Windows --key FocusStealingPreventionLevel --delete"
    else:
        cmd = f"DBUS_SESSION_BUS_ADDRESS={dbus_addr} kwriteconfig6 --file kwinrc --group Windows --key FocusStealingPreventionLevel {int(level)}"
    subprocess.run(["su", "-", "user", "-c", cmd], check=True)
    reconf = (
        f"DBUS_SESSION_BUS_ADDRESS={dbus_addr} qdbus-qt6 org.kde.KWin /KWin reconfigure 2>/dev/null || "
        f"DBUS_SESSION_BUS_ADDRESS={dbus_addr} qdbus org.kde.KWin /KWin reconfigure"
    )
    subprocess.run(["su", "-", "user", "-c", reconf], check=True)
    time.sleep(0.45)


def click_at(dpy, x, y):
    root = dpy.screen().root
    root.warp_pointer(int(x), int(y))
    dpy.sync()
    time.sleep(0.02)
    xtest.fake_input(dpy, X.ButtonPress, 1)
    dpy.sync()
    time.sleep(0.02)
    xtest.fake_input(dpy, X.ButtonRelease, 1)
    dpy.sync()


def tap_key(dpy, name):
    kc = dpy.keysym_to_keycode(XK.string_to_keysym(name))
    xtest.fake_input(dpy, X.KeyPress, kc)
    dpy.sync()
    time.sleep(0.02)
    xtest.fake_input(dpy, X.KeyRelease, kc)
    dpy.sync()


def top_frame_of(dpy, win):
    root = dpy.screen().root
    cur = win
    while True:
        q = cur.query_tree()
        if q.parent.id == root.id or q.parent.id == 0:
            return cur
        cur = q.parent


def run_parent():
    dpy = display.Display(os.environ["DISPLAY"])
    root = dpy.screen().root
    anchor = root.create_window(40, 60, 220, 120, 0, dpy.screen().root_depth, X.InputOutput, X.CopyFromParent)
    anchor.change_property(dpy.intern_atom("_NET_WM_NAME"), dpy.intern_atom("UTF8_STRING"), 8, b"Anchor Window")
    anchor.map()
    dpy.sync()
    time.sleep(0.4)

    results = []
    for fsp in (1, 2, 3):
        set_kwin_fsp(fsp)
        for dismiss in ("escape_key", "cancel_button_click", "kwin_frame_close_x", "escape_then_anchor_click"):
            ag = abs_geom(dpy, anchor)
            click_at(dpy, ag["x"] + 60, ag["y"] + 60)
            time.sleep(0.08)
            tap_key(dpy, "a")
            time.sleep(0.2)

            p = subprocess.Popen(
                [sys.executable, __file__, "--child"],
                stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
            )
            m1 = json.loads(p.stdout.readline())
            w1 = dpy.create_resource_object("window", m1["xid"])
            w1_ut = get_cardinal(dpy, w1, "_NET_WM_USER_TIME")
            w1_state = get_wm_state(dpy, w1)
            w1_focused = (get_active_win(dpy) == w1.id)

            wg = abs_geom(dpy, w1)
            fg = abs_geom(dpy, top_frame_of(dpy, w1))

            if dismiss == "escape_key" or dismiss == "escape_then_anchor_click":
                if not w1_focused:
                    click_at(dpy, wg["x"] + wg["w"] // 2, wg["y"] + 20)
                    time.sleep(0.12)
                tap_key(dpy, "Escape")
            elif dismiss == "cancel_button_click":
                click_at(dpy, wg["x"] + wg["w"] // 2, wg["y"] + wg["h"] // 2)
            elif dismiss == "kwin_frame_close_x":
                click_at(dpy, fg["x"] + fg["w"] - 14, fg["y"] + 14)

            m_closed = json.loads(p.stdout.readline())

            if dismiss == "escape_then_anchor_click":
                time.sleep(0.15)
                click_at(dpy, ag["x"] + 60, ag["y"] + 60)
                time.sleep(0.08)
                tap_key(dpy, "a")
                time.sleep(0.15)

            p.stdin.write("open_w2\n")
            p.stdin.flush()
            m2 = json.loads(p.stdout.readline())
            w2 = dpy.create_resource_object("window", m2["xid"])
            w2_ut = get_cardinal(dpy, w2, "_NET_WM_USER_TIME")
            w2_state = get_wm_state(dpy, w2)
            w2_focused = (get_active_win(dpy) == w2.id)
            anchor_ut = get_cardinal(dpy, anchor, "_NET_WM_USER_TIME")

            p.stdin.write("quit\n")
            p.stdin.flush()
            p.wait(timeout=8)

            results.append({
                "fsp_level": fsp,
                "dismiss_method": dismiss,
                "anchor_x11_user_time": anchor_ut,
                "w1_gdk_user_time": m1["gdk_user_time"],
                "w1_x11_user_time": w1_ut,
                "w1_wm_state": w1_state,
                "w1_focused": w1_focused,
                "gdk_user_time_after_w1_close": m_closed["gdk_user_time"],
                "w2_x11_user_time": w2_ut,
                "w2_wm_state": w2_state,
                "w2_focused": w2_focused,
            })

    set_kwin_fsp(None)
    anchor.destroy()
    dpy.sync()
    dpy.close()
    out_path = "/root/completion-20261212/EXP-U65-ver/diagnostics/gtk_wire_fsp.json"
    with open(out_path, "w") as f:
        json.dump(results, f, indent=2)
    print(json.dumps(results, indent=2))


if __name__ == "__main__":
    if "--child" in sys.argv:
        run_child_probe()
    else:
        run_parent()
