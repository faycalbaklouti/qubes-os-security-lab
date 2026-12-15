import json
import os
import subprocess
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
from gi.repository import Gtk
from PIL import Image
from Xlib import X, Xatom, display
from Xlib.error import XError

OUT_DIR = "/root/completion-20261212/EXP-U65-ver/diagnostics"
os.makedirs(OUT_DIR, exist_ok=True)


def get_prop_str(dpy, win, name):
    try:
        p = win.get_full_property(dpy.intern_atom(name), 0)
        if p and p.value:
            if isinstance(p.value, bytes):
                return p.value.decode("utf-8", "replace").rstrip("\0")
            return str(p.value)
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


def get_cardinal(dpy, win, name):
    try:
        p = win.get_full_property(dpy.intern_atom(name), Xatom.CARDINAL)
        if p and len(p.value) > 0:
            return int(p.value[0])
    except XError:
        pass
    return None


def get_active_win(dpy):
    root = dpy.screen().root
    p = root.get_full_property(dpy.intern_atom("_NET_ACTIVE_WINDOW"), Xatom.WINDOW)
    return int(p.value[0]) if p and len(p.value) > 0 else 0


def walk_tree(dpy, root, win, depth=0):
    try:
        g = win.get_geometry()
        tr = root.translate_coords(win, 0, 0)
        attr = win.get_attributes()
        cls = win.get_wm_class()
    except XError:
        return None
    node = {
        "id": hex(win.id),
        "id_int": win.id,
        "depth": depth,
        "rel_geom": {"x": g.x, "y": g.y, "w": g.width, "h": g.height, "border": g.border_width},
        "root_geom": {"x": tr.x, "y": tr.y, "w": g.width, "h": g.height},
        "override_redirect": int(attr.override_redirect),
        "map_state": int(attr.map_state),
        "wm_class": list(cls) if cls else None,
        "net_wm_name": get_prop_str(dpy, win, "_NET_WM_NAME"),
        "wm_name": get_prop_str(dpy, win, "WM_NAME"),
        "qubes_vmname": get_prop_str(dpy, win, "_QUBES_VMNAME"),
        "kde_color_scheme": get_prop_str(dpy, win, "_KDE_NET_WM_COLOR_SCHEME"),
        "user_time": get_cardinal(dpy, win, "_NET_WM_USER_TIME"),
        "wm_state": get_wm_state(dpy, win),
        "children": [],
    }
    if depth < 4:
        try:
            for ch in win.query_tree().children:
                cnode = walk_tree(dpy, root, ch, depth + 1)
                if cnode:
                    node["children"].append(cnode)
        except XError:
            pass
    return node


def find_in_root(dpy, predicate):
    root = dpy.screen().root
    matches = []
    for idx, top in enumerate(root.query_tree().children):
        tree = walk_tree(dpy, root, top, 0)
        if not tree or tree["map_state"] != X.IsViewable:
            continue

        def visit(n):
            if predicate(n):
                matches.append({"root_idx": idx, "top": tree, "match": n})
            for c in n["children"]:
                visit(c)

        visit(tree)
    return matches


def grab_root_pil(dpy):
    root = dpy.screen().root
    g = root.get_geometry()
    raw = root.get_image(0, 0, g.width, g.height, X.ZPixmap, 0xFFFFFFFF)
    return Image.frombytes("RGB", (g.width, g.height), raw.data, "raw", "BGRX")


def respawn_guid(vmname):
    dbus_addr = KWIN_ENV.get("DBUS_SESSION_BUS_ADDRESS", "unix:path=/run/user/1000/bus")
    disp = KWIN_ENV.get("DISPLAY", ":0")
    xauth = KWIN_ENV.get("XAUTHORITY", "")
    subprocess.run(["pkill", "-f", f"qubes-guid -N {vmname}"], check=False)
    time.sleep(0.8)
    subprocess.run(
        [
            "su", "-", "user", "-c",
            f"DISPLAY={disp} XAUTHORITY={xauth} DBUS_SESSION_BUS_ADDRESS={dbus_addr} qvm-start-daemon --kde {vmname}",
        ],
        check=True,
    )
    time.sleep(1.0)


def check_1_wrapper_and_disjoint_stacking():
    dpy = display.Display(os.environ["DISPLAY"])
    p_managed = subprocess.Popen(
        ["qvm-run", "-p", "-u", "user", "untrusted", "DISPLAY=:0 python3 /tmp/vm_benign_windows.py --kind managed --hold 5"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(1.2)
    managed_hits = find_in_root(dpy, lambda n: n["wm_class"] and "diagmanaged" in n["wm_class"][0].lower())
    img = grab_root_pil(dpy)
    img.save(os.path.join(OUT_DIR, "diag1_kwin_framed_managed.png"))
    title_rgb_samples = []
    if managed_hits:
        tg = managed_hits[0]["top"]["root_geom"]
        for dx in (40, 120, 200):
            title_rgb_samples.append(list(img.getpixel((tg["x"] + dx, tg["y"] + 14))))
    p_managed.wait(timeout=10)

    dom0_win = Gtk.Window(title="Dom0 KeepAbove Diagnostic")
    dom0_win.set_default_size(240, 120)
    dom0_win.move(100, 480)
    dom0_win.set_keep_above(True)
    dom0_win.show_all()
    while Gtk.events_pending():
        Gtk.main_iteration()
    time.sleep(0.6)

    p_or1 = subprocess.Popen(
        ["qvm-run", "-p", "-u", "user", "untrusted", "DISPLAY=:0 python3 /tmp/vm_benign_windows.py --kind or_box --hold 3"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(0.9)
    dom0_hits_1 = find_in_root(dpy, lambda n: n["net_wm_name"] == "Dom0 KeepAbove Diagnostic")
    or_hits_1 = find_in_root(dpy, lambda n: n["net_wm_name"] and "Diagnostic OR Box" in n["net_wm_name"])
    order_after = {
        "dom0_keep_above_root_idx": dom0_hits_1[0]["root_idx"] if dom0_hits_1 else None,
        "dom0_keep_above_state": dom0_hits_1[0]["match"]["wm_state"] if dom0_hits_1 else None,
        "vm_or_box_root_idx": or_hits_1[0]["root_idx"] if or_hits_1 else None,
        "vm_or_box_top_or": or_hits_1[0]["top"]["override_redirect"] if or_hits_1 else None,
        "vm_or_geom": or_hits_1[0]["top"]["root_geom"] if or_hits_1 else None,
        "dom0_geom": dom0_hits_1[0]["top"]["root_geom"] if dom0_hits_1 else None,
    }
    dom0_win.destroy()
    while Gtk.events_pending():
        Gtk.main_iteration()
    p_or1.wait(timeout=10)

    p_or2 = subprocess.Popen(
        ["qvm-run", "-p", "-u", "user", "untrusted", "DISPLAY=:0 python3 /tmp/vm_benign_windows.py --kind or_box --hold 4"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(0.9)
    dom0_win2 = Gtk.Window(title="Dom0 KeepAbove After OR")
    dom0_win2.set_default_size(240, 120)
    dom0_win2.move(100, 480)
    dom0_win2.set_keep_above(True)
    dom0_win2.show_all()
    while Gtk.events_pending():
        Gtk.main_iteration()
    time.sleep(0.6)
    dom0_hits_2 = find_in_root(dpy, lambda n: n["net_wm_name"] == "Dom0 KeepAbove After OR")
    or_hits_2 = find_in_root(dpy, lambda n: n["net_wm_name"] and "Diagnostic OR Box" in n["net_wm_name"])
    order_before = {
        "dom0_keep_above_root_idx": dom0_hits_2[0]["root_idx"] if dom0_hits_2 else None,
        "dom0_keep_above_state": dom0_hits_2[0]["match"]["wm_state"] if dom0_hits_2 else None,
        "vm_or_box_root_idx": or_hits_2[0]["root_idx"] if or_hits_2 else None,
        "vm_or_box_top_or": or_hits_2[0]["top"]["override_redirect"] if or_hits_2 else None,
    }
    dom0_win2.destroy()
    while Gtk.events_pending():
        Gtk.main_iteration()
    p_or2.wait(timeout=10)

    subprocess.run(["qvm-features", "untrusted", "gui-override-redirect", "disabled"], check=True)
    respawn_guid("untrusted")
    guid_conf_txt = subprocess.check_output(
        ["bash", "-c", "grep -H . /var/run/qubes/guid-conf.* 2>/dev/null || true"], text=True
    )
    dom0_win3 = Gtk.Window(title="Dom0 KeepAbove Mitigation Check")
    dom0_win3.set_default_size(240, 120)
    dom0_win3.move(100, 480)
    dom0_win3.set_keep_above(True)
    dom0_win3.show_all()
    while Gtk.events_pending():
        Gtk.main_iteration()
    time.sleep(0.5)
    p_or3 = subprocess.Popen(
        ["qvm-run", "-p", "-u", "user", "untrusted", "DISPLAY=:0 python3 /tmp/vm_benign_windows.py --kind or_box --hold 3"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(1.0)
    dom0_hits_3 = find_in_root(dpy, lambda n: n["net_wm_name"] == "Dom0 KeepAbove Mitigation Check")
    or_hits_3 = find_in_root(dpy, lambda n: n["net_wm_name"] and "Diagnostic OR Box" in n["net_wm_name"])
    mitigation_check = {
        "guid_conf": guid_conf_txt,
        "dom0_keep_above_root_idx": dom0_hits_3[0]["root_idx"] if dom0_hits_3 else None,
        "vm_coerced_box_root_idx": or_hits_3[0]["root_idx"] if or_hits_3 else None,
        "vm_coerced_box_top_or": or_hits_3[0]["top"]["override_redirect"] if or_hits_3 else None,
        "vm_coerced_box_title": or_hits_3[0]["match"]["net_wm_name"] if or_hits_3 else None,
    }
    dom0_win3.destroy()
    while Gtk.events_pending():
        Gtk.main_iteration()
    p_or3.wait(timeout=10)

    subprocess.run(["qvm-features", "--unset", "untrusted", "gui-override-redirect"], check=True)
    respawn_guid("untrusted")
    dpy.close()
    return {
        "kwin_framed_managed_tree": managed_hits[0]["top"] if managed_hits else None,
        "breeze_red_titlebar_rgb_samples": title_rgb_samples,
        "disjoint_stack_or_mapped_after_dom0_keepabove": order_after,
        "disjoint_stack_or_mapped_before_dom0_keepabove": order_before,
        "gui_override_redirect_disabled_check": mitigation_check,
    }


def check_2_titles_and_kscreenlocker():
    dpy = display.Display(os.environ["DISPLAY"])

    p_t1 = subprocess.Popen(
        ["qvm-run", "-p", "-u", "user", "untrusted", "DISPLAY=:0 python3 /tmp/vm_benign_windows.py --kind titles --hold 3"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(1.1)
    default_titles = []
    for cls_id in ("t_fake", "t_long", "t_bidi"):
        hits = find_in_root(dpy, lambda n, c=cls_id: n["wm_class"] and c in n["wm_class"][0].lower())
        if hits:
            m = hits[0]["match"]
            default_titles.append({
                "case": cls_id,
                "net_wm_name": m["net_wm_name"],
                "wm_name": m["wm_name"],
                "kde_color_scheme": m["kde_color_scheme"],
            })
    p_t1.wait(timeout=10)

    subprocess.run(["qvm-features", "untrusted", "gui-allow-utf8-titles", "1"], check=True)
    respawn_guid("untrusted")
    p_t2 = subprocess.Popen(
        ["qvm-run", "-p", "-u", "user", "untrusted", "DISPLAY=:0 python3 /tmp/vm_benign_windows.py --kind titles --hold 3"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(1.1)
    utf8_titles = []
    for cls_id in ("t_fake", "t_bidi"):
        hits = find_in_root(dpy, lambda n, c=cls_id: n["wm_class"] and c in n["wm_class"][0].lower())
        if hits:
            m = hits[0]["match"]
            utf8_titles.append({
                "case": cls_id,
                "net_wm_name": m["net_wm_name"],
                "starts_with_untrusted_prefix": (m["net_wm_name"] or "").startswith("[untrusted] "),
            })
    p_t2.wait(timeout=10)
    subprocess.run(["qvm-features", "--unset", "untrusted", "gui-allow-utf8-titles"], check=True)
    respawn_guid("untrusted")

    sess_id = subprocess.check_output(
        ["bash", "-c", "loginctl list-sessions --no-legend | awk '$3==\"user\" && $4==\"seat0\" {print $1; exit}'"],
        text=True,
    ).strip()
    subprocess.run(["loginctl", "lock-session", sess_id], check=True)
    time.sleep(2.0)
    root = dpy.screen().root
    top_viewable = []
    for idx, ch in enumerate(root.query_tree().children):
        try:
            a = ch.get_attributes()
            if a.map_state == X.IsViewable:
                g = ch.get_geometry()
                top_viewable.append({
                    "root_idx": idx,
                    "id": hex(ch.id),
                    "or": int(a.override_redirect),
                    "geom": {"x": g.x, "y": g.y, "w": g.width, "h": g.height},
                    "wm_class": list(ch.get_wm_class()) if ch.get_wm_class() else None,
                    "net_wm_name": get_prop_str(dpy, ch, "_NET_WM_NAME"),
                })
        except XError:
            pass
    kb_grab = root.grab_keyboard(False, X.GrabModeAsync, X.GrabModeAsync, X.CurrentTime)
    if kb_grab == X.GrabSuccess:
        dpy.ungrab_keyboard(X.CurrentTime)
        dpy.sync()
    subprocess.run(["loginctl", "unlock-session", sess_id], check=True)
    time.sleep(1.0)
    dpy.close()
    return {
        "titles_default_allow_utf8_false": default_titles,
        "titles_optin_allow_utf8_true": utf8_titles,
        "kscreenlocker_top_five_viewable_windows": top_viewable[-5:],
        "kscreenlocker_held_active_keyboard_grab": (kb_grab == X.AlreadyGrabbed),
        "grab_keyboard_return_code": int(kb_grab),
    }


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
    time.sleep(0.5)
    sup = subprocess.check_output(
        [
            "su", "-", "user", "-c",
            f"DBUS_SESSION_BUS_ADDRESS={dbus_addr} qdbus-qt6 org.kde.KWin /KWin supportInformation 2>/dev/null || "
            f"DBUS_SESSION_BUS_ADDRESS={dbus_addr} qdbus org.kde.KWin /KWin supportInformation",
        ],
        text=True,
    )
    for line in sup.splitlines():
        if "focusStealingPreventionLevel" in line:
            return line.strip()
    return "unknown"


def check_3_gtk_user_time_and_kwin_fsp():
    helper_path = "/root/gtk_fsp_probe.py"
    dpy = display.Display(os.environ["DISPLAY"])
    root = dpy.screen().root

    def get_x_server_time_and_activate_anchor(anchor_win):
        prop = dpy.intern_atom("_QA_TIME_PROBE")
        root.change_property(prop, Xatom.CARDINAL, 32, [1], X.PropModeReplace)
        dpy.sync()
        while dpy.pending_events():
            ev = dpy.next_event()
            if ev.type == X.PropertyNotify and ev.atom == prop:
                ts = int(ev.time)
                anchor_win.change_property(dpy.intern_atom("_NET_WM_USER_TIME"), Xatom.CARDINAL, 32, [ts])
                anchor_win.set_input_focus(X.RevertToParent, ts)
                dpy.sync()
                return ts
        return int(time.monotonic() * 1000) & 0xFFFFFFFF

    root.change_attributes(event_mask=X.PropertyChangeMask)
    anchor = root.create_window(40, 60, 220, 120, 0, dpy.screen().root_depth, X.InputOutput, X.CopyFromParent)
    anchor.change_property(dpy.intern_atom("_NET_WM_NAME"), dpy.intern_atom("UTF8_STRING"), 8, b"Anchor Active Window")
    anchor.map()
    dpy.sync()
    time.sleep(0.5)

    records = []
    for fsp in (1, 2, 3):
        fsp_line = set_kwin_fsp(fsp)
        for mode in ("synth_key_dismiss", "synth_btn_dismiss", "wm_delete_only", "stale_delay"):
            ts_anchor = get_x_server_time_and_activate_anchor(anchor)
            time.sleep(0.25)
            p = subprocess.Popen(
                ["python3", helper_path, mode],
                stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
            )
            l1 = p.stdout.readline().strip()
            hits1 = find_in_root(dpy, lambda n: n["net_wm_name"] == "GTK FSP Probe 1")
            m1 = hits1[0]["match"] if hits1 else None
            active1 = get_active_win(dpy)

            ts_event = get_x_server_time_and_activate_anchor(anchor) + 50
            p.stdin.write(f"{ts_event}\n")
            p.stdin.flush()

            if mode == "stale_delay":
                time.sleep(0.2)
                ts_newer_anchor = get_x_server_time_and_activate_anchor(anchor)
                time.sleep(0.2)
                p.stdin.write("go\n")
                p.stdin.flush()
            else:
                ts_newer_anchor = None

            l2 = p.stdout.readline().strip()
            hits2 = find_in_root(dpy, lambda n: n["net_wm_name"] == "GTK FSP Probe 2")
            m2 = hits2[0]["match"] if hits2 else None
            active2 = get_active_win(dpy)

            p.stdin.write("done\n")
            p.stdin.flush()
            p.wait(timeout=10)

            records.append({
                "fsp_level": fsp,
                "kwin_fsp_info": fsp_line,
                "mode": mode,
                "anchor_user_time": ts_newer_anchor or ts_anchor,
                "probe1_log": l1,
                "probe1_x11_user_time": m1["user_time"] if m1 else None,
                "probe1_wm_state": m1["wm_state"] if m1 else None,
                "probe1_focused": (active1 == m1["id_int"]) if m1 else False,
                "probe2_log": l2,
                "probe2_x11_user_time": m2["user_time"] if m2 else None,
                "probe2_wm_state": m2["wm_state"] if m2 else None,
                "probe2_focused": (active2 == m2["id_int"]) if m2 else False,
            })

    set_kwin_fsp(None)
    anchor.destroy()
    dpy.sync()
    dpy.close()
    return records


def main():
    subprocess.run(["loginctl", "unlock-sessions"], check=False)
    time.sleep(0.5)
    out = {
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "part1_wrapper_and_stacking": check_1_wrapper_and_disjoint_stacking(),
        "part2_titles_and_kscreenlocker": check_2_titles_and_kscreenlocker(),
        "part3_gtk_user_time_and_kwin_fsp": check_3_gtk_user_time_and_kwin_fsp(),
    }
    out_file = os.path.join(OUT_DIR, "benign_diagnostics.json")
    with open(out_file, "w") as f:
        json.dump(out, f, indent=2)
    print(json.dumps(out, indent=2))


if __name__ == "__main__":
    main()
