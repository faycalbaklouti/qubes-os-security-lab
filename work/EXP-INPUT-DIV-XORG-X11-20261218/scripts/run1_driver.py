#!/usr/bin/env python3
import json, os, subprocess, sys, time
from Xlib import X, display
from Xlib.ext import xtest

def run_user(cmd, check=False):
    return subprocess.run(
        ["runuser", "-u", "user", "--", "env",
         "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
         "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus",
         "XDG_RUNTIME_DIR=/run/user/1000"] + cmd,
        stdin=subprocess.DEVNULL, capture_output=True, text=True, check=check
    )

def vm_cmd(vm, sh, inp=None):
    return subprocess.run(
        ["qvm-run", "-p", vm, sh],
        input=inp,
        stdin=(None if inp is not None else subprocess.DEVNULL),
        capture_output=True, text=True, timeout=25
    )

def obs_send(seq, obj):
    obj["seq"] = seq
    payload = json.dumps(obj)
    vm_cmd("e2e-x11-obs", "cat > /tmp/obs_cmd.tmp && mv /tmp/obs_cmd.tmp /tmp/obs_cmd", inp=payload)

def get_win_title(d, w):
    nm = w.get_wm_name()
    if nm:
        return nm if isinstance(nm, str) else nm.decode(errors="replace")
    a_nm = d.intern_atom("_NET_WM_NAME")
    p = w.get_full_property(a_nm, X.AnyPropertyType)
    if p and p.value:
        v = p.value
        return v.decode(errors="replace") if isinstance(v, (bytes, bytearray)) else str(v)
    return ""

def find_window_by_name(d, substr):
    root = d.screen().root
    net_clients = d.intern_atom("_NET_CLIENT_LIST")
    prop = root.get_full_property(net_clients, X.AnyPropertyType)
    wids = list(prop.value) if prop else []
    for wid in wids:
        w = d.create_resource_object("window", wid)
        try:
            name = get_win_title(d, w)
            if substr in name:
                return w, name
        except Exception:
            pass
    return None, None

def get_win_abs_geom(d, w):
    r = run_user(["xdotool", "getwindowgeometry", "--shell", str(w.id)])
    vals = {}
    for ln in r.stdout.splitlines():
        if "=" in ln:
            k, v = ln.split("=", 1)
            try: vals[k.strip()] = int(v.strip())
            except ValueError: pass
    return (vals["X"], vals["Y"], vals["WIDTH"], vals["HEIGHT"])

def get_focus_info(d):
    f = d.get_input_focus()
    fw = f.focus
    if isinstance(fw, int):
        return {"focus": fw, "revert_to": f.revert_to, "name": str(fw)}
    try:
        nm = get_win_title(d, fw)
    except Exception:
        nm = ""
    try:
        cl = fw.get_wm_class()
    except Exception:
        cl = None
    return {"focus": hex(fw.id), "revert_to": f.revert_to, "name": nm, "wm_class": cl}

def bits_from_km(km, codes=[38, 56, 45, 50, 37, 36]):
    return [kc for kc in codes if km[kc // 8] & (1 << (kc % 8))]

def main():
    results = {"host": "amd1bm", "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(), "tests": {}}
    run_user(["xfce4-screensaver-command", "--deactivate"])
    run_user(["xset", "dpms", "force", "on"])
    run_user(["xset", "s", "reset"])
    run_user(["xfce4-screensaver-command", "--poke"])
    time.sleep(0.5)

    vm_cmd("e2e-x11-obs", "rm -f /tmp/obs_cmd /tmp/obs_events.jsonl")
    vm_cmd("e2e-x11-vic", "rm -f /tmp/vic_stop /tmp/vic_events.jsonl")

    obs_proc = subprocess.Popen(
        ["qvm-run", "-p", "e2e-x11-obs", "env DISPLAY=:0 python3 /tmp/obs_probe.py"],
        stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
    )
    vic_proc = subprocess.Popen(
        ["qvm-run", "-p", "e2e-x11-vic", "env DISPLAY=:0 python3 /tmp/vic_target.py"],
        stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
    )

    os.environ["DISPLAY"] = ":0"
    os.environ["XAUTHORITY"] = "/run/lightdm/root/:0"
    d = display.Display(":0")
    root = d.screen().root

    dom0_win = root.create_window(
        460, 400, 300, 180, 0,
        d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        background_pixel=d.screen().white_pixel,
        event_mask=(X.FocusChangeMask | X.KeyPressMask | X.KeyReleaseMask),
    )
    dom0_win.set_wm_name("dom0-secret-target")
    dom0_win.map()
    d.sync()

    try:
        obs_w = vic_w = None
        for _ in range(30):
            d.sync()
            obs_w, obs_name = find_window_by_name(d, "obs-normal")
            vic_w, vic_name = find_window_by_name(d, "vic-target")
            if obs_w and vic_w:
                break
            time.sleep(0.2)

        if not (obs_w and vic_w):
            obs_proc.terminate(); vic_proc.terminate()
            o_out, o_err = obs_proc.communicate(timeout=5)
            v_out, v_err = vic_proc.communicate(timeout=5)
            raise RuntimeError(f"windows missing: obs={obs_w} vic={vic_w}\nobs={o_out}/{o_err}\nvic={v_out}/{v_err}")

        run_user(["xdotool", "windowmove", "--sync", str(obs_w.id), "50", "120"])
        run_user(["xdotool", "windowmove", "--sync", str(vic_w.id), "460", "120"])
        run_user(["xdotool", "windowmove", "--sync", str(dom0_win.id), "460", "400"])
        d.sync()
        time.sleep(0.3)

        og = get_win_abs_geom(d, obs_w)
        vg = get_win_abs_geom(d, vic_w)
        dg = get_win_abs_geom(d, dom0_win)
        results["windows_placed"] = {
            "obs": {"id": hex(obs_w.id), "name": obs_name, "geom": og},
            "vic": {"id": hex(vic_w.id), "name": vic_name, "geom": vg},
            "dom0": {"id": hex(dom0_win.id), "name": "dom0-secret-target", "geom": dg},
        }

        ox, oy = og[0] + og[2] // 2, og[1] + og[3] // 2
        vx, vy = vg[0] + vg[2] // 2, vg[1] + vg[3] // 2
        dx, dy = dg[0] + dg[2] // 2, dg[1] + dg[3] // 2

        seq = 1
        def focus_win(x, y):
            run_user(["xdotool", "mousemove", "--sync", str(x), str(y), "click", "1"])
            d.sync()
            time.sleep(0.25)

        focus_win(vx, vy)
        obs_send(seq, {"op": "arm"}); seq += 1
        time.sleep(0.2)
        f_before = get_focus_info(d)
        run_user(["xdotool", "mousemove", "--sync", str(ox), str(oy)])
        d.sync()
        time.sleep(0.2)
        f_after = get_focus_info(d)
        obs_send(seq, {"op": "sample", "tag": "1A0_control_no_key_held"}); seq += 1
        time.sleep(0.25)
        obs_send(seq, {"op": "disarm"}); seq += 1
        time.sleep(0.15)
        results["tests"]["1A0_control"] = {"focus_before": f_before, "focus_after": f_after}

        focus_win(vx, vy)
        obs_send(seq, {"op": "arm"}); seq += 1
        time.sleep(0.2)
        xtest.fake_input(d, X.KeyPress, 38)                    
        d.sync()
        time.sleep(0.08)
        dom0_km = bits_from_km(d.query_keymap())
        f_before = get_focus_info(d)
        run_user(["xdotool", "mousemove", "--sync", str(ox), str(oy)])
        d.sync()
        time.sleep(0.2)
        f_after = get_focus_info(d)
        obs_send(seq, {"op": "sample", "tag": "1A1_vic_focused_hold_a38"}); seq += 1
        time.sleep(0.25)
        xtest.fake_input(d, X.KeyRelease, 38)
        d.sync()
        obs_send(seq, {"op": "disarm"}); seq += 1
        time.sleep(0.15)
        results["tests"]["1A1_vic_hold_a38"] = {"dom0_km": dom0_km, "focus_before": f_before, "focus_after": f_after}

        focus_win(dx, dy)
        obs_send(seq, {"op": "arm"}); seq += 1
        time.sleep(0.2)
        xtest.fake_input(d, X.KeyPress, 50)           
        xtest.fake_input(d, X.KeyPress, 45)     
        d.sync()
        time.sleep(0.08)
        dom0_km = bits_from_km(d.query_keymap())
        f_before = get_focus_info(d)
        run_user(["xdotool", "mousemove", "--sync", str(ox), str(oy)])
        d.sync()
        time.sleep(0.2)
        f_after = get_focus_info(d)
        obs_send(seq, {"op": "sample", "tag": "1A2_dom0_focused_hold_shift50_k45"}); seq += 1
        time.sleep(0.25)
        xtest.fake_input(d, X.KeyRelease, 45)
        xtest.fake_input(d, X.KeyRelease, 50)
        d.sync()
        obs_send(seq, {"op": "disarm"}); seq += 1
        time.sleep(0.15)
        results["tests"]["1A2_dom0_hold_shift_k"] = {"dom0_km": dom0_km, "focus_before": f_before, "focus_after": f_after}

        focus_win(vx, vy)
        t1b = []
        for label, kc in [("1B_control_none", None), ("1B_hold_a38", 38), ("1B_hold_b56", 56), ("1B_hold_k45", 45)]:
            if kc is not None:
                xtest.fake_input(d, X.KeyPress, kc)
                d.sync()
                time.sleep(0.06)
            f_pre = get_focus_info(d)
            km_pre = bits_from_km(d.query_keymap())
            obs_send(seq, {"op": "or_cycle", "x": vx, "y": vy, "tag": label}); seq += 1
            time.sleep(0.55)
            f_post = get_focus_info(d)
            if kc is not None:
                xtest.fake_input(d, X.KeyRelease, kc)
                d.sync()
                time.sleep(0.08)
            t1b.append({"label": label, "dom0_km": km_pre, "focus_pre": f_pre, "focus_post": f_post})
        results["tests"]["1B_stationary_pointer_or"] = t1b

        focus_win(dx, dy)
        t1b_dom0 = []
        for label, kc in [("1B_dom0_control_none", None), ("1B_dom0_hold_a38", 38), ("1B_dom0_hold_ctrl37", 37)]:
            if kc is not None:
                xtest.fake_input(d, X.KeyPress, kc)
                d.sync()
                time.sleep(0.06)
            f_pre = get_focus_info(d)
            km_pre = bits_from_km(d.query_keymap())
            obs_send(seq, {"op": "or_cycle", "x": dx, "y": dy, "tag": label}); seq += 1
            time.sleep(0.55)
            f_post = get_focus_info(d)
            if kc is not None:
                xtest.fake_input(d, X.KeyRelease, kc)
                d.sync()
                time.sleep(0.08)
            t1b_dom0.append({"label": label, "dom0_km": km_pre, "focus_pre": f_pre, "focus_post": f_post})
        results["tests"]["1B_dom0_stationary_pointer_or"] = t1b_dom0

        focus_win(vx, vy)
        obs_send(seq, {"op": "arm"}); seq += 1
        time.sleep(0.2)
        xtest.fake_input(d, X.KeyPress, 56)       
        d.sync()
        time.sleep(0.08)
        run_user(["xdotool", "windowactivate", "--sync", str(obs_w.id)])
        d.sync()
        time.sleep(0.25)
        f_after = get_focus_info(d)
        obs_send(seq, {"op": "sample", "tag": "1C1_focusin_hold_b56"}); seq += 1
        time.sleep(0.25)
        xtest.fake_input(d, X.KeyRelease, 56)
        d.sync()
        obs_send(seq, {"op": "disarm"}); seq += 1
        time.sleep(0.15)
        results["tests"]["1C1_focusin"] = {"focus_after": f_after}

        focus_win(vx, vy)
        run_user(["xdotool", "mousemove", "--sync", str(ox), str(oy)])
        d.sync()
        time.sleep(0.2)
        run_user(["xfce4-screensaver-command", "--lock"])
        time.sleep(1.5)
        f_locked = get_focus_info(d)
        xtest.fake_input(d, X.KeyPress, 45)
        d.sync()
        time.sleep(0.1)
        km_during_lock = bits_from_km(d.query_keymap())
        obs_send(seq, {"op": "or_cycle", "x": ox, "y": oy, "tag": "1C2_while_locked_or_attempt"}); seq += 1
        time.sleep(0.55)
        xtest.fake_input(d, X.KeyRelease, 45)
        d.sync()
        time.sleep(0.1)
        obs_send(seq, {"op": "arm"}); seq += 1
        time.sleep(0.25)
        xtest.fake_input(d, X.KeyPress, 36)          
        d.sync()
        time.sleep(0.08)
        run_user(["xfce4-screensaver-command", "--deactivate"])
        time.sleep(0.6)
        obs_send(seq, {"op": "sample", "tag": "1C2_unlock_notifyungrab_hold_ret36"}); seq += 1
        time.sleep(0.25)
        xtest.fake_input(d, X.KeyRelease, 36)
        d.sync()
        obs_send(seq, {"op": "disarm"}); seq += 1
        time.sleep(0.15)
        results["tests"]["1C2_screensaver"] = {
            "focus_while_locked": f_locked,
            "dom0_xquerykeymap_while_locked_hold_k45": km_during_lock,
        }

        obs_send(seq, {"op": "quit"}); seq += 1
        vm_cmd("e2e-x11-vic", "touch /tmp/vic_stop")
    finally:
        try: dom0_win.destroy(); d.sync()
        except Exception: pass
        for kc in [38, 56, 45, 50, 37, 36]:
            try:
                km = d.query_keymap()
                if km[kc // 8] & (1 << (kc % 8)):
                    xtest.fake_input(d, X.KeyRelease, kc)
            except Exception:
                pass
        d.sync()
        try: obs_proc.wait(timeout=5)
        except Exception: obs_proc.kill()
        try: vic_proc.wait(timeout=5)
        except Exception: vic_proc.kill()

    obs_log = vm_cmd("e2e-x11-obs", "cat /tmp/obs_events.jsonl 2>/dev/null || true").stdout
    vic_log = vm_cmd("e2e-x11-vic", "cat /tmp/vic_events.jsonl 2>/dev/null || true").stdout
    results["obs_events"] = [json.loads(ln) for ln in obs_log.splitlines() if ln.strip()]
    results["vic_events"] = [json.loads(ln) for ln in vic_log.splitlines() if ln.strip()]

    out_path = "/root/e2e/EXP-INPUT-DIV-XORG-X11-20261218/run1_area1.json"
    with open(out_path, "w") as f:
        json.dump(results, f, indent=2)
    print("WROTE:", out_path)
    print("WINDOWS PLACED:", json.dumps(results["windows_placed"]))
    print("\n=== SUMMARY OF OBSERVER SAMPLES ===")
    for ev in results["obs_events"]:
        if ev.get("ev") == "sample":
            print(f"  [{ev['tag']}] remaining_down={ev['remaining_down']} drained={ev['drained_events']}")
    print("\n=== SCREENSAVER ===")
    print(json.dumps(results["tests"]["1C2_screensaver"], indent=2))
    print("\n=== 1B FOCUS CHECKS (vic + dom0) ===")
    for item in results["tests"]["1B_stationary_pointer_or"] + results["tests"]["1B_dom0_stationary_pointer_or"]:
        print(f"  {item['label']}: dom0_km={item['dom0_km']} pre={item['focus_pre']['name']!r} post={item['focus_post']['name']!r}")
    vk = [e for e in results["vic_events"] if e.get("type") in (2, 3)]
    vf = [e for e in results["vic_events"] if e.get("type") in (9, 10)]
    print(f"\n=== VIC EVENTS: KeyPress/Release={len(vk)}, FocusIn/Out={len(vf)} ===")
    print("  vic focus events:", vf)

if __name__ == "__main__":
    main()

