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
                if decode_prop8(p_vm.value) == vmname and len(p_wid.value) > 0 and int(p_wid.value[0]) == int(remote_wid):
                    return w
            stack.extend(w.query_tree().children)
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


def win_center_root(dpy, w):
    dpy.sync()
    g = w.get_geometry()
    t = w.translate_coords(dpy.screen().root, g.width // 2, g.height // 2)
    return int(t.x), int(t.y), int(g.width), int(g.height)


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


def activate_window(dpy, win_id):
    run_user_x(f"timeout 5 xdotool windowactivate --sync {win_id}")
    time.sleep(0.15)
    dpy.sync()


def restart_obs_guid(conf_path=None):
    base_cmd = (
        "/usr/bin/qubes-guid -N e2e-guid-obs -c 0xcc0000 "
        "-i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q "
        f"-C {conf_path or '/var/run/qubes/guid-conf.21'} -d 21"
    )
    subprocess.run(["pkill", "-f", "qubes-guid -N e2e-guid-obs"], check=False)
    time.sleep(0.4)
    reinit_b64 = base64.b64encode(json.dumps({"op": "reinit"}).encode("utf-8")).decode("ascii")
    reinit_proc = subprocess.Popen(
        ["qvm-run", "--no-gui", "-p", "-u", "root", "e2e-guid-obs", f"python3 /tmp/vchan_ctl.py --b64 {reinit_b64}"],
        stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    time.sleep(0.4)
    run_user_x(base_cmd + " >/dev/null 2>&1 </dev/null")
    out, err = reinit_proc.communicate(timeout=15)
    return out.strip()


def main():
    out_dir = sys.argv[1]
    os.makedirs(out_dir, exist_ok=True)
    results = {"checks": {}, "ts_start": time.time()}

    os.environ["DISPLAY"] = ":0"
    os.environ["XAUTHORITY"] = "/run/lightdm/user/xauthority"

    run_user_x("timeout 5 xfce4-screensaver-command --deactivate || true")
    run_user_x("timeout 5 xfce4-screensaver-command --poke || true")
    run_user_x("timeout 5 xset s reset; timeout 5 xset dpms force on || true")

    reinit_stock = restart_obs_guid("/var/run/qubes/guid-conf.21")

    dpy = display.Display(":0")
    kc_a = int(dpy.keysym_to_keycode(XK.XK_a))
    kc_b = int(dpy.keysym_to_keycode(XK.XK_b))
    kc_c = int(dpy.keysym_to_keycode(XK.XK_c))
    results["env"] = {
        "hostname": subprocess.check_output(["hostname"], text=True).strip(),
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "ksm_run": open("/sys/kernel/mm/ksm/run").read().strip(),
        "reinit_stock": reinit_stock,
        "keycode_a": kc_a,
        "keycode_b": kc_b,
        "keycode_c": kc_c,
    }

    dom0_proc = subprocess.Popen(
        [
            "su", "-", "user", "-c",
            "DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority "
            "python3 /tmp/e2e-guid-x11_target_win.py DOM0_CHECK_P2 40 40 /tmp/dom0_target_p2.jsonl"
        ],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )

    try:
        dom0_win = wait_for_title(dpy, "DOM0_CHECK_P2", 8.0)
        if not dom0_win:
            raise RuntimeError("DOM0_CHECK_P2 missing")
        d_cx, d_cy, d_w, d_h = win_center_root(dpy, dom0_win)

        vchan_ctl({"op": "create", "wid": 0x701, "x": 520, "y": 80, "w": 220, "h": 160, "override_redirect": 0})
        vchan_ctl({"op": "map", "wid": 0x701, "transient_for": 0, "override_redirect": 0})
        w701 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x701, 5.0)
        time.sleep(0.25)
        run_user_x(f"timeout 5 xdotool windowmove --sync {w701.id} 520 80")
        time.sleep(0.15)
        o_cx, o_cy, o_w, o_h = win_center_root(dpy, w701)

        activate_window(dpy, dom0_win.id)
        run_user_x(f"timeout 5 xdotool mousemove --sync {d_cx} {d_cy}")
        foc_pre, _ = focus_belongs_to(dpy, dom0_win)
        m0 = vchan_ctl({"op": "mark"})["cursor"]
        run_user_x("timeout 5 xdotool keydown a")
        time.sleep(0.08)
        run_user_x(f"timeout 5 xdotool mousemove --sync {o_cx} {o_cy}")
        time.sleep(0.12)
        foc_mid, foc_mid_id = focus_belongs_to(dpy, dom0_win)
        run_user_x("timeout 5 xdotool keyup a")
        time.sleep(0.08)
        evs_g1a = vchan_ctl({"op": "get_events", "since": m0})["events"]
        results["checks"]["G1A_unfocused_managed_enter_actual_coords"] = {
            "dom0_center": [d_cx, d_cy],
            "obs_center": [o_cx, o_cy, o_w, o_h],
            "dom0_focused_before": foc_pre,
            "dom0_focused_during": foc_mid,
            "focus_xid_during": foc_mid_id,
            "expected_keycode": kc_a,
            "vchan_events": evs_g1a,
        }

        activate_window(dpy, dom0_win.id)
        run_user_x(f"timeout 5 xdotool mousemove --sync {d_cx} {d_cy}")
        time.sleep(0.1)
        m1 = vchan_ctl({"op": "mark"})["cursor"]
        run_user_x("timeout 5 xdotool keydown a")
        time.sleep(0.08)
        activate_window(dpy, w701.id)
        run_user_x("timeout 5 xdotool keyup a")
        time.sleep(0.08)
        evs_g1d = vchan_ctl({"op": "get_events", "since": m1})["events"]
        results["checks"]["G1D_focusin_carries_prior_dom0_held_key"] = {
            "expected_keycode": kc_a,
            "vchan_events": evs_g1d,
        }

        activate_window(dpy, dom0_win.id)
        px, py = 700, 500
        run_user_x(f"timeout 5 xdotool mousemove --sync {px} {py}")
        vchan_ctl({"op": "create", "wid": 0x702, "x": px + 40, "y": py + 40, "w": 16, "h": 16, "override_redirect": 1})
        vchan_ctl({"op": "map", "wid": 0x702, "transient_for": 0, "override_redirect": 1})
        time.sleep(0.1)
        m2 = vchan_ctl({"op": "mark"})["cursor"]
        run_user_x("timeout 5 xdotool keydown a")
        time.sleep(0.06)
        vchan_ctl({"op": "configure", "wid": 0x702, "x": px - 4, "y": py - 4, "w": 16, "h": 16, "override_redirect": 1})
        time.sleep(0.08)
        foc_k1, _ = focus_belongs_to(dpy, dom0_win)
        run_user_x("timeout 5 xdotool keyup a")
        vchan_ctl({"op": "configure", "wid": 0x702, "x": px + 40, "y": py + 40, "w": 16, "h": 16, "override_redirect": 1})
        time.sleep(0.06)
        run_user_x("timeout 5 xdotool keydown b")
        time.sleep(0.06)
        vchan_ctl({"op": "configure", "wid": 0x702, "x": px - 4, "y": py - 4, "w": 16, "h": 16, "override_redirect": 1})
        time.sleep(0.08)
        foc_k2, _ = focus_belongs_to(dpy, dom0_win)
        run_user_x("timeout 5 xdotool keyup b")
        vchan_ctl({"op": "destroy", "wid": 0x702})
        time.sleep(0.08)
        evs_g1f = vchan_ctl({"op": "get_events", "since": m2})["events"]
        results["checks"]["G1F_configure_reentry_two_keys_stationary_pointer"] = {
            "stationary_pointer": [px, py],
            "dom0_focused_key1": foc_k1,
            "dom0_focused_key2": foc_k2,
            "expected_keycodes": [kc_a, kc_b],
            "vchan_events": evs_g1f,
        }

        vchan_ctl({"op": "destroy", "wid": 0x701})

        ebuf_conf = "/tmp/e2e-guid-ebuf-p2.conf"
        with open(ebuf_conf, "w") as cf:
            cf.write("global: {\n  events_max_delay = 400;\n}\n")
        reinit_ebuf = restart_obs_guid(ebuf_conf)

        vchan_ctl({"op": "create", "wid": 0x703, "x": 520, "y": 80, "w": 220, "h": 160, "override_redirect": 0})
        vchan_ctl({"op": "map", "wid": 0x703, "transient_for": 0, "override_redirect": 0})
        w703 = wait_for_vm_window(dpy, "e2e-guid-obs", 0x703, 5.0)
        time.sleep(0.25)
        run_user_x(f"timeout 5 xdotool windowmove --sync {w703.id} 520 80")
        time.sleep(0.45)
        e_cx, e_cy, _, _ = win_center_root(dpy, w703)

        ebuf_trials = []
        for trial in range(5):
            activate_window(dpy, dom0_win.id)
            run_user_x(f"timeout 5 xdotool mousemove --sync {d_cx} {d_cy}")
            time.sleep(0.45)
            mt = vchan_ctl({"op": "mark"})["cursor"]
            run_user_x(f"timeout 5 xdotool mousemove --sync {e_cx} {e_cy}")
            run_user_x(f"timeout 5 xdotool mousemove --sync {d_cx} {d_cy}")
            run_user_x("timeout 5 xdotool keydown c")
            time.sleep(0.48)
            run_user_x("timeout 5 xdotool keyup c")
            time.sleep(0.08)
            evs_t = vchan_ctl({"op": "get_events", "since": mt})["events"]
            saw_c = any(
                ev["name"] == "MSG_KEYMAP_NOTIFY" and kc_c in ev.get("info", {}).get("keys_down", [])
                for ev in evs_t
            )
            ebuf_trials.append({"trial": trial, "saw_keycode_c": saw_c, "events": evs_t})
            if saw_c:
                break

        vchan_ctl({"op": "destroy", "wid": 0x703})
        if os.path.exists(ebuf_conf):
            os.unlink(ebuf_conf)
        restart_obs_guid("/var/run/qubes/guid-conf.21")

        results["checks"]["G1E_ebuf_delayed_release_queries_live_keymap"] = {
            "events_max_delay_ms": 400,
            "reinit_ebuf": reinit_ebuf,
            "obs_center": [e_cx, e_cy],
            "expected_keycode": kc_c,
            "trials": ebuf_trials,
        }

    finally:
        run_user_x("timeout 5 xdotool keyup a b c || true")
        dom0_proc.terminate()
        try:
            dom0_proc.wait(timeout=3)
        except Exception:
            dom0_proc.kill()

    results["ts_end"] = time.time()
    results["duration_s"] = round(results["ts_end"] - results["ts_start"], 3)
    out_file = os.path.join(out_dir, "protocol_checks_part2.json")
    with open(out_file, "w") as f:
        json.dump(results, f, indent=2)
    print(f"DONE part2 in {results['duration_s']}s -> {out_file}")


if __name__ == "__main__":
    main()
