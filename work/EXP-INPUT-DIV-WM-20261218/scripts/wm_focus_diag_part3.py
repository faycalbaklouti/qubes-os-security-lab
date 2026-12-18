#!/usr/bin/env python3
import json
import os
import pathlib
import select
import subprocess
import sys
import time

sys.path.insert(0, "/root/e2e/EXP-INPUT-DIV-WM-20261218")
from wm_focus_diag import (
    XInspector, GuestProbe, run_user, spawn_user_bg, kill_proc,
    xdo, xfconf_get, xfconf_set, wait_for, focus_belongs_to, activate_and_focus,
)

ATT = "e2e-wmdiv-att"


def find_tray_windows(xi, match_fn):
    xi.sync()
    found = []
    for w in xi.all_windows_dfs(max_depth=14):
        if match_fn(w):
            attrs = xi.get_attrs(w)
            if attrs and attrs["map_state"] == 2:
                found.append((w, attrs))
    return found


def viewable_top_windows(xi):
    xi.sync()
    out = {}
    _, ch = xi.query_children(xi.root)
    for w in ch:
        attrs = xi.get_attrs(w)
        if attrs and attrs["map_state"] == 2 and attrs["width"] > 1 and attrs["height"] > 1:
            out[w] = attrs
    return out


def run_part3():
    xi = XInspector()
    report = {"tray_focus_trap": {}, "appmenu": {}, "global_config": {}, "qui_devices_overlay": {}}

    saver_before = run_user("timeout 5 xfce4-screensaver-command --query").stdout.strip()
    orig_fsp = xfconf_get("/general/prevent_focus_stealing") or "false"
    orig_focus_new = xfconf_get("/general/focus_new") or "true"

    att = None
    tray_proc = None
    spawned = []

    try:
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        run_user("timeout 5 xfce4-screensaver-command --deactivate; timeout 5 xset dpms force on; timeout 5 xset s reset")
        time.sleep(0.5)

        att = GuestProbe(ATT)
        term_proc = spawn_user_bg(["xfce4-terminal", "--disable-server", "--title=DOM0-DIAG-TERM3", "--geometry=70x18+80+80", "-e", "sleep 300"])
        spawned.append(term_proc)
        dom0_term = wait_for(lambda: xi.find_dom0_window(title_sub="DOM0-DIAG-TERM3"))
        activate_and_focus(xi, dom0_term)

        tray_proc = subprocess.Popen(
            ["qvm-run", "-p", "--no-gui", ATT, "DISPLAY=:0 python3 /home/user/guest_tray_probe.py"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1,
        )
        tray_events = []
        deadline = time.time() + 10.0
        while time.time() < deadline:
            if select.select([tray_proc.stdout], [], [], 0.2)[0]:
                ln = tray_proc.stdout.readline()
                if ln:
                    try:
                        ev = json.loads(ln)
                        tray_events.append(ev)
                        if ev.get("event") == "embedded":
                            break
                    except Exception:
                        pass
        time.sleep(0.8)

        tray_matches = find_tray_windows(
            xi,
            lambda w: xi.get_str(w, "_QUBES_VMNAME") == ATT and (xi.get_attrs(w) or {}).get("width", 999) <= 48,
        )
        tray_dom0_win = 0
        tray_dom0_attrs = None
        for w, a in tray_matches:
            if 0 <= a["root_x"] < 1024 and 0 <= a["root_y"] < 35:
                tray_dom0_win = w
                tray_dom0_attrs = a
                break
        if not tray_dom0_win and tray_matches:
            tray_dom0_win, tray_dom0_attrs = tray_matches[0]

        tray_trials = []
        if tray_dom0_win and tray_dom0_attrs and 0 <= tray_dom0_attrs["root_x"] < 1024 and 0 <= tray_dom0_attrs["root_y"] < 35:
            tx = tray_dom0_attrs["root_x"] + tray_dom0_attrs["width"] // 2
            ty = tray_dom0_attrs["root_y"] + tray_dom0_attrs["height"] // 2
            for idx_t, (fsp_val, fn_val) in enumerate([("false", "true"), ("false", "true"), ("true", "true"), ("true", "true"), ("true", "false")]):
                xfconf_set("/general/prevent_focus_stealing", fsp_val)
                xfconf_set("/general/focus_new", fn_val)
                time.sleep(0.15)
                activate_and_focus(xi, dom0_term)
                while select.select([tray_proc.stdout], [], [], 0.05)[0]:
                    tray_proc.stdout.readline()
                xdo(f"mousemove {tx} {ty} click 1")
                time.sleep(0.25)
                fw_after_click, _ = xi.get_focus()
                na_after_click = xi.get_net_active()
                dom0_state_after = xi.get_atoms(dom0_term, "_NET_WM_STATE")
                xdo("key F12")
                time.sleep(0.25)
                recv_evs = []
                while select.select([tray_proc.stdout], [], [], 0.05)[0]:
                    ln = tray_proc.stdout.readline()
                    if ln:
                        try:
                            recv_evs.append(json.loads(ln))
                        except Exception:
                            pass
                tray_trials.append({
                    "trial": idx_t + 1,
                    "prevent_focus_stealing": fsp_val,
                    "focus_new": fn_val,
                    "click_xy": [tx, ty],
                    "tray_dom0_win": hex(tray_dom0_win),
                    "x_input_focus": hex(fw_after_click),
                    "net_active_window": hex(na_after_click),
                    "dom0_term_win": hex(dom0_term),
                    "dom0_term_still_has_state_focused": "_NET_WM_STATE_FOCUSED" in dom0_state_after,
                    "focus_trapped_on_qube_tray": fw_after_click == tray_dom0_win,
                    "net_active_mismatch": (fw_after_click == tray_dom0_win and na_after_click == dom0_term),
                    "guest_received_key_press_f12": any(e.get("event") == "key_press" for e in recv_evs),
                    "guest_events": recv_evs,
                })
            xfconf_set("/general/prevent_focus_stealing", orig_fsp)
            xfconf_set("/general/focus_new", orig_focus_new)
            time.sleep(0.15)

        report["tray_focus_trap"] = {
            "guest_init_events": tray_events,
            "all_tray_matches": [(hex(w), a) for w, a in tray_matches],
            "tray_dom0_win": hex(tray_dom0_win),
            "tray_dom0_attrs": tray_dom0_attrs,
            "trials": tray_trials,
            "trapped_count": sum(1 for t in tray_trials if t["focus_trapped_on_qube_tray"]),
            "mismatch_count": sum(1 for t in tray_trials if t["net_active_mismatch"]),
            "key_delivered_count": sum(1 for t in tray_trials if t["guest_received_key_press_f12"]),
        }
        print(f"[TRAY] matches={len(tray_matches)} win={hex(tray_dom0_win)} attrs={tray_dom0_attrs} trapped={report['tray_focus_trap']['trapped_count']}/{len(tray_trials)} mismatch={report['tray_focus_trap']['mismatch_count']}/{len(tray_trials)} f12={report['tray_focus_trap']['key_delivered_count']}/{len(tray_trials)}", flush=True)
        if tray_proc:
            tray_proc.terminate()
            try:
                tray_proc.wait(timeout=2)
            except Exception:
                tray_proc.kill()
            tray_proc = None

        am_code = (
            "import sys, qubesadmin.app, qubes_menu.appmenu as am; "
            "qubesadmin.app.QubesBase.local_name = property(lambda self: 'dom0'); "
            "orig_init = am.AppMenu.__init__; "
            "def patched_init(self, q, d): "
            "  orig_init(self, q, d); "
            "  self.set_application_id('org.qubesos.appmenu.diagtest'); "
            "am.AppMenu.__init__ = patched_init; "
            "sys.exit(am.main())"
        )
        am_trials = []
        am_or_info = {}
        am_proc = spawn_user_bg(["python3", "-c", am_code])
        spawned.append(am_proc)
        am_win = wait_for(
            lambda: xi.find_dom0_window(class_sub="python3", only_viewable=True)
            or xi.find_dom0_window(title_sub="qubes-app-menu", only_viewable=True),
            timeout=10.0,
        )
        if not am_win:
            for w in xi.all_windows_dfs(max_depth=3):
                if xi.get_str(w, "_QUBES_VMNAME") is None:
                    a = xi.get_attrs(w)
                    st = xi.get_atoms(w, "_NET_WM_STATE")
                    if a and a["map_state"] == 2 and "_NET_WM_STATE_SKIP_TASKBAR" in st and a["height"] > 300:
                        am_win = w
                        break
        if am_win:
            time.sleep(0.3)
            am_desc = xi.describe_win(am_win)
            cr_amo = att.cmd("create p3_amo normal 10 40 360 360 1")
            att.cmd("map p3_amo")
            lw_amo = wait_for(lambda: xi.find_vm_window(ATT, int(cr_amo["winid"], 16)))
            time.sleep(0.22)
            idx_amo, _, _ = xi.root_stack_index(lw_amo)
            idx_am, _, _ = xi.root_stack_index(am_win)
            am_or_info = {
                "appmenu_desc": am_desc,
                "or_above_appmenu": idx_amo > idx_am,
                "or_stack_idx": idx_amo,
                "appmenu_stack_idx": idx_am,
                "appmenu_kept_focus": focus_belongs_to(xi, am_win),
                "appmenu_still_viewable": (xi.get_attrs(am_win) or {}).get("map_state") == 2,
            }
            att.cmd("destroy p3_amo")
            time.sleep(0.15)
            cr_amn = att.cmd("create p3_amn normal 300 220 280 180 0")
            att.cmd("map p3_amn")
            lw_amn = wait_for(lambda: xi.find_vm_window(ATT, int(cr_amn["winid"], 16)))
            time.sleep(0.25)
            fw_after_amn, _ = xi.get_focus()
            am_after_attrs = xi.get_attrs(am_win)
            am_trials.append({
                "trial": 1,
                "focus_stolen": fw_after_amn == lw_amn,
                "appmenu_hidden_on_focus_out": (am_after_attrs is not None and am_after_attrs["map_state"] == 0),
                "am_after_map_state": am_after_attrs["map_state"] if am_after_attrs else None,
            })
            att.cmd("destroy p3_amn")
        kill_proc(am_proc)
        spawned.remove(am_proc)
        for i in range(2, 4):
            am_proc2 = spawn_user_bg(["python3", "-c", am_code])
            spawned.append(am_proc2)
            am_w2 = wait_for(
                lambda: next(
                    (w for w in xi.all_windows_dfs(max_depth=3)
                     if xi.get_str(w, "_QUBES_VMNAME") is None
                     and (xi.get_attrs(w) or {}).get("map_state") == 2
                     and "_NET_WM_STATE_SKIP_TASKBAR" in xi.get_atoms(w, "_NET_WM_STATE")
                     and (xi.get_attrs(w) or {}).get("height", 0) > 300),
                    0,
                ),
                timeout=10.0,
            )
            if am_w2:
                time.sleep(0.25)
                cr = att.cmd(f"create p3_amn_{i} normal 300 220 280 180 0")
                att.cmd(f"map p3_amn_{i}")
                lw = wait_for(lambda: xi.find_vm_window(ATT, int(cr["winid"], 16)))
                time.sleep(0.25)
                fw, _ = xi.get_focus()
                aa = xi.get_attrs(am_w2)
                am_trials.append({
                    "trial": i,
                    "focus_stolen": fw == lw,
                    "appmenu_hidden_on_focus_out": (aa is not None and aa["map_state"] == 0),
                    "am_after_map_state": aa["map_state"] if aa else None,
                })
                att.cmd(f"destroy p3_amn_{i}")
            kill_proc(am_proc2)
            spawned.remove(am_proc2)
        report["appmenu"] = {
            "or_overlay": am_or_info,
            "normal_focus_steal_trials": am_trials,
            "stolen_count": sum(1 for t in am_trials if t["focus_stolen"]),
            "hidden_count": sum(1 for t in am_trials if t["appmenu_hidden_on_focus_out"]),
        }
        print(f"[APPMENU] or_above={am_or_info.get('or_above_appmenu')} stolen={report['appmenu']['stolen_count']}/{len(am_trials)} hidden={report['appmenu']['hidden_count']}/{len(am_trials)}", flush=True)

        gc_code = (
            "import sys, qubesadmin.app; "
            "qubesadmin.app.QubesBase.local_name = property(lambda self: 'dom0'); "
            "from qubes_config.global_config.global_config import main; "
            "sys.exit(main())"
        )
        gc_proc = spawn_user_bg(["python3", "-c", gc_code])
        spawned.append(gc_proc)
        gc_win = wait_for(
            lambda: xi.find_dom0_window(title_sub="Global Config")
            or xi.find_dom0_window(title_sub="Qubes Global Config"),
            timeout=12.0,
        )
        gc_desc = xi.describe_win(gc_win) if gc_win else None
        gc_trials = []
        if gc_win:
            for i in range(3):
                activate_and_focus(xi, gc_win)
                cr = att.cmd(f"create p3_gc_{i} normal 260 200 280 180 0")
                att.cmd(f"map p3_gc_{i}")
                lw = wait_for(lambda: xi.find_vm_window(ATT, int(cr["winid"], 16)))
                time.sleep(0.22)
                fw, _ = xi.get_focus()
                gc_trials.append({"trial": i + 1, "focus_stolen": fw == lw})
                att.cmd(f"destroy p3_gc_{i}")
                time.sleep(0.12)
        kill_proc(gc_proc)
        spawned.remove(gc_proc)
        report["global_config"] = {
            "desc": gc_desc,
            "stolen_count": sum(1 for t in gc_trials if t["focus_stolen"]),
            "total_trials": len(gc_trials),
            "trials": gc_trials,
        }
        print(f"[GLOBAL CONFIG] name={gc_desc['name'] if gc_desc else None} stolen={report['global_config']['stolen_count']}/{len(gc_trials)}", flush=True)

        qui_matches = find_tray_windows(
            xi,
            lambda w: "qui-devices" in str(xi.get_str(w, "WM_CLASS") or "") or "qui-devices" in str(xi.get_str(w, "WM_NAME") or ""),
        )
        qui_dev = None
        for w, a in qui_matches:
            if 0 <= a["root_x"] < 1024 and 0 <= a["root_y"] < 35 and a["width"] <= 48:
                qui_dev = (w, a)
                break
        if qui_dev:
            qw, qa = qui_dev
            qx = qa["root_x"] + qa["width"] // 2
            qy = qa["root_y"] + qa["height"] // 2
            b_top = viewable_top_windows(xi)
            xdo(f"mousemove {qx} {qy} click 1")
            time.sleep(0.35)
            a_top = viewable_top_windows(xi)
            menu_win = 0
            for w, a in a_top.items():
                if w not in b_top and xi.get_str(w, "_QUBES_VMNAME") is None and a["override_redirect"] == 1:
                    menu_win = w
                    break
            cr_qo = att.cmd("create p3_qor normal 650 31 350 300 1")
            att.cmd("map p3_qor")
            lw_qo = wait_for(lambda: xi.find_vm_window(ATT, int(cr_qo["winid"], 16)))
            time.sleep(0.22)
            idx_qo, _, _ = xi.root_stack_index(lw_qo)
            idx_qm, _, _ = xi.root_stack_index(menu_win) if menu_win else (-1, 0, 0)
            report["qui_devices_overlay"] = {
                "qui_devices_icon_win": hex(qw),
                "qui_devices_icon_attrs": qa,
                "qui_menu_win": hex(menu_win),
                "qui_menu_attrs": xi.get_attrs(menu_win) if menu_win else None,
                "qube_or_stack_idx": idx_qo,
                "qui_menu_stack_idx": idx_qm,
                "qube_or_above_qui_menu": (menu_win != 0 and idx_qo > idx_qm),
            }
            att.cmd("destroy p3_qor")
            xdo("key Escape")
            time.sleep(0.15)
        else:
            report["qui_devices_overlay"] = {"qui_matches": [(hex(w), a) for w, a in qui_matches]}
        print("[QUI-DEVICES]", json.dumps(report["qui_devices_overlay"]), flush=True)

    finally:
        try:
            xfconf_set("/general/prevent_focus_stealing", orig_fsp)
            xfconf_set("/general/focus_new", orig_focus_new)
        except Exception:
            pass
        if tray_proc:
            try:
                tray_proc.terminate()
                tray_proc.wait(timeout=2)
            except Exception:
                pass
        if att:
            att.close()
        for p in spawned:
            kill_proc(p)
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        if "is active" in saver_before:
            run_user("timeout 5 xfce4-screensaver-command --activate >/dev/null 2>&1 || true")

    out_file = pathlib.Path("/root/e2e/EXP-INPUT-DIV-WM-20261218/live_wm_audit_part3.json")
    out_file.write_text(json.dumps(report, indent=2))
    print("[DONE PART 3]", str(out_file), flush=True)


if __name__ == "__main__":
    run_part3()
