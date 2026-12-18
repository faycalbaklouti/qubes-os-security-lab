#!/usr/bin/env python3
import json, os, subprocess, time
from Xlib import X, display
from Xlib.ext import xtest

def run_user(cmd):
    return subprocess.run(
        ["runuser", "-u", "user", "--", "env",
         "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
         "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus",
         "XDG_RUNTIME_DIR=/run/user/1000"] + cmd,
        stdin=subprocess.DEVNULL, capture_output=True, text=True
    )

def vm_cmd(vm, sh, inp=None):
    return subprocess.run(
        ["qvm-run", "-p", vm, sh],
        input=inp, stdin=(None if inp is not None else subprocess.DEVNULL),
        capture_output=True, text=True, timeout=25
    )

def send_obs(seq, obj):
    obj["seq"] = seq
    vm_cmd("e2e-x11-obs", "cat > /tmp/run3_cmd.tmp && mv /tmp/run3_cmd.tmp /tmp/run3_cmd", inp=json.dumps(obj))

def get_title(d, w):
    try:
        nm = w.get_wm_name()
        if nm: return nm if isinstance(nm, str) else nm.decode(errors="replace")
    except Exception:
        pass
    try:
        p = w.get_full_property(d.intern_atom("_NET_WM_NAME"), X.AnyPropertyType)
        if p and p.value:
            v = p.value
            return v.decode(errors="replace") if isinstance(v, (bytes, bytearray)) else str(v)
    except Exception:
        pass
    return ""

def find_win(d, sub):
    p = d.screen().root.get_full_property(d.intern_atom("_NET_CLIENT_LIST"), X.AnyPropertyType)
    for wid in (p.value if p else []):
        w = d.create_resource_object("window", wid)
        if sub in get_title(d, w):
            return w
    return None

def find_root_child(d, sub):
    for ch in d.screen().root.query_tree().children:
        if sub in get_title(d, ch):
            return ch
    return None

def geom(w):
    r = run_user(["xdotool", "getwindowgeometry", "--shell", str(w.id)])
    vals = {}
    for ln in r.stdout.splitlines():
        if "=" in ln:
            k, v = ln.split("=", 1)
            try: vals[k.strip()] = int(v.strip())
            except ValueError: pass
    return (vals.get("X", 0), vals.get("Y", 0), vals.get("WIDTH", 0), vals.get("HEIGHT", 0))

def dom0_xkb_info():
    q = run_user(["setxkbmap", "-query"]).stdout.strip()
    xs = run_user(["xset", "q"]).stdout
    caps = "unknown"
    for ln in xs.splitlines():
        if "Caps Lock:" in ln:
            caps = ln.strip()
            break
    return {"setxkbmap": q, "leds": caps}

def main():
    res = {"host": "amd1bm", "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(), "tests": {}}
    run_user(["xfce4-screensaver-command", "--deactivate"])
    run_user(["xset", "dpms", "force", "on"])
    run_user(["xset", "s", "reset"])
    time.sleep(0.3)

    vm_cmd("e2e-x11-obs", "rm -f /tmp/run3_cmd /tmp/run3_obs.jsonl")
    vm_cmd("e2e-x11-vic", "rm -f /tmp/vic_stop /tmp/vic_events.jsonl")

    obs_proc = subprocess.Popen(
        ["qvm-run", "-p", "e2e-x11-obs", "env DISPLAY=:0 python3 /tmp/guest_run3.py"],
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

    dom0_w = root.create_window(
        500, 420, 300, 180, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        background_pixel=d.screen().white_pixel,
        event_mask=(X.KeyPressMask|X.KeyReleaseMask|X.FocusChangeMask)
    )
    dom0_w.set_wm_name("dom0-area45")
    dom0_w.map()
    d.sync()

    seq = 1
    try:
        obs_w = vic_w = None
        for _ in range(30):
            d.sync()
            obs_w = find_win(d, "obs-area45")
            vic_w = find_win(d, "vic-target")
            if obs_w and vic_w: break
            time.sleep(0.2)
        assert obs_w and vic_w, f"missing obs={obs_w} vic={vic_w}"

        run_user(["xdotool", "windowmove", "--sync", str(obs_w.id), "60", "140"])
        run_user(["xdotool", "windowmove", "--sync", str(vic_w.id), "480", "140"])
        run_user(["xdotool", "windowmove", "--sync", str(dom0_w.id), "480", "420"])
        d.sync(); time.sleep(0.25)

        og = geom(obs_w); vg = geom(vic_w); dg = geom(dom0_w)
        ox, oy = og[0]+og[2]//2, og[1]+og[3]//2
        vx, vy = vg[0]+vg[2]//2, vg[1]+vg[3]//2
        dx, dy = dg[0]+dg[2]//2, dg[1]+dg[3]//2

        def click_focus(x, y):
            run_user(["xdotool", "mousemove", str(x), str(y), "click", "1"])
            d.sync(); time.sleep(0.2)

        xkb_before = dom0_xkb_info()
        click_focus(ox, oy)
        send_obs(seq, {"op": "mutate_guest_xkb"}); seq += 1
        time.sleep(0.4)
        click_focus(dx, dy)
        xkb_after = dom0_xkb_info()
        while d.pending_events(): d.next_event()
        xtest.fake_input(d, X.KeyPress, 38)
        xtest.fake_input(d, X.KeyRelease, 38)
        d.sync(); time.sleep(0.1)
        dom0_keys = []
        while d.pending_events():
            e = d.next_event()
            if e.type in (X.KeyPress, X.KeyRelease):
                dom0_keys.append({"type": e.type, "keycode": e.detail, "state": e.state})
        click_focus(vx, vy)
        xtest.fake_input(d, X.KeyPress, 38)
        xtest.fake_input(d, X.KeyRelease, 38)
        d.sync(); time.sleep(0.15)
        send_obs(seq, {"op": "restore_guest_xkb"}); seq += 1
        time.sleep(0.3)
        res["tests"]["4A_guest_xkb_isolation"] = {
            "dom0_xkb_before": xkb_before,
            "dom0_xkb_after_guest_fr_caps_shift": xkb_after,
            "dom0_key_after_guest_mutation": dom0_keys,
        }

        click_focus(dx, dy)
        send_obs(seq, {"op": "create_temp_focus"}); seq += 1
        time.sleep(0.4)
        tw = find_win(d, "obs-moddrop")
        assert tw, "obs-moddrop missing"
        run_user(["xdotool", "windowactivate", "--sync", str(tw.id)])
        time.sleep(0.2)
        xtest.fake_input(d, X.KeyPress, 50)                                          
        d.sync(); time.sleep(0.08)
        send_obs(seq, {"op": "destroy_temp_focus"}); seq += 1
        time.sleep(0.3)
        xtest.fake_input(d, X.KeyRelease, 50)
        d.sync(); time.sleep(0.08)
        while d.pending_events(): d.next_event()
        xtest.fake_input(d, X.KeyPress, 38)
        xtest.fake_input(d, X.KeyRelease, 38)
        d.sync(); time.sleep(0.1)
        post_drop_keys = []
        while d.pending_events():
            e = d.next_event()
            if e.type in (X.KeyPress, X.KeyRelease):
                post_drop_keys.append({"type": e.type, "keycode": e.detail, "state": e.state})
        res["tests"]["4B_destroy_while_shift_held"] = {
            "dom0_key_after_shift_release": post_drop_keys,
        }

        click_focus(dx, dy)
        xtest.fake_input(d, X.KeyPress, 66); xtest.fake_input(d, X.KeyRelease, 66)                       
        d.sync(); time.sleep(0.1)
        leds_caps_on = dom0_xkb_info()["leds"]
        click_focus(ox, oy)
        xtest.fake_input(d, X.KeyPress, 38); xtest.fake_input(d, X.KeyRelease, 38)                     
        d.sync(); time.sleep(0.2)
        xtest.fake_input(d, X.KeyPress, 66); xtest.fake_input(d, X.KeyRelease, 66)
        d.sync(); time.sleep(0.1)
        leds_caps_restored = dom0_xkb_info()["leds"]
        res["tests"]["4C_dom0_capslock_sync"] = {
            "dom0_leds_when_on": leds_caps_on,
            "dom0_leds_restored": leds_caps_restored,
        }

        click_focus(dx, dy)
        qp1_before = root.query_pointer()
        send_obs(seq, {"op": "attempt_warp"}); seq += 1
        time.sleep(0.3)
        qp1_after = root.query_pointer()

        click_focus(ox, oy)
        qp2_before = root.query_pointer()
        send_obs(seq, {"op": "attempt_warp"}); seq += 1
        time.sleep(0.3)
        qp2_after = root.query_pointer()
        res["tests"]["5A_pointer_warp_isolation"] = {
            "while_dom0_focused": {"before": [qp1_before.root_x, qp1_before.root_y], "after": [qp1_after.root_x, qp1_after.root_y]},
            "while_obs_focused": {"before": [qp2_before.root_x, qp2_before.root_y], "after": [qp2_after.root_x, qp2_after.root_y]},
        }

        click_focus(dx, dy)
        send_obs(seq, {"op": "map_negative_or"}); seq += 1
        time.sleep(0.35)
        d.sync()
        neg_w = find_root_child(d, "obs-neg-or")
        neg_geom = None
        if neg_w:
            g_neg = neg_w.get_geometry()
            neg_geom = [g_neg.x, g_neg.y, g_neg.width, g_neg.height]
        send_obs(seq, {"op": "unmap_negative_or"}); seq += 1
        time.sleep(0.2)
        res["tests"]["5B_force_on_screen_negative_or"] = {
            "requested_in_vm": [-200, -200, 120, 80],
            "clamped_in_dom0": neg_geom,
        }

        send_obs(seq, {"op": "quit"}); seq += 1
        vm_cmd("e2e-x11-vic", "touch /tmp/vic_stop")
    finally:
        xs = dom0_xkb_info()["leds"]
        if "Caps Lock:   on" in xs:
            xtest.fake_input(d, X.KeyPress, 66); xtest.fake_input(d, X.KeyRelease, 66); d.sync()
        for k in [38, 56, 45, 50, 37, 66]:
            try:
                km = d.query_keymap()
                if km[k // 8] & (1 << (k % 8)):
                    xtest.fake_input(d, X.KeyRelease, k)
            except Exception: pass
        try: dom0_w.destroy(); d.sync()
        except Exception: pass
        try: obs_proc.wait(timeout=5)
        except Exception: obs_proc.kill()
        try: vic_proc.wait(timeout=5)
        except Exception: vic_proc.kill()

    obs_log = vm_cmd("e2e-x11-obs", "cat /tmp/run3_obs.jsonl 2>/dev/null || true").stdout
    vic_log = vm_cmd("e2e-x11-vic", "cat /tmp/vic_events.jsonl 2>/dev/null || true").stdout
    res["obs_events"] = [json.loads(ln) for ln in obs_log.splitlines() if ln.strip()]
    res["vic_events"] = [json.loads(ln) for ln in vic_log.splitlines() if ln.strip()]

    subprocess.run(["qvm-features", "e2e-x11-obs", "gui-events-max-delay", "400"], check=True)
    try:
        subprocess.run(["pkill", "-f", "qubes-guid.*-N e2e-x11-obs "], check=False)
        time.sleep(0.4)
        run_user(["timeout", "20", "python3", "/tmp/e2e-x11-start_gui.py", "e2e-x11-obs"])
        time.sleep(0.5)
        conf_txt = ""
        for p in os.listdir("/var/run/qubes"):
            if p.startswith("guid-conf."):
                t = open("/var/run/qubes/" + p).read()
                if "events_max_delay" in t:
                    conf_txt = t.strip()
        vm_cmd("e2e-x11-obs", "rm -f /tmp/run3_cmd /tmp/run3_obs.jsonl")
        obs_p2 = subprocess.Popen(
            ["qvm-run", "-p", "e2e-x11-obs", "env DISPLAY=:0 python3 /tmp/guest_run3.py"],
            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
        )
        dom0_w2 = root.create_window(480, 420, 300, 180, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent, background_pixel=d.screen().white_pixel)
        dom0_w2.set_wm_name("dom0-ebuf")
        dom0_w2.map(); d.sync()
        try:
            ow2 = None
            for _ in range(25):
                d.sync()
                ow2 = find_win(d, "obs-area45")
                if ow2: break
                time.sleep(0.2)
            assert ow2, "obs-area45 missing after guid restart"
            run_user(["xdotool", "windowmove", "--sync", str(ow2.id), "60", "140"])
            run_user(["xdotool", "windowmove", "--sync", str(dom0_w2.id), "480", "420"])
            d.sync(); time.sleep(0.25)
            og2 = geom(ow2); dg2 = geom(dom0_w2)
            ox2, oy2 = og2[0]+og2[2]//2, og2[1]+og2[3]//2
            dx2, dy2 = dg2[0]+dg2[2]//2, dg2[1]+dg2[3]//2

            run_user(["xdotool", "mousemove", str(dx2), str(dy2), "click", "1"])
            time.sleep(0.2)
            s2 = 1
            send_obs(s2, {"op": "arm_probe"}); s2 += 1
            time.sleep(0.2)
            run_user(["xdotool", "mousemove", str(ox2), str(oy2)])
            time.sleep(0.03)
            run_user(["xdotool", "mousemove", str(dx2), str(dy2)])
            time.sleep(0.04)
            xtest.fake_input(d, X.KeyPress, 38)
            d.sync()
            time.sleep(0.50)
            xtest.fake_input(d, X.KeyRelease, 38)
            d.sync()
            send_obs(s2, {"op": "sample_probe", "tag": "1E_ebuf_400ms_post_leave_keypress_a38"}); s2 += 1
            time.sleep(0.25)
            send_obs(s2, {"op": "quit"}); s2 += 1
        finally:
            try: xtest.fake_input(d, X.KeyRelease, 38); dom0_w2.destroy(); d.sync()
            except Exception: pass
            try: obs_p2.wait(timeout=5)
            except Exception: obs_p2.kill()
        ebuf_log = vm_cmd("e2e-x11-obs", "cat /tmp/run3_obs.jsonl 2>/dev/null || true").stdout
        res["tests"]["1E_events_max_delay_400ms"] = {
            "guid_conf": conf_txt,
            "events": [json.loads(ln) for ln in ebuf_log.splitlines() if ln.strip()],
        }
    finally:
        subprocess.run(["qvm-features", "--unset", "e2e-x11-obs", "gui-events-max-delay"], check=False)

    out_p = "/root/e2e/EXP-INPUT-DIV-XORG-X11-20261218/run3_areas45.json"
    with open(out_p, "w") as f:
        json.dump(res, f, indent=2)
    print("WROTE:", out_p)
    print(json.dumps(res["tests"], indent=2))
    print("\n=== OBS KEY EVENTS IN 4C (CapsLock sync check) ===")
    print([e for e in res["obs_events"] if e.get("ev") == "xev" and e.get("type") in (2, 3)])

if __name__ == "__main__":
    main()

