#!/usr/bin/env python3
import json, os, sys, time
from Xlib import X, display, ext
from Xlib.ext import xtest

PROBE_KEYCODES = [38, 56, 45, 50, 37, 36]                                       
CTRL_FILE = "/tmp/obs_cmd"
LOG_FILE = "/tmp/obs_events.jsonl"

def bits_for(km, codes):
    out = []
    for kc in codes:
        if km[kc // 8] & (1 << (kc % 8)):
            out.append(kc)
    return out

def log(rec):
    rec["ts"] = round(time.time(), 4)
    with open(LOG_FILE, "a") as f:
        f.write(json.dumps(rec) + "\n")

def main():
    if os.path.exists(LOG_FILE):
        os.remove(LOG_FILE)
    d = display.Display(":0")
    root = d.screen().root

    win = root.create_window(
        50, 120, 300, 200, 0,
        d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        background_pixel=d.screen().white_pixel,
        event_mask=(
            X.EnterWindowMask | X.LeaveWindowMask | X.FocusChangeMask |
            X.KeyPressMask | X.KeyReleaseMask | X.StructureNotifyMask
        ),
    )
    win.set_wm_name("obs-normal")
    win.map()

    or_win = root.create_window(
        500, 160, 40, 40, 0,
        d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        override_redirect=True,
        background_pixel=d.screen().black_pixel,
        event_mask=(
            X.EnterWindowMask | X.LeaveWindowMask | X.FocusChangeMask |
            X.KeyPressMask | X.KeyReleaseMask
        ),
    )
    d.sync()
    log({"ev": "ready", "normal_win": hex(win.id), "or_win": hex(or_win.id)})

    def arm_local_keys():
        for kc in PROBE_KEYCODES:
            xtest.fake_input(d, X.KeyPress, kc)
        d.sync()
        time.sleep(0.05)
        km = d.query_keymap()
        log({"ev": "armed", "local_down": bits_for(km, PROBE_KEYCODES)})

    def disarm_local_keys():
        km = d.query_keymap()
        for kc in PROBE_KEYCODES:
            if km[kc // 8] & (1 << (kc % 8)):
                xtest.fake_input(d, X.KeyRelease, kc)
        d.sync()

    def sample_keymap(tag):
        time.sleep(0.08)
        km = d.query_keymap()
        evs = []
        while d.pending_events():
            e = d.next_event()
            rec = {"type": e.type}
            if hasattr(e, "window"): rec["win"] = hex(e.window.id)
            if hasattr(e, "detail"): rec["detail"] = e.detail
            if hasattr(e, "mode"): rec["mode"] = e.mode
            if hasattr(e, "focus"): rec["focus"] = e.focus
            evs.append(rec)
        log({
            "ev": "sample",
            "tag": tag,
            "remaining_down": bits_for(km, PROBE_KEYCODES),
            "drained_events": evs,
        })

    last_seq = -1
    t0 = time.time()
    while time.time() - t0 < 120:
        while d.pending_events():
            e = d.next_event()
            if e.type in (X.EnterNotify, X.LeaveNotify, X.FocusIn, X.FocusOut, X.KeyPress, X.KeyRelease):
                rec = {"ev": "xevent", "type": e.type}
                if hasattr(e, "window"): rec["win"] = hex(e.window.id)
                if hasattr(e, "detail"): rec["detail"] = e.detail
                if hasattr(e, "mode"): rec["mode"] = e.mode
                if hasattr(e, "focus"): rec["focus"] = e.focus
                log(rec)

        if os.path.exists(CTRL_FILE):
            try:
                with open(CTRL_FILE) as f:
                    cmd = json.load(f)
            except Exception:
                cmd = None
            if cmd and cmd.get("seq", -1) != last_seq:
                last_seq = cmd["seq"]
                op = cmd.get("op")
                if op == "arm":
                    arm_local_keys()
                elif op == "sample":
                    sample_keymap(cmd.get("tag", ""))
                elif op == "disarm":
                    disarm_local_keys()
                    log({"ev": "disarmed"})
                elif op == "or_cycle":
                    x = int(cmd["x"]); y = int(cmd["y"])
                    arm_local_keys()
                    or_win.configure(x=x - 15, y=y - 15, width=30, height=30)
                    or_win.map()
                    d.sync()
                    time.sleep(0.18)
                    sample_keymap(cmd.get("tag", "or_cycle"))
                    or_win.unmap()
                    d.sync()
                    disarm_local_keys()
                elif op == "quit":
                    disarm_local_keys()
                    log({"ev": "quit"})
                    break
        time.sleep(0.02)

if __name__ == "__main__":
    main()

