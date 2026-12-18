#!/usr/bin/env python3
import json, os, subprocess, time
from Xlib import X, Xatom, display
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
    vm_cmd("e2e-x11-obs", "cat > /tmp/run2_cmd.tmp && mv /tmp/run2_cmd.tmp /tmp/run2_cmd", inp=json.dumps(obj))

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
        t = get_title(d, w)
        if sub in t:
            return w, t
    return None, None

def find_any_tree(d, sub):
    a_tray = d.intern_atom("_NET_SYSTEM_TRAY_S0")
    owner = d.get_selection_owner(a_tray)
    stack = [owner] if (owner and owner != X.NONE) else []
    p = d.screen().root.get_full_property(d.intern_atom("_NET_CLIENT_LIST"), X.AnyPropertyType)
    for wid in (p.value if p else []):
        w = d.create_resource_object("window", wid)
        if "panel" in get_title(d, w).lower():
            stack.append(w)
    while stack:
        cur = stack.pop()
        t = get_title(d, cur)
        if sub in t:
            return cur, t
        try:
            ch = cur.query_tree().children
            stack.extend(ch)
        except Exception:
            pass
    return None, None

def geom(w):
    r = run_user(["xdotool", "getwindowgeometry", "--shell", str(w.id)])
    vals = {}
    for ln in r.stdout.splitlines():
        if "=" in ln:
            k, v = ln.split("=", 1)
            try: vals[k.strip()] = int(v.strip())
            except ValueError: pass
    return (vals.get("X", 0), vals.get("Y", 0), vals.get("WIDTH", 0), vals.get("HEIGHT", 0))

def focus_info(d):
    f = d.get_input_focus()
    fw = f.focus
    if isinstance(fw, int):
        return {"id": fw, "revert_to": f.revert_to, "title": str(fw), "class": None}
    cl = None
    try: cl = fw.get_wm_class()
    except Exception: pass
    return {"id": hex(fw.id), "revert_to": f.revert_to, "title": get_title(d, fw), "class": cl}

def main():
    res = {"host": "amd1bm", "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(), "tests": {}}
    run_user(["xfce4-screensaver-command", "--deactivate"])
    run_user(["xset", "dpms", "force", "on"])
    run_user(["xset", "s", "reset"])
    time.sleep(0.4)

    vm_cmd("e2e-x11-obs", "rm -f /tmp/run2_cmd /tmp/run2_obs.jsonl")
    obs_proc = subprocess.Popen(
        ["qvm-run", "-p", "e2e-x11-obs", "env DISPLAY=:0 python3 /tmp/guest_run2.py"],
        stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
    )

    os.environ["DISPLAY"] = ":0"
    os.environ["XAUTHORITY"] = "/run/lightdm/root/:0"
    d = display.Display(":0")
    root = d.screen().root

    dom0_w = root.create_window(
        500, 150, 320, 200, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        background_pixel=d.screen().white_pixel,
        event_mask=(X.FocusChangeMask|X.KeyPressMask|X.KeyReleaseMask|X.ButtonPressMask)
    )
    dom0_w.set_wm_name("dom0-focus-anchor")
    dom0_w.map()
    d.sync()

    seq = 1
    try:
        obs_w1 = None
        for _ in range(30):
            d.sync()
            obs_w1, _ = find_win(d, "obs-w1")
            if obs_w1: break
            time.sleep(0.2)
        assert obs_w1, "obs-w1 did not appear"

        run_user(["xdotool", "windowmove", "--sync", str(obs_w1.id), "60", "140"])
        run_user(["xdotool", "windowmove", "--sync", str(dom0_w.id), "500", "150"])
        d.sync()
        time.sleep(0.3)
        og = geom(obs_w1); dg = geom(dom0_w)
        ox, oy = og[0] + og[2]//2, og[1] + og[3]//2
        dx, dy = dg[0] + dg[2]//2, dg[1] + dg[3]//2

        def click_focus(x, y):
            run_user(["xdotool", "mousemove", str(x), str(y), "click", "1"])
            d.sync()
            time.sleep(0.25)

        click_focus(dx, dy)
        for tag, keys in [("1D_shift50", [50]), ("1D_ctrl37", [37]), ("1D_shift50_ctrl37_a38", [50, 37, 38])]:
            for k in keys: xtest.fake_input(d, X.KeyPress, k)
            d.sync(); time.sleep(0.06)
            send_obs(seq, {"op": "or_cycle", "x": dx, "y": dy, "tag": tag}); seq += 1
            time.sleep(0.5)
            for k in reversed(keys): xtest.fake_input(d, X.KeyRelease, k)
            d.sync(); time.sleep(0.08)

        click_focus(dx, dy)
        grc_kbd = dom0_w.grab_keyboard(False, X.GrabModeAsync, X.GrabModeAsync, X.CurrentTime)
        d.sync()
        xtest.fake_input(d, X.KeyPress, 45)                                         
        d.sync(); time.sleep(0.06)
        dom0_grab_keys = []
        while d.pending_events():
            e = d.next_event()
            if e.type == X.KeyPress: dom0_grab_keys.append(e.detail)
        send_obs(seq, {"op": "or_cycle", "x": dx, "y": dy, "tag": "3B_dom0_XGrabKeyboard_only_hold_k45"}); seq += 1
        time.sleep(0.5)
        xtest.fake_input(d, X.KeyRelease, 45)
        d.ungrab_keyboard(X.CurrentTime)
        d.sync(); time.sleep(0.1)

        grc_kbd2 = dom0_w.grab_keyboard(False, X.GrabModeAsync, X.GrabModeAsync, X.CurrentTime)
        grc_ptr2 = dom0_w.grab_pointer(False, X.ButtonPressMask|X.PointerMotionMask, X.GrabModeAsync, X.GrabModeAsync, X.NONE, X.NONE, X.CurrentTime)
        d.sync()
        xtest.fake_input(d, X.KeyPress, 45)
        d.sync(); time.sleep(0.06)
        send_obs(seq, {"op": "or_cycle", "x": dx, "y": dy, "tag": "3B_dom0_XGrabKbd_AND_Ptr_ownerFalse_hold_k45"}); seq += 1
        time.sleep(0.5)
        xtest.fake_input(d, X.KeyRelease, 45)
        d.ungrab_pointer(X.CurrentTime)
        d.ungrab_keyboard(X.CurrentTime)
        d.sync(); time.sleep(0.1)
        res["tests"]["3B_grabs"] = {
            "kbd_only_grab_rc": grc_kbd,
            "dom0_received_keys_under_kbd_grab": dom0_grab_keys,
            "kbd_and_ptr_grab_rc": [grc_kbd2, grc_ptr2],
        }

        click_focus(dx, dy)
        run_user(["xfce4-screensaver-command", "--lock"])
        time.sleep(1.4)
        send_obs(seq, {"op": "arm"}); seq += 1
        time.sleep(0.25)
        xtest.fake_input(d, X.KeyPress, 45)
        d.sync(); time.sleep(0.06)
        run_user(["xdotool", "mousemove", str(dx), str(dy)])
        run_user(["xdotool", "mousemove", str(ox), str(oy)])
        time.sleep(0.25)
        send_obs(seq, {"op": "sample", "tag": "1C_locked_normal_win_pointer_move"}); seq += 1
        time.sleep(0.25)
        xtest.fake_input(d, X.KeyRelease, 45)
        d.sync()
        send_obs(seq, {"op": "disarm"}); seq += 1
        run_user(["xfce4-screensaver-command", "--deactivate"])
        time.sleep(0.6)

        click_focus(ox, oy)                   
        click_focus(dx, dy)                                            
        f_dom0 = focus_info(d)
        send_obs(seq, {"op": "create_win", "name": "obs-w2", "x": 120, "y": 360}); seq += 1
        time.sleep(0.5)
        w2, _ = find_win(d, "obs-w2")
        assert w2, "obs-w2 missing"
        run_user(["xdotool", "windowactivate", "--sync", str(w2.id)])
        time.sleep(0.25)
        f_w2 = focus_info(d)
        send_obs(seq, {"op": "unmap_win", "name": "obs-w2"}); seq += 1
        time.sleep(0.35)
        f_after_unmap = focus_info(d)
        send_obs(seq, {"op": "destroy_win", "name": "obs-w2"}); seq += 1
        time.sleep(0.25)

        click_focus(dx, dy)
        send_obs(seq, {"op": "create_win", "name": "obs-w3", "x": 120, "y": 360}); seq += 1
        time.sleep(0.5)
        w3, _ = find_win(d, "obs-w3")
        run_user(["xdotool", "windowactivate", "--sync", str(w3.id)])
        time.sleep(0.25)
        f_w3 = focus_info(d)
        send_obs(seq, {"op": "destroy_win", "name": "obs-w3"}); seq += 1
        time.sleep(0.35)
        f_after_destroy = focus_info(d)

        click_focus(dx, dy)
        f_pre_or = focus_info(d)
        send_obs(seq, {"op": "create_win", "name": "obs-or-tmp", "or": True, "x": 200, "y": 200, "w": 80, "h": 80}); seq += 1
        time.sleep(0.3)
        f_mid_or = focus_info(d)
        send_obs(seq, {"op": "destroy_win", "name": "obs-or-tmp"}); seq += 1
        time.sleep(0.3)
        f_post_or = focus_info(d)

        res["tests"]["2A_focus_revert"] = {
            "dom0_before": f_dom0,
            "w2_focused": f_w2,
            "after_w2_unmap": f_after_unmap,
            "w3_focused": f_w3,
            "after_w3_destroy": f_after_destroy,
            "or_lifecycle_while_dom0_focused": [f_pre_or, f_mid_or, f_post_or],
        }

        click_focus(dx, dy)
        send_obs(seq, {"op": "create_win", "name": "trans-parent", "x": 100, "y": 150}); seq += 1
        time.sleep(0.45)
        wp, _ = find_win(d, "trans-parent")
        send_obs(seq, {"op": "create_win", "name": "trans-child", "x": 140, "y": 180, "transient_for": "trans-parent"}); seq += 1
        time.sleep(0.45)
        wc, _ = find_win(d, "trans-child")
        assert wp and wc, f"transient pair missing: {wp} {wc}"
        tf_before = wc.get_wm_transient_for()
        send_obs(seq, {"op": "destroy_win", "name": "trans-parent"}); seq += 1
        time.sleep(0.4)
        d.sync()
        tf_after = wc.get_wm_transient_for()
        click_focus(dx, dy)
        run_user(["xdotool", "windowactivate", "--sync", str(wc.id)])
        time.sleep(0.25)
        send_obs(seq, {"op": "destroy_win", "name": "trans-child"}); seq += 1
        time.sleep(0.35)
        f_after_dangling_child = focus_info(d)
        res["tests"]["2B_dangling_transient_for"] = {
            "parent_dom0_xid": hex(wp.id),
            "child_dom0_xid": hex(wc.id),
            "child_WM_TRANSIENT_FOR_before_parent_destroy": hex(tf_before.id) if tf_before else None,
            "child_WM_TRANSIENT_FOR_after_parent_destroy": hex(tf_after.id) if tf_after else None,
            "dangling_xid_persisted": (tf_after is not None and tf_after.id == wp.id),
            "focus_after_dangling_child_destroy": f_after_dangling_child,
        }

        click_focus(dx, dy)
        send_obs(seq, {"op": "dock_tray", "name": "obs-tray-1"}); seq += 1
        time.sleep(0.6)
        tw, _ = find_any_tree(d, "obs-tray-1")
        tray_res = {"found": bool(tw)}
        if tw:
            tg = geom(tw)
            tray_res["geom"] = tg
            if tg[2] > 0 and tg[3] > 0:
                run_user(["xdotool", "mousemove", str(tg[0] + tg[2]//2), str(tg[1] + tg[3]//2), "click", "1"])
                time.sleep(0.3)
                tray_res["focus_after_tray_click"] = focus_info(d)
                send_obs(seq, {"op": "destroy_win", "name": "obs-tray-1"}); seq += 1
                time.sleep(0.35)
                tray_res["focus_after_tray_destroy"] = focus_info(d)
            else:
                send_obs(seq, {"op": "destroy_win", "name": "obs-tray-1"}); seq += 1
        res["tests"]["2C_tray_revert"] = tray_res

        send_obs(seq, {"op": "own_clipboard"}); seq += 1; time.sleep(0.15)
        click_focus(ox, oy)
        send_obs(seq, {"op": "vm_grab_kbd"}); seq += 1
        time.sleep(0.25)
        try: os.utime("/var/run/qubes/qubes-clipboard.bin.source", (0, 0))
        except Exception: pass
        for k in (37, 50, 54): xtest.fake_input(d, X.KeyPress, k)
        d.sync(); time.sleep(0.15)
        for k in (54, 50, 37): xtest.fake_input(d, X.KeyRelease, k)
        d.sync(); time.sleep(0.3)
        clip_src = ""
        clip_mtime = 0
        if os.path.exists("/var/run/qubes/qubes-clipboard.bin.source"):
            clip_src = open("/var/run/qubes/qubes-clipboard.bin.source").read().strip()
            clip_mtime = os.path.getmtime("/var/run/qubes/qubes-clipboard.bin.source")
        send_obs(seq, {"op": "vm_ungrab_kbd"}); seq += 1
        time.sleep(0.2)
        res["tests"]["3A_special_keypress_vs_vm_grab"] = {
            "clipboard_source_after_ctrl_shift_c": clip_src,
            "clipboard_source_updated": (clip_src == "e2e-x11-obs" and clip_mtime > 0),
        }

        send_obs(seq, {"op": "quit"}); seq += 1
    finally:
        try: dom0_w.destroy(); d.sync()
        except Exception: pass
        try: d.ungrab_pointer(X.CurrentTime); d.ungrab_keyboard(X.CurrentTime); d.sync()
        except Exception: pass
        for k in [38, 56, 45, 50, 37, 36, 54]:
            try:
                km = d.query_keymap()
                if km[k // 8] & (1 << (k % 8)):
                    xtest.fake_input(d, X.KeyRelease, k)
            except Exception:
                pass
        d.sync()
        try: obs_proc.wait(timeout=5)
        except Exception: obs_proc.kill()

    obs_log = vm_cmd("e2e-x11-obs", "cat /tmp/run2_obs.jsonl 2>/dev/null || true").stdout
    res["obs_events"] = [json.loads(ln) for ln in obs_log.splitlines() if ln.strip()]
    out_p = "/root/e2e/EXP-INPUT-DIV-XORG-X11-20261218/run2_areas23.json"
    with open(out_p, "w") as f:
        json.dump(res, f, indent=2)
    print("WROTE:", out_p)
    print("\n=== SAMPLES (1D / 3B / 1C-LOCK-NORMAL) ===")
    for ev in res["obs_events"]:
        if ev.get("ev") == "sample":
            print(f"  [{ev['tag']}] down={ev['down']} evs={ev['evs']}")
    print("\n=== 3B GRABS ===")
    print(json.dumps(res["tests"]["3B_grabs"], indent=2))
    print("\n=== 2A FOCUS REVERT ===")
    print(json.dumps(res["tests"]["2A_focus_revert"], indent=2))
    print("\n=== 2B DANGLING WM_TRANSIENT_FOR ===")
    print(json.dumps(res["tests"]["2B_dangling_transient_for"], indent=2))
    print("\n=== 2C TRAY REVERT ===")
    print(json.dumps(res["tests"]["2C_tray_revert"], indent=2))
    print("\n=== 3A SPECIAL KEYPRESS VS VM GRAB ===")
    print(json.dumps(res["tests"]["3A_special_keypress_vs_vm_grab"], indent=2))
    c_keys = [e for e in res["obs_events"] if e.get("ev") == "xev" and e.get("type") in (2, 3) and e.get("detail") == 54]
    print("  obs KeyPress/KeyRelease for keycode 54 ('c') during Ctrl+Shift+C:", c_keys)

if __name__ == "__main__":
    main()

