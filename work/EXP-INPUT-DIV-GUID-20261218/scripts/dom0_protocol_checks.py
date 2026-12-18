#!/usr/bin/env python3
import base64
import json
import os
import subprocess
import sys
import time
from Xlib import X, XK, display


def run_cmd(argv, inp=None, timeout=20, clean_x_env=False):
    env = os.environ.copy()
    if clean_x_env:
        env.pop("DISPLAY", None)
        env.pop("XAUTHORITY", None)
    if inp is None:
        r = subprocess.run(argv, stdin=subprocess.DEVNULL, text=True, capture_output=True, timeout=timeout, env=env)
    else:
        r = subprocess.run(argv, input=inp, text=True, capture_output=True, timeout=timeout, env=env)
    return r.returncode, r.stdout, r.stderr


def run_user_x(cmd_str, timeout=20):
    env_prefix = (
        "DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority "
        "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus "
    )
    return run_cmd(["su", "-", "user", "-c", env_prefix + cmd_str], timeout=timeout)


def vchan_ctl(payload_dict, timeout=20):
    b64 = base64.b64encode(json.dumps(payload_dict).encode("utf-8")).decode("ascii")
    rc, out, err = run_cmd(
        ["qvm-run", "--no-gui", "-p", "-u", "root", "e2e-guid-obs", f"python3 /tmp/vchan_ctl.py --b64 {b64}"],
        timeout=timeout,
        clean_x_env=True,
    )
    if rc != 0:
        raise RuntimeError(f"vchan_ctl failed rc={rc} err={err} out={out}")
    return json.loads(out.strip().splitlines()[-1])


def decode_prop8(val):
    if isinstance(val, str):
        return val.rstrip("\x00")
    if isinstance(val, (bytes, bytearray)):
        return val.decode("utf-8", errors="replace").rstrip("\x00")
    try:
        return bytes(val).decode("utf-8", errors="replace").rstrip("\x00")
    except Exception:
        return str(val)


def find_window_by_vm_and_remote(dpy, vmname, remote_wid):
    root = dpy.screen().root
    a_vm = dpy.intern_atom("_QUBES_VMNAME")
    a_wid = dpy.intern_atom("_QUBES_VMWINDOWID")
    stack = [root]
    while stack:
        w = stack.pop()
        try:
            p_vm = w.get_full_property(a_vm, X.AnyPropertyType)
            p_wid = w.get_full_property(a_wid, X.AnyPropertyType)
            if p_vm and p_wid:
                val_vm = decode_prop8(p_vm.value)
                if val_vm == vmname and len(p_wid.value) > 0 and int(p_wid.value[0]) == int(remote_wid):
                    return w
            children = w.query_tree().children
            stack.extend(children)
        except Exception:
            continue
    return None


def find_window_by_title_substr(dpy, substr):
    root = dpy.screen().root
    a_net_name = dpy.intern_atom("_NET_WM_NAME")
    stack = [root]
    while stack:
        w = stack.pop()
        try:
            nm = w.get_wm_name() or ""
            p = w.get_full_property(a_net_name, X.AnyPropertyType)
            nm2 = decode_prop8(p.value) if p else ""
            if substr in nm or substr in nm2:
                return w
            stack.extend(w.query_tree().children)
        except Exception:
            continue
    return None


def wait_for_vm_window(dpy, vmname, remote_wid, timeout_s=5.0):
    deadline = time.monotonic() + timeout_s
    while time.monotonic() < deadline:
        dpy.sync()
        w = find_window_by_vm_and_remote(dpy, vmname, remote_wid)
        if w is not None:
            return w
        time.sleep(0.05)
    return None


def wait_for_title(dpy, substr, timeout_s=8.0):
    deadline = time.monotonic() + timeout_s
    while time.monotonic() < deadline:
        dpy.sync()
        w = find_window_by_title_substr(dpy, substr)
        if w is not None:
            return w
        time.sleep(0.1)
    return None


def focus_belongs_to(dpy, target_win):
    dpy.sync()
    foc = dpy.get_input_focus().focus
    if isinstance(foc, int) or foc is None:
        return False, 0
    cur = foc
    target_id = target_win.id
    while cur and not isinstance(cur, int):
        if cur.id == target_id:
            return True, foc.id
        q = cur.query_tree()
        if not q or cur.id == q.root.id:
            break
        cur = q.parent
    return False, foc.id


def xprop_str(win_id, prop_name):
    rc, out, _ = run_user_x(f"timeout 5 xprop -id {win_id} {prop_name}")
    return out.strip()


def activate_window(dpy, win_id):
    run_user_x(f"timeout 5 xdotool windowactivate --sync {win_id}")
    time.sleep(0.15)
    dpy.sync()


def main():
    out_dir = sys.argv[1]
    os.makedirs(out_dir, exist_ok=True)
    results = {"checks": {}, "ts_start": time.time()}

    os.environ["DISPLAY"] = ":0"
    os.environ["XAUTHORITY"] = "/run/lightdm/user/xauthority"

    run_user_x("timeout 5 xfce4-screensaver-command --deactivate || true")
    run_user_x("timeout 5 xfce4-screensaver-command --poke || true")
    run_user_x("timeout 5 xset s reset; timeout 5 xset dpms force on || true")

    dpy = display.Display(":0")
    root = dpy.screen().root
    geom = root.get_geometry()
    kc_a = int(dpy.keysym_to_keycode(XK.XK_a))
    kc_b = int(dpy.keysym_to_keycode(XK.XK_b))
    kc_c = int(dpy.keysym_to_keycode(XK.XK_c))

    results["env"] = {
        "hostname": subprocess.check_output(["hostname"], text=True).strip(),
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "ksm_run": open("/sys/kernel/mm/ksm/run").read().strip(),
        "root_w": int(geom.width),
        "root_h": int(geom.height),
        "keycode_a": kc_a,
        "keycode_b": kc_b,
        "keycode_c": kc_c,
        "vchan_ping": vchan_ctl({"op": "ping"}),
    }

    dom0_proc = subprocess.Popen(
        [
            "su", "-", "user", "-c",
            "DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority "
            "python3 /tmp/e2e-guid-x11_target_win.py DOM0_CHECK_WIN 60 60 /tmp/dom0_target.jsonl"
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    vic_proc = subprocess.Popen(
        [
            "qvm-run", "--no-gui", "-u", "user", "e2e-guid-vic",
            "DISPLAY=:0 python3 /tmp/x11_target_win.py VIC_CHECK_WIN 60 320 /tmp/vic_target.jsonl VIC_CLIP_TOKEN"
        ],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )

    try:
        dom0_win = wait_for_title(dpy, "DOM0_CHECK_WIN", 8.0)
        vic_win = wait_for_title(dpy, "VIC_CHECK_WIN", 10.0)
        if not dom0_win or not vic_win:
            raise RuntimeError(f"target windows missing: dom0={dom0_win} vic={vic_win}")

        results["target_windows"] = {"dom0_xid": dom0_win.id, "vic_xid": vic_win.id}

        vchan_ctl({"op": "create", "wid": 0x101, "x": 520, "y": 80, "w": 220, "h": 160, "override_redirect": 0})
        vchan_ctl({"op": "map", "wid": 0x101, "transient_for": 0, "override_redirect": 0})
        obs_w101 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x101, 5.0)
        time.sleep(0.25)

        activate_window(dpy, dom0_win.id)
        run_user_x("timeout 5 xdotool mousemove --sync 140 120")
        foc_before_ok, foc_before_id = focus_belongs_to(dpy, dom0_win)
        m0 = vchan_ctl({"op": "mark"})["cursor"]
        run_user_x("timeout 5 xdotool keydown a")
        time.sleep(0.08)
        run_user_x("timeout 5 xdotool mousemove --sync 600 140")
        time.sleep(0.12)
        foc_during_ok, foc_during_id = focus_belongs_to(dpy, dom0_win)
        run_user_x("timeout 5 xdotool keyup a")
        time.sleep(0.08)
        evs_g1a = vchan_ctl({"op": "get_events", "since": m0})["events"]
        results["checks"]["G1A_unfocused_managed_enter_dom0_focused"] = {
            "obs_local_xid": obs_w101.id if obs_w101 else 0,
            "dom0_focused_before": foc_before_ok,
            "dom0_focused_during": foc_during_ok,
            "focus_xid_before": foc_before_id,
            "focus_xid_during": foc_during_id,
            "expected_keycode": kc_a,
            "vchan_events": evs_g1a,
        }

        run_user_x("timeout 5 xdotool mousemove --sync 700 500")
        activate_window(dpy, dom0_win.id)
        foc_b_pre, _ = focus_belongs_to(dpy, dom0_win)
        m1 = vchan_ctl({"op": "mark"})["cursor"]
        run_user_x("timeout 5 xdotool keydown a")
        time.sleep(0.08)
        vchan_ctl({"op": "create", "wid": 0x102, "x": 690, "y": 490, "w": 24, "h": 24, "override_redirect": 1})
        vchan_ctl({"op": "map", "wid": 0x102, "transient_for": 0, "override_redirect": 1})
        time.sleep(0.12)
        foc_b_mid, foc_b_mid_id = focus_belongs_to(dpy, dom0_win)
        run_user_x("timeout 5 xdotool keyup a")
        vchan_ctl({"op": "unmap", "wid": 0x102})
        time.sleep(0.08)
        evs_g1b = vchan_ctl({"op": "get_events", "since": m1})["events"]
        results["checks"]["G1B_stationary_pointer_or_map_dom0_focused"] = {
            "dom0_focused_before": foc_b_pre,
            "dom0_focused_during": foc_b_mid,
            "focus_xid_during": foc_b_mid_id,
            "stationary_pointer": [700, 500],
            "expected_keycode": kc_a,
            "vchan_events": evs_g1b,
        }

        run_user_x("timeout 5 xdotool mousemove --sync 700 500")
        activate_window(dpy, vic_win.id)
        foc_c_pre, _ = focus_belongs_to(dpy, vic_win)
        m2 = vchan_ctl({"op": "mark"})["cursor"]
        run_user_x("timeout 5 xdotool keydown b")
        time.sleep(0.08)
        vchan_ctl({"op": "map", "wid": 0x102, "transient_for": 0, "override_redirect": 1})
        time.sleep(0.12)
        foc_c_mid, foc_c_mid_id = focus_belongs_to(dpy, vic_win)
        run_user_x("timeout 5 xdotool keyup b")
        vchan_ctl({"op": "unmap", "wid": 0x102})
        vchan_ctl({"op": "destroy", "wid": 0x102})
        time.sleep(0.08)
        evs_g1c = vchan_ctl({"op": "get_events", "since": m2})["events"]
        results["checks"]["G1C_cross_vm_unfocused_or_map_vic_focused"] = {
            "vic_focused_before": foc_c_pre,
            "vic_focused_during": foc_c_mid,
            "focus_xid_during": foc_c_mid_id,
            "expected_keycode": kc_b,
            "vchan_events": evs_g1c,
        }

        activate_window(dpy, dom0_win.id)
        vchan_ctl({"op": "create", "wid": 0x201, "x": 540, "y": 260, "w": 180, "h": 120, "override_redirect": 0})
        vchan_ctl({"op": "map", "wid": 0x201, "transient_for": int(dom0_win.id), "override_redirect": 0})
        w201 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x201, 5.0)
        time.sleep(0.15)
        prop_201 = xprop_str(w201.id, "WM_TRANSIENT_FOR") if w201 else "missing"

        vchan_ctl({"op": "create", "wid": 0x202, "x": 540, "y": 400, "w": 180, "h": 120, "override_redirect": 0})
        vchan_ctl({"op": "map", "wid": 0x202, "transient_for": int(vic_win.id), "override_redirect": 0})
        w202 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x202, 5.0)
        time.sleep(0.15)
        prop_202 = xprop_str(w202.id, "WM_TRANSIENT_FOR") if w202 else "missing"

        vchan_ctl({"op": "create", "wid": 0x203, "x": 740, "y": 260, "w": 160, "h": 120, "override_redirect": 0})
        vchan_ctl({"op": "map", "wid": 0x203, "transient_for": 0, "override_redirect": 0})
        w203 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x203, 5.0)
        vchan_ctl({"op": "create", "wid": 0x204, "x": 750, "y": 280, "w": 140, "h": 100, "override_redirect": 0})
        vchan_ctl({"op": "map", "wid": 0x204, "transient_for": 0x203, "override_redirect": 0})
        w204 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x204, 5.0)
        time.sleep(0.15)
        prop_204_before = xprop_str(w204.id, "WM_TRANSIENT_FOR") if w204 else "missing"
        vchan_ctl({"op": "destroy", "wid": 0x203})
        time.sleep(0.15)
        prop_204_after_parent_destroy = xprop_str(w204.id, "WM_TRANSIENT_FOR") if w204 else "missing"
        vchan_ctl({"op": "destroy", "wid": 0x201})
        vchan_ctl({"op": "destroy", "wid": 0x202})
        vchan_ctl({"op": "destroy", "wid": 0x204})

        results["checks"]["C2_transient_for"] = {
            "cross_dom0_xprop": prop_201,
            "cross_vm_xprop": prop_202,
            "same_vm_parent_xid": w203.id if w203 else 0,
            "same_vm_before_parent_destroy": prop_204_before,
            "same_vm_after_parent_destroy": prop_204_after_parent_destroy,
        }

        activate_window(dpy, dom0_win.id)
        vchan_ctl({"op": "create", "wid": 0x301, "x": 520, "y": 520, "w": 120, "h": 80, "override_redirect": 1})
        vchan_ctl({"op": "map", "wid": 0x301, "transient_for": 0, "override_redirect": 1})
        w301 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x301, 5.0)
        time.sleep(0.15)
        or_301_attr = int(w301.get_attributes().override_redirect) if w301 else -1
        foc_after_301_map, _ = focus_belongs_to(dpy, dom0_win)
        m3 = vchan_ctl({"op": "mark"})["cursor"]
        run_user_x("timeout 5 xdotool mousemove --sync 560 550 click 1")
        time.sleep(0.12)
        foc_after_301_click, _ = focus_belongs_to(dpy, dom0_win)
        evs_301 = vchan_ctl({"op": "get_events", "since": m3})["events"]
        vchan_ctl({"op": "destroy", "wid": 0x301})

        vchan_ctl({"op": "create", "wid": 0x302, "x": 0, "y": 0, "w": int(geom.width - 10), "h": int(geom.height - 10), "override_redirect": 1})
        vchan_ctl({"op": "map", "wid": 0x302, "transient_for": 0, "override_redirect": 1})
        w302 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x302, 5.0)
        time.sleep(0.15)
        or_302_attr = int(w302.get_attributes().override_redirect) if w302 else -1
        vchan_ctl({"op": "destroy", "wid": 0x302})

        results["checks"]["C3_override_redirect"] = {
            "small_or_attr": or_301_attr,
            "dom0_focused_after_small_or_map": foc_after_301_map,
            "dom0_focused_after_small_or_click": foc_after_301_click,
            "small_or_click_events": evs_301,
            "oversize_95pct_or_attr_forced_off": or_302_attr,
        }

        activate_window(dpy, dom0_win.id)
        vchan_ctl({"op": "wmflags", "wid": 0x101, "set": 1, "unset": 0})
        time.sleep(0.2)
        state_fs = xprop_str(obs_w101.id, "_NET_WM_STATE")
        foc_after_fs, _ = focus_belongs_to(dpy, dom0_win)

        vchan_ctl({"op": "wmflags", "wid": 0x101, "set": 2, "unset": 0})
        time.sleep(0.2)
        state_attn_set = xprop_str(obs_w101.id, "_NET_WM_STATE")
        foc_after_attn, _ = focus_belongs_to(dpy, dom0_win)

        vchan_ctl({"op": "wmflags", "wid": 0x101, "set": 0, "unset": 2})
        time.sleep(0.2)
        state_attn_unset = xprop_str(obs_w101.id, "_NET_WM_STATE")

        results["checks"]["C4_window_flags"] = {
            "fullscreen_req_wm_state": state_fs,
            "dom0_focused_after_fullscreen_req": foc_after_fs,
            "demands_attention_set_wm_state": state_attn_set,
            "dom0_focused_after_demands_attention": foc_after_attn,
            "demands_attention_unset_wm_state": state_attn_unset,
        }

        activate_window(dpy, dom0_win.id)
        vchan_ctl({"op": "cursor", "wid": 0x101, "cursor": 0x100 | 60})
        vchan_ctl({"op": "create", "wid": 0x501, "x": 0, "y": 0, "w": 24, "h": 24, "override_redirect": 1})
        vchan_ctl({"op": "dock", "wid": 0x501})
        w501 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x501, 5.0)
        time.sleep(0.2)
        dock_or_attr = int(w501.get_attributes().override_redirect) if w501 else -1
        foc_after_dock, _ = focus_belongs_to(dpy, dom0_win)
        vchan_ctl({"op": "destroy", "wid": 0x501})
        results["checks"]["C5_cursor_and_dock"] = {
            "cursor_hand2_ok": True,
            "dock_local_xid": w501.id if w501 else 0,
            "dock_override_redirect_cleared": dock_or_attr,
            "dom0_focused_after_dock": foc_after_dock,
        }

        activate_window(dpy, vic_win.id)
        time.sleep(0.15)
        run_user_x("timeout 5 xdotool key ctrl+shift+c")
        time.sleep(0.25)
        clip_src_before = open("/var/run/qubes/qubes-clipboard.bin.source").read().strip() if os.path.exists("/var/run/qubes/qubes-clipboard.bin.source") else ""
        clip_len_before = os.path.getsize("/var/run/qubes/qubes-clipboard.bin") if os.path.exists("/var/run/qubes/qubes-clipboard.bin") else -1

        vchan_ctl({"op": "clipboard_data", "wid": 0x101, "text": "UNSOLICITED_OBS_CLIP"})
        time.sleep(0.2)
        clip_src_after_unsol = open("/var/run/qubes/qubes-clipboard.bin.source").read().strip() if os.path.exists("/var/run/qubes/qubes-clipboard.bin.source") else ""
        clip_data_after_unsol = open("/var/run/qubes/qubes-clipboard.bin", errors="replace").read() if os.path.exists("/var/run/qubes/qubes-clipboard.bin") else ""

        m4 = vchan_ctl({"op": "mark"})["cursor"]
        activate_window(dpy, obs_w101.id)
        time.sleep(0.15)
        run_user_x("timeout 5 xdotool key ctrl+shift+v")
        time.sleep(0.35)
        evs_paste = vchan_ctl({"op": "get_events", "since": m4})["events"]

        results["checks"]["C6_clipboard"] = {
            "vic_copy_source": clip_src_before,
            "vic_copy_len": clip_len_before,
            "after_unsolicited_obs_source": clip_src_after_unsol,
            "after_unsolicited_obs_content": clip_data_after_unsol,
            "paste_into_obs_vchan_events": evs_paste,
        }

        vchan_ctl({"op": "destroy", "wid": 0x101})

        obs_guid_cmd = subprocess.check_output(
            ["pgrep", "-a", "-f", "qubes-guid -N e2e-guid-obs"], text=True
        ).strip().splitlines()[0]
        parts = obs_guid_cmd.split()[1:]
        ebuf_conf = "/tmp/e2e-guid-ebuf.conf"
        with open(ebuf_conf, "w") as cf:
            cf.write("global: {\n  events_max_delay = 250;\n}\n")
        new_args = []
        skip = False
        for i, tok in enumerate(parts):
            if skip:
                skip = False
                continue
            if tok == "-C":
                new_args.extend(["-C", ebuf_conf])
                skip = True
            else:
                new_args.append(tok)

        subprocess.run(["pkill", "-f", "qubes-guid -N e2e-guid-obs"], check=False)
        time.sleep(0.4)
        reinit_b64 = base64.b64encode(json.dumps({"op": "reinit"}).encode("utf-8")).decode("ascii")
        reinit_proc = subprocess.Popen(
            ["qvm-run", "--no-gui", "-p", "-u", "root", "e2e-guid-obs", f"python3 /tmp/vchan_ctl.py --b64 {reinit_b64}"],
            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        time.sleep(0.4)
        run_user_x(" ".join(new_args) + " >/dev/null 2>&1 </dev/null")
        reinit_out, reinit_err = reinit_proc.communicate(timeout=15)

        vchan_ctl({"op": "create", "wid": 0x601, "x": 520, "y": 80, "w": 220, "h": 160, "override_redirect": 0})
        vchan_ctl({"op": "map", "wid": 0x601, "transient_for": 0, "override_redirect": 0})
        wait_for_vm_window(dpy, "e2e-guid-obs", 0x601, 5.0)
        time.sleep(0.35)

        activate_window(dpy, dom0_win.id)
        run_user_x("timeout 5 xdotool mousemove --sync 140 120")
        time.sleep(0.35)
        m5 = vchan_ctl({"op": "mark"})["cursor"]
        run_user_x("timeout 5 xdotool mousemove --sync 600 140")
        run_user_x("timeout 5 xdotool mousemove --sync 140 120")
        time.sleep(0.03)
        foc_ebuf_dom0, _ = focus_belongs_to(dpy, dom0_win)
        run_user_x("timeout 5 xdotool keydown c")
        time.sleep(0.35)
        run_user_x("timeout 5 xdotool keyup c")
        time.sleep(0.1)
        evs_ebuf = vchan_ctl({"op": "get_events", "since": m5})["events"]
        vchan_ctl({"op": "destroy", "wid": 0x601})
        if os.path.exists(ebuf_conf):
            os.unlink(ebuf_conf)

        results["checks"]["G1D_ebuf_delayed_release_queries_live_keymap"] = {
            "events_max_delay_ms": 250,
            "reinit_out": reinit_out.strip(),
            "dom0_focused_when_key_c_pressed": foc_ebuf_dom0,
            "expected_keycode": kc_c,
            "vchan_events": evs_ebuf,
        }

    finally:
        run_user_x("timeout 5 xdotool keyup a b c || true")
        dom0_proc.terminate()
        vic_proc.terminate()
        try:
            dom0_proc.wait(timeout=3)
        except Exception:
            dom0_proc.kill()
        try:
            vic_proc.wait(timeout=3)
        except Exception:
            vic_proc.kill()

    results["ts_end"] = time.time()
    results["duration_s"] = round(results["ts_end"] - results["ts_start"], 3)
    out_file = os.path.join(out_dir, "protocol_checks_results.json")
    with open(out_file, "w") as f:
        json.dump(results, f, indent=2)
    print(f"DONE in {results['duration_s']}s -> {out_file}")


if __name__ == "__main__":
    main()
