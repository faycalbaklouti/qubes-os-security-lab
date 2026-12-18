#!/usr/bin/env python3
import json
import os
import pathlib
import select
import signal
import subprocess
import sys
import time

sys.path.insert(0, "/root/e2e/EXP-INPUT-DIV-WM-20261218")
from wm_focus_diag import (
    XInspector, GuestProbe, run_user, spawn_user_bg, kill_proc,
    xdo, xfconf_get, xfconf_set, wait_for, click_window_center,
    focus_belongs_to, activate_and_focus,
)

ATT = "e2e-wmdiv-att"
VAULT = "e2e-wmdiv-vault"
POLICY_PATH = pathlib.Path("/etc/qubes/policy.d/29-e2e-wmdiv.policy")


def viewable_set(xi):
    xi.sync()
    out = {}
    for w in xi.all_windows_dfs(max_depth=4):
        attrs = xi.get_attrs(w)
        if attrs and attrs["map_state"] == 2 and attrs["width"] > 1 and attrs["height"] > 1:
            out[w] = xi.describe_win(w)
    return out


def run_part2():
    xi = XInspector()
    report = {"fsp3b_two_open_windows": {}, "fsp4_layer_above": {}, "fsp5_focus_new_false": {},
              "tray_focus_trap": {}, "appmenu_and_global_config": {}, "qui_tray_menu_overlay": {}}

    saver_before = run_user("timeout 5 xfce4-screensaver-command --query").stdout.strip()
    orig_fsp = xfconf_get("/general/prevent_focus_stealing") or "false"
    orig_focus_new = xfconf_get("/general/focus_new") or "true"
    orig_activate = xfconf_get("/general/activate_action") or "bring"

    att = None
    vault = None
    spawned = []
    tray_proc = None

    try:
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        run_user("timeout 5 xfce4-screensaver-command --deactivate; timeout 5 xset dpms force on; timeout 5 xset s reset")
        time.sleep(0.5)

        att = GuestProbe(ATT)
        vault = GuestProbe(VAULT)

        term_proc = spawn_user_bg(["xfce4-terminal", "--disable-server", "--title=DOM0-DIAG-TERM2", "--geometry=70x18+80+80", "-e", "sleep 300"])
        spawned.append(term_proc)
        dom0_term = wait_for(lambda: xi.find_dom0_window(title_sub="DOM0-DIAG-TERM2"))
        activate_and_focus(xi, dom0_term)

        xfconf_set("/general/prevent_focus_stealing", "true")
        time.sleep(0.2)

        v1_r = vault.cmd("create p2_v1 normal 100 100 300 200 0")
        vault.cmd("map p2_v1")
        lw_v1 = wait_for(lambda: xi.find_vm_window(VAULT, int(v1_r["winid"], 16)))
        time.sleep(0.2)
        v2_r = vault.cmd("create p2_v2 normal 430 100 300 200 0")
        vault.cmd("map p2_v2")
        lw_v2 = wait_for(lambda: xi.find_vm_window(VAULT, int(v2_r["winid"], 16)))
        time.sleep(0.2)

        vault_utw = (xi.get_ints(lw_v1, "_NET_WM_USER_TIME_WINDOW") or [0])[0]
        a0_r = att.cmd("create p2_a0 normal 250 340 240 160 0")
        att.cmd("map p2_a0")
        lw_a0 = wait_for(lambda: xi.find_vm_window(ATT, int(a0_r["winid"], 16)))
        time.sleep(0.15)
        att_utw = (xi.get_ints(lw_a0, "_NET_WM_USER_TIME_WINDOW") or [0])[0]
        activate_and_focus(xi, lw_a0)
        t_att = (xi.get_ints(att_utw, "_NET_WM_USER_TIME") or [None])[0]
        att.cmd("destroy p2_a0")
        time.sleep(0.15)

        fsp3b = {"vault_time_win": hex(vault_utw), "att_time_win": hex(att_utw), "t_att": t_att, "focus_v1_older_client": [], "focus_v2_newer_client": []}
        for key, target_w in [("focus_v1_older_client", lw_v1), ("focus_v2_newer_client", lw_v2)]:
            for i in range(5):
                activate_and_focus(xi, target_w)
                t_vault_live = (xi.get_ints(vault_utw, "_NET_WM_USER_TIME") or [None])[0]
                cr = att.cmd(f"create f3b_{key}_{i} normal 260 350 260 170 0")
                att.cmd(f"map f3b_{key}_{i}")
                lw_a = wait_for(lambda: xi.find_vm_window(ATT, int(cr["winid"], 16)))
                time.sleep(0.22)
                fw, _ = xi.get_focus()
                fsp3b[key].append({
                    "trial": i + 1,
                    "focus_stolen": fw == lw_a,
                    "vault_live_ut": t_vault_live,
                    "att_ut": t_att,
                    "vault_live_newer": (t_vault_live is not None and t_att is not None and t_vault_live > t_att),
                })
                att.cmd(f"destroy f3b_{key}_{i}")
                time.sleep(0.12)
        fsp3b["v1_stolen"] = sum(1 for t in fsp3b["focus_v1_older_client"] if t["focus_stolen"])
        fsp3b["v2_stolen"] = sum(1 for t in fsp3b["focus_v2_newer_client"] if t["focus_stolen"])
        report["fsp3b_two_open_windows"] = fsp3b
        print(f"[FSP-3b two open windows] v1={fsp3b['v1_stolen']}/5 v2={fsp3b['v2_stolen']}/5", flush=True)

        vault.cmd("destroy p2_v1")
        vault.cmd("destroy p2_v2")

        tray_proc = subprocess.Popen(
            ["qvm-run", "-p", "--no-gui", ATT, "DISPLAY=:0 python3 /home/user/guest_tray_probe.py"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1,
        )
        tray_events = []
        deadline = time.time() + 10.0
        while time.time() < deadline:
            rlist, _, _ = select.select([tray_proc.stdout], [], [], 0.2)
            if rlist:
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
        tray_dom0_win = 0
        tray_dom0_attrs = None
        for w in xi.all_windows_dfs(max_depth=5):
            if xi.get_str(w, "_QUBES_VMNAME") == ATT:
                attrs = xi.get_attrs(w)
                if attrs and attrs["map_state"] == 2 and attrs["width"] <= 48 and attrs["height"] <= 48:
                    tray_dom0_win = w
                    tray_dom0_attrs = attrs
                    if 0 <= attrs["root_x"] < 1024 and 0 <= attrs["root_y"] < 35:
                        break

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
        report["tray_focus_trap"] = {
            "guest_init_events": tray_events,
            "tray_dom0_win": hex(tray_dom0_win),
            "tray_dom0_attrs": tray_dom0_attrs,
            "trials": tray_trials,
            "trapped_count": sum(1 for t in tray_trials if t["focus_trapped_on_qube_tray"]),
            "mismatch_count": sum(1 for t in tray_trials if t["net_active_mismatch"]),
            "key_delivered_count": sum(1 for t in tray_trials if t["guest_received_key_press_f12"]),
        }
        print(f"[TRAY GTK StatusIcon] attrs={tray_dom0_attrs} trapped={report['tray_focus_trap']['trapped_count']}/{len(tray_trials)} key={report['tray_focus_trap']['key_delivered_count']}/{len(tray_trials)}", flush=True)
        if tray_proc:
            tray_proc.terminate()
            try:
                tray_proc.wait(timeout=3)
            except Exception:
                tray_proc.kill()
            tray_proc = None

        att.close()
        att = None
        subprocess.run(["pkill", "-f", f"qubes-guid -N {ATT} "], capture_output=True)
        time.sleep(0.8)
        run_user(f"timeout 10 python3 /var/tmp/wmdiv_start_gui.py {ATT}")
        time.sleep(2.0)
        att = GuestProbe(ATT)

        xfconf_set("/general/prevent_focus_stealing", "true")
        xfconf_set("/general/focus_new", "true")
        time.sleep(0.15)
        POLICY_PATH.write_text("e2e.FocusAudit * e2e-wmdiv-att e2e-wmdiv-vault ask default_target=e2e-wmdiv-vault\n")
        rpc_proc = subprocess.Popen(
            ["qvm-run", "--no-gui", ATT, "qrexec-client-vm e2e-wmdiv-vault e2e.FocusAudit </dev/null >/dev/null 2>&1 || true"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True,
        )
        spawned.append(rpc_proc)
        prompt_win = wait_for(lambda: xi.find_dom0_window(title_sub="Operation execution"), timeout=10.0)
        fsp4_trials = []
        if prompt_win:
            for i in range(3):
                activate_and_focus(xi, prompt_win)
                cr = att.cmd(f"create fsp4_{i} normal 260 200 280 180 0")
                att.cmd(f"map fsp4_{i}")
                lw = wait_for(lambda: xi.find_vm_window(ATT, int(cr["winid"], 16)))
                time.sleep(0.22)
                fw, _ = xi.get_focus()
                fsp4_trials.append({
                    "trial": i + 1,
                    "focus_stolen_from_above_prompt": fw == lw,
                    "prompt_kept_focus": focus_belongs_to(xi, prompt_win),
                    "att_state": xi.get_atoms(lw, "_NET_WM_STATE"),
                })
                att.cmd(f"destroy fsp4_{i}")
                time.sleep(0.12)
            activate_and_focus(xi, prompt_win)
            time.sleep(1.15)
            xdo("key Escape")
            time.sleep(0.25)
        kill_proc(rpc_proc)
        spawned.remove(rpc_proc)
        POLICY_PATH.unlink(missing_ok=True)
        report["fsp4_layer_above"] = {
            "stolen_count": sum(1 for t in fsp4_trials if t["focus_stolen_from_above_prompt"]),
            "total_trials": len(fsp4_trials),
            "trials": fsp4_trials,
        }
        print(f"[FSP-4 fresh att vs qrexec ABOVE] {report['fsp4_layer_above']['stolen_count']}/{len(fsp4_trials)}", flush=True)

        xfconf_set("/general/prevent_focus_stealing", "false")
        xfconf_set("/general/focus_new", "false")
        time.sleep(0.15)
        fn_map = []
        for i in range(3):
            activate_and_focus(xi, dom0_term)
            cr = att.cmd(f"create fnm_{i} normal 260 200 280 180 0")
            att.cmd(f"map fnm_{i}")
            lw = wait_for(lambda: xi.find_vm_window(ATT, int(cr["winid"], 16)))
            time.sleep(0.2)
            fw, _ = xi.get_focus()
            idx_a, _, _ = xi.root_stack_index(lw)
            idx_d, _, _ = xi.root_stack_index(dom0_term)
            fn_map.append({"trial": i + 1, "focus_stolen": fw == lw, "att_raised_above_dom0": idx_a > idx_d})
            att.cmd(f"destroy fnm_{i}")
            time.sleep(0.1)

        activate_and_focus(xi, dom0_term)
        cr_ur = att.cmd("create fn_ur normal 260 200 280 180 0")
        att.cmd("map fn_ur")
        lw_ur = wait_for(lambda: xi.find_vm_window(ATT, int(cr_ur["winid"], 16)))
        time.sleep(0.15)
        activate_and_focus(xi, dom0_term)
        att.cmd("unmap fn_ur")
        time.sleep(0.12)
        att.cmd("map fn_ur")
        time.sleep(0.2)
        fw_ur, _ = xi.get_focus()
        att.cmd("destroy fn_ur")

        activate_and_focus(xi, dom0_term)
        cr_bo = att.cmd("create fn_bo normal 0 0 1000 720 1")
        att.cmd("map fn_bo")
        lw_bo = wait_for(lambda: xi.find_vm_window(ATT, int(cr_bo["winid"], 16)))
        time.sleep(0.22)
        fw_bo, _ = xi.get_focus()
        att.cmd("destroy fn_bo")

        report["fsp5_focus_new_false"] = {
            "map_trials": fn_map,
            "map_stolen": sum(1 for t in fn_map if t["focus_stolen"]),
            "map_raised_above_dom0_count": sum(1 for t in fn_map if t["att_raised_above_dom0"]),
            "unmap_remap_stolen": fw_ur == lw_ur,
            "oversized_or_demotion_stolen": fw_bo == lw_bo,
        }
        print(f"[FSP-5 focus_new=false] map_stolen={report['fsp5_focus_new_false']['map_stolen']}/3 raised_above={report['fsp5_focus_new_false']['map_raised_above_dom0_count']}/3 remap={fw_ur==lw_ur} bigor={fw_bo==lw_bo}", flush=True)

        xfconf_set("/general/prevent_focus_stealing", orig_fsp)
        xfconf_set("/general/focus_new", orig_focus_new)
        time.sleep(0.2)

        before_v = viewable_set(xi)
        xdo("mousemove 15 15 click 1")
        time.sleep(0.5)
        after_v = viewable_set(xi)
        new_wins = {hex(k): v for k, v in after_v.items() if k not in before_v}
        am_win = 0
        for w, info in after_v.items():
            if w not in before_v and info["vm"] == "dom0":
                am_win = w
                break
        am_focus_trials = []
        am_or_result = {}
        if am_win:
            cr_amo = att.cmd("create p2_amo normal 10 40 360 360 1")
            att.cmd("map p2_amo")
            lw_amo = wait_for(lambda: xi.find_vm_window(ATT, int(cr_amo["winid"], 16)))
            time.sleep(0.2)
            idx_amo, _, _ = xi.root_stack_index(lw_amo)
            idx_am, _, _ = xi.root_stack_index(am_win)
            am_or_result = {
                "appmenu_desc": xi.describe_win(am_win),
                "or_above_appmenu": idx_amo > idx_am,
                "or_stack_idx": idx_amo,
                "appmenu_stack_idx": idx_am,
                "appmenu_kept_focus": focus_belongs_to(xi, am_win),
                "appmenu_still_mapped": (xi.get_attrs(am_win) or {}).get("map_state") == 2,
            }
            att.cmd("destroy p2_amo")
            xdo("key Escape")
            time.sleep(0.2)
            for i in range(3):
                xdo("mousemove 15 15 click 1")
                time.sleep(0.4)
                am_pre_map = (xi.get_attrs(am_win) or {}).get("map_state")
                fw_pre, _ = xi.get_focus()
                cr = att.cmd(f"create p2_amn_{i} normal 300 220 280 180 0")
                att.cmd(f"map p2_amn_{i}")
                lw = wait_for(lambda: xi.find_vm_window(ATT, int(cr["winid"], 16)))
                time.sleep(0.25)
                fw_post, _ = xi.get_focus()
                am_post_map = (xi.get_attrs(am_win) or {}).get("map_state")
                am_focus_trials.append({
                    "trial": i + 1,
                    "am_pre_map": am_pre_map,
                    "fw_pre": hex(fw_pre),
                    "focus_stolen": fw_post == lw,
                    "am_post_map": am_post_map,
                    "appmenu_auto_hid_on_focus_steal": am_pre_map == 2 and am_post_map == 0,
                })
                att.cmd(f"destroy p2_amn_{i}")
                time.sleep(0.15)
        report["appmenu_and_global_config"]["appmenu_new_wins_on_launcher_click"] = new_wins
        report["appmenu_and_global_config"]["appmenu_or_overlay"] = am_or_result
        report["appmenu_and_global_config"]["appmenu_normal_focus_steal"] = am_focus_trials
        print(f"[APPMENU] found={hex(am_win)} trials={len(am_focus_trials)} stolen={sum(1 for t in am_focus_trials if t['focus_stolen'])}", flush=True)

        gc_code = (
            "import sys, qubesadmin.app; "
            "qubesadmin.app.QubesBase.local_name = property(lambda self: 'dom0'); "
            "from qubes_config.global_config.global_config import main; "
            "sys.exit(main())"
        )
        gc_proc = spawn_user_bg(["python3", "-c", gc_code])
        spawned.append(gc_proc)
        gc_win = wait_for(lambda: xi.find_dom0_window(title_sub="Global Config") or xi.find_dom0_window(class_sub="global_config"), timeout=12.0)
        gc_trials = []
        if gc_win:
            for i in range(3):
                activate_and_focus(xi, gc_win)
                cr = att.cmd(f"create p2_gc_{i} normal 260 200 280 180 0")
                att.cmd(f"map p2_gc_{i}")
                lw = wait_for(lambda: xi.find_vm_window(ATT, int(cr["winid"], 16)))
                time.sleep(0.22)
                fw, _ = xi.get_focus()
                gc_trials.append({"trial": i + 1, "focus_stolen": fw == lw})
                att.cmd(f"destroy p2_gc_{i}")
                time.sleep(0.12)
        kill_proc(gc_proc)
        spawned.remove(gc_proc)
        report["appmenu_and_global_config"]["global_config"] = {
            "win": hex(gc_win),
            "desc": xi.describe_win(gc_win) if gc_win else None,
            "stolen_count": sum(1 for t in gc_trials if t["focus_stolen"]),
            "total_trials": len(gc_trials),
            "trials": gc_trials,
        }
        print(f"[GLOBAL CONFIG] win={hex(gc_win)} stolen={report['appmenu_and_global_config']['global_config']['stolen_count']}/{len(gc_trials)}", flush=True)

        qui_dev_win = 0
        qui_dev_attrs = None
        for w in xi.all_windows_dfs(max_depth=5):
            cls = xi.get_str(w, "WM_CLASS")
            if cls and "qui-devices" in str(cls):
                attrs = xi.get_attrs(w)
                if attrs and attrs["map_state"] == 2 and 0 <= attrs["root_x"] < 1024 and 0 <= attrs["root_y"] < 35:
                    qui_dev_win = w
                    qui_dev_attrs = attrs
                    break
        if qui_dev_win and qui_dev_attrs:
            qx = qui_dev_attrs["root_x"] + qui_dev_attrs["width"] // 2
            qy = qui_dev_attrs["root_y"] + qui_dev_attrs["height"] // 2
            b_v = viewable_set(xi)
            xdo(f"mousemove {qx} {qy} click 1")
            time.sleep(0.35)
            a_v = viewable_set(xi)
            menu_win = 0
            for w, info in a_v.items():
                if w not in b_v and info["vm"] == "dom0":
                    menu_win = w
                    break
            cr_qo = att.cmd("create p2_qor normal 650 31 350 300 1")
            att.cmd("map p2_qor")
            lw_qo = wait_for(lambda: xi.find_vm_window(ATT, int(cr_qo["winid"], 16)))
            time.sleep(0.22)
            idx_qo, _, _ = xi.root_stack_index(lw_qo)
            idx_qm, _, _ = xi.root_stack_index(menu_win) if menu_win else (-1, 0, 0)
            report["qui_tray_menu_overlay"] = {
                "qui_devices_icon_attrs": qui_dev_attrs,
                "qui_devices_menu_win": hex(menu_win),
                "qui_devices_menu_desc": xi.describe_win(menu_win) if menu_win else None,
                "qube_or_stack_idx": idx_qo,
                "qui_menu_stack_idx": idx_qm,
                "qube_or_above_qui_menu": (menu_win != 0 and idx_qo > idx_qm),
            }
            att.cmd("destroy p2_qor")
            xdo("key Escape")
            time.sleep(0.15)
        print("[QUI-DEVICES OVERLAY]", json.dumps(report["qui_tray_menu_overlay"]), flush=True)

    finally:
        POLICY_PATH.unlink(missing_ok=True)
        try:
            xfconf_set("/general/prevent_focus_stealing", orig_fsp)
            xfconf_set("/general/focus_new", orig_focus_new)
            xfconf_set("/general/activate_action", orig_activate)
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
        if vault:
            vault.close()
        for p in spawned:
            kill_proc(p)
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        if "is active" in saver_before:
            run_user("timeout 5 xfce4-screensaver-command --activate >/dev/null 2>&1 || true")

    out_file = pathlib.Path("/root/e2e/EXP-INPUT-DIV-WM-20261218/live_wm_audit_part2.json")
    out_file.write_text(json.dumps(report, indent=2))
    print("[DONE PART 2]", str(out_file), flush=True)


if __name__ == "__main__":
    run_part2()
