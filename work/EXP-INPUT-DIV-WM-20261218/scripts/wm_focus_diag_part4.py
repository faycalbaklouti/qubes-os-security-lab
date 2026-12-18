#!/usr/bin/env python3
import json
import pathlib
import subprocess
import sys
import time

sys.path.insert(0, "/root/e2e/EXP-INPUT-DIV-WM-20261218")
from wm_focus_diag import (
    XInspector, GuestProbe, run_user, spawn_user_bg, kill_proc,
    xdo, wait_for, focus_belongs_to,
)

ATT = "e2e-wmdiv-att"


def find_visible_popup_menus(xi):
    xi.sync()
    out = []
    _, ch = xi.query_children(xi.root)
    for w in ch:
        if xi.get_str(w, "_QUBES_VMNAME") is not None:
            continue
        a = xi.get_attrs(w)
        if a and a["map_state"] == 2 and a["override_redirect"] == 1 and a["depth"] > 0 and a["width"] >= 40 and a["height"] >= 40:
            out.append((w, a))
    return out


def find_appmenu_win(xi):
    xi.sync()
    for w in xi.all_windows_dfs(max_depth=3):
        if xi.get_str(w, "_QUBES_VMNAME") is not None:
            continue
        wt = xi.get_atoms(w, "_NET_WM_WINDOW_TYPE")
        if "_NET_WM_WINDOW_TYPE_DESKTOP" in wt or "_NET_WM_WINDOW_TYPE_DOCK" in wt:
            continue
        a = xi.get_attrs(w)
        st = xi.get_atoms(w, "_NET_WM_STATE")
        if a and a["map_state"] == 2 and "_NET_WM_STATE_SKIP_TASKBAR" in st and a["width"] >= 300 and a["height"] >= 300:
            return w
    return 0


def main():
    xi = XInspector()
    saver_before = run_user("timeout 5 xfce4-screensaver-command --query").stdout.strip()
    report = {"appmenu": {}, "qui_devices_menu": {}}
    att = None
    spawned = []
    try:
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        run_user("timeout 5 xfce4-screensaver-command --deactivate; timeout 5 xset dpms force on; timeout 5 xset s reset")
        time.sleep(0.4)

        att = GuestProbe(ATT)

        am_script = pathlib.Path("/var/tmp/wmdiv_appmenu_test.py")
        am_script.write_text(
            "import sys, qubesadmin.app\n"
            "qubesadmin.app.QubesBase.local_name = property(lambda self: 'dom0')\n"
            "from gi.repository import Gio\n"
            "from qubes_menu import appmenu\n"
            "orig_cls = appmenu.AppMenu\n"
            "class DiagAppMenu(orig_cls):\n"
            "    def __init__(self, qapp, disp):\n"
            "        super().__init__(qapp, disp)\n"
            "        self.set_application_id('org.qubesos.appmenu.diag99')\n"
            "        self.set_flags(Gio.ApplicationFlags.NON_UNIQUE | Gio.ApplicationFlags.HANDLES_COMMAND_LINE)\n"
            "appmenu.AppMenu = DiagAppMenu\n"
            "sys.exit(appmenu.main())\n"
        )
        am_script.chmod(0o644)

        am_trials = []
        am_or = {}
        for i in range(1, 4):
            err_log = pathlib.Path(f"/var/tmp/wmdiv_am_{i}.err")
            err_f = open(err_log, "w")
            p = subprocess.Popen(
                ["runuser", "-u", "user", "--", "env",
                 "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
                 "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus",
                 "XDG_RUNTIME_DIR=/run/user/1000",
                 "python3", str(am_script)],
                stdout=err_f, stderr=err_f, start_new_session=True,
            )
            spawned.append(p)
            am_w = wait_for(lambda: find_appmenu_win(xi), timeout=10.0)
            if am_w:
                time.sleep(0.3)
                desc = xi.describe_win(am_w)
                if i == 1:
                    cr_o = att.cmd("create am_or1 normal 10 40 360 360 1")
                    att.cmd("map am_or1")
                    lw_o = wait_for(lambda: xi.find_vm_window(ATT, int(cr_o["winid"], 16)))
                    time.sleep(0.22)
                    idx_o, _, _ = xi.root_stack_index(lw_o)
                    idx_m, _, _ = xi.root_stack_index(am_w)
                    am_or = {
                        "appmenu_desc": desc,
                        "or_above_appmenu": idx_o > idx_m,
                        "or_stack_idx": idx_o,
                        "appmenu_stack_idx": idx_m,
                        "appmenu_kept_focus": focus_belongs_to(xi, am_w),
                        "appmenu_still_viewable": (xi.get_attrs(am_w) or {}).get("map_state") == 2,
                    }
                    att.cmd("destroy am_or1")
                    time.sleep(0.15)
                fw_pre, _ = xi.get_focus()
                cr_n = att.cmd(f"create am_n{i} normal 300 220 280 180 0")
                att.cmd(f"map am_n{i}")
                lw_n = wait_for(lambda: xi.find_vm_window(ATT, int(cr_n["winid"], 16)))
                time.sleep(0.25)
                fw_post, _ = xi.get_focus()
                am_after = xi.get_attrs(am_w)
                am_trials.append({
                    "trial": i,
                    "appmenu_win": hex(am_w),
                    "appmenu_name": desc["name"],
                    "appmenu_class": desc["class"],
                    "appmenu_pre_focus": hex(fw_pre),
                    "att_win": hex(lw_n),
                    "after_focus": hex(fw_post),
                    "focus_stolen": fw_post == lw_n,
                    "appmenu_auto_hid_on_focus_out": (am_after is not None and am_after["map_state"] == 0),
                    "appmenu_map_state_after": am_after["map_state"] if am_after else None,
                })
                att.cmd(f"destroy am_n{i}")
            else:
                am_trials.append({"trial": i, "error": err_log.read_text()[:500]})
            kill_proc(p)
            spawned.remove(p)
            err_f.close()
            err_log.unlink(missing_ok=True)
        am_script.unlink(missing_ok=True)
        report["appmenu"] = {
            "or_overlay": am_or,
            "trials": am_trials,
            "stolen_count": sum(1 for t in am_trials if t.get("focus_stolen")),
            "auto_hid_count": sum(1 for t in am_trials if t.get("appmenu_auto_hid_on_focus_out")),
        }
        print("[APPMENU REAL]", json.dumps(report["appmenu"]), flush=True)

        qui_w = 0
        qui_a = None
        for w in xi.all_windows_dfs(max_depth=14):
            if "qui-devices" in str(xi.get_str(w, "WM_CLASS") or ""):
                a = xi.get_attrs(w)
                if a and a["map_state"] == 2 and 0 <= a["root_x"] < 1024 and 0 <= a["root_y"] < 35 and a["width"] <= 48:
                    qui_w, qui_a = w, a
                    break
        if qui_w:
            qx = qui_a["root_x"] + qui_a["width"] // 2
            qy = qui_a["root_y"] + qui_a["height"] // 2
            pre = {w for w, _ in find_visible_popup_menus(xi)}
            xdo(f"mousemove {qx} {qy} click 1")
            time.sleep(0.45)
            post = [(w, a) for w, a in find_visible_popup_menus(xi) if w not in pre]
            if post:
                mw, ma = post[-1]
                cr_q = att.cmd("create qor1 normal 650 31 350 300 1")
                att.cmd("map qor1")
                lw_q = wait_for(lambda: xi.find_vm_window(ATT, int(cr_q["winid"], 16)))
                time.sleep(0.22)
                idx_q, _, _ = xi.root_stack_index(lw_q)
                idx_m, _, _ = xi.root_stack_index(mw)
                report["qui_devices_menu"] = {
                    "qui_icon_attrs": qui_a,
                    "qui_menu_win": hex(mw),
                    "qui_menu_attrs": ma,
                    "qui_menu_class": xi.get_str(mw, "WM_CLASS"),
                    "qube_or_stack_idx": idx_q,
                    "qui_menu_stack_idx": idx_m,
                    "qube_or_above_qui_menu": idx_q > idx_m,
                }
                att.cmd("destroy qor1")
            else:
                report["qui_devices_menu"] = {"qui_icon_attrs": qui_a, "visible_menu_found": False}
            xdo("key Escape")
            time.sleep(0.15)
        print("[QUI-DEVICES REAL]", json.dumps(report["qui_devices_menu"]), flush=True)

    finally:
        if att:
            att.close()
        for p in spawned:
            kill_proc(p)
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        if "is active" in saver_before:
            run_user("timeout 5 xfce4-screensaver-command --activate >/dev/null 2>&1 || true")

    out_file = pathlib.Path("/root/e2e/EXP-INPUT-DIV-WM-20261218/live_wm_audit_part4.json")
    out_file.write_text(json.dumps(report, indent=2))
    print("[DONE PART 4]", str(out_file), flush=True)


if __name__ == "__main__":
    main()
