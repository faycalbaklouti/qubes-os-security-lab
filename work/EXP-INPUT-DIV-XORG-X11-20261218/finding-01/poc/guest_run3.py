#!/usr/bin/env python3
import json, os, subprocess, time
from Xlib import X, display
from Xlib.ext import xtest

CTRL = "/tmp/run3_cmd"
LOG = "/tmp/run3_obs.jsonl"

def log(obj):
    obj["ts"] = round(time.time(), 4)
    with open(LOG, "a") as f:
        f.write(json.dumps(obj) + "\n")

def main():
    if os.path.exists(LOG): os.remove(LOG)
    d = display.Display(":0")
    root = d.screen().root

    w = root.create_window(
        80, 140, 260, 180, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        background_pixel=d.screen().white_pixel,
        event_mask=(X.KeyPressMask|X.KeyReleaseMask|X.FocusChangeMask|X.EnterWindowMask|X.LeaveWindowMask|X.PointerMotionMask)
    )
    w.set_wm_name("obs-area45")
    font = d.open_font("cursor")
    cur = font.create_glyph_cursor(font, 150, 151, (0, 0, 0), (65535, 65535, 65535))
    w.configure(cursor=cur)
    w.map()
    d.sync()
    log({"ev": "ready", "wid": hex(w.id)})

    neg_or = None
    temp_w = None
    last_seq = -1
    t0 = time.time()
    while time.time() - t0 < 120:
        while d.pending_events():
            e = d.next_event()
            if e.type in (X.KeyPress, X.KeyRelease, X.FocusIn, X.FocusOut):
                r = {"ev": "xev", "type": e.type}
                if hasattr(e, "detail"): r["detail"] = e.detail
                if hasattr(e, "state"): r["state"] = e.state
                log(r)
        if os.path.exists(CTRL):
            try: cmd = json.load(open(CTRL))
            except Exception: cmd = None
            if cmd and cmd.get("seq", -1) != last_seq:
                last_seq = cmd["seq"]
                op = cmd["op"]
                if op == "mutate_guest_xkb":
                    r1 = subprocess.run(["setxkbmap", "-display", ":0", "-layout", "fr"], capture_output=True, text=True)
                    xtest.fake_input(d, X.KeyPress, 66)
                    xtest.fake_input(d, X.KeyRelease, 66)
                    xtest.fake_input(d, X.KeyPress, 50)
                    d.change_keyboard_control(auto_repeat_mode=X.AutoRepeatModeOn)
                    d.sync()
                    q = subprocess.run(["setxkbmap", "-display", ":0", "-query"], capture_output=True, text=True).stdout
                    log({"ev": "mutated_guest_xkb", "rc": r1.returncode, "query": q.strip()})
                elif op == "restore_guest_xkb":
                    xtest.fake_input(d, X.KeyRelease, 50)
                    xtest.fake_input(d, X.KeyPress, 66)
                    xtest.fake_input(d, X.KeyRelease, 66)
                    d.sync()
                    subprocess.run(["setxkbmap", "-display", ":0", "-layout", "us"], capture_output=True, text=True)
                    log({"ev": "restored_guest_xkb"})
                elif op == "create_temp_focus":
                    temp_w = root.create_window(
                        120, 350, 220, 140, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
                        background_pixel=d.screen().white_pixel,
                        event_mask=(X.KeyPressMask|X.KeyReleaseMask|X.FocusChangeMask)
                    )
                    temp_w.set_wm_name("obs-moddrop")
                    temp_w.map()
                    d.sync()
                    log({"ev": "temp_mapped", "wid": hex(temp_w.id)})
                elif op == "destroy_temp_focus":
                    if temp_w:
                        temp_w.destroy()
                        temp_w = None
                        d.sync()
                        log({"ev": "temp_destroyed"})
                elif op == "attempt_warp":
                    root.warp_pointer(15, 15)
                    xtest.fake_input(d, X.MotionNotify, x=25, y=25)
                    d.sync()
                    qp = root.query_pointer()
                    log({"ev": "warped_in_vm", "vm_ptr": [qp.root_x, qp.root_y]})
                elif op == "map_negative_or":
                    neg_or = root.create_window(
                        -200, -200, 120, 80, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
                        override_redirect=True, background_pixel=d.screen().black_pixel
                    )
                    neg_or.set_wm_name("obs-neg-or")
                    neg_or.map()
                    d.sync()
                    log({"ev": "neg_or_mapped", "wid": hex(neg_or.id)})
                elif op == "unmap_negative_or":
                    if neg_or:
                        neg_or.destroy()
                        neg_or = None
                        d.sync()
                elif op == "arm_probe":
                    for k in [38, 56, 45]:
                        xtest.fake_input(d, X.KeyRelease, k)
                    d.sync()
                    for k in [38, 56, 45]:
                        xtest.fake_input(d, X.KeyPress, k)
                    d.sync()
                    log({"ev": "armed_probe"})
                elif op == "sample_probe":
                    km = d.query_keymap()
                    down = [k for k in [38, 56, 45] if km[k // 8] & (1 << (k % 8))]
                    for k in [38, 56, 45]:
                        xtest.fake_input(d, X.KeyRelease, k)
                    d.sync()
                    log({"ev": "sample_probe", "tag": cmd.get("tag", ""), "down": down})
                elif op == "quit":
                    log({"ev": "quit"})
                    break
        time.sleep(0.02)

if __name__ == "__main__":
    main()

