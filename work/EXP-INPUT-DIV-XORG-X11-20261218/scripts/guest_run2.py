#!/usr/bin/env python3
import json, os, time
from Xlib import X, Xatom, display
from Xlib.ext import xtest
from Xlib.protocol import event as xevent

PROBE_KEYS = [38, 56, 45, 50, 37, 36]
CTRL = "/tmp/run2_cmd"
LOG = "/tmp/run2_obs.jsonl"

def log(obj):
    obj["ts"] = round(time.time(), 4)
    with open(LOG, "a") as f:
        f.write(json.dumps(obj) + "\n")

def bits(km):
    return [k for k in PROBE_KEYS if km[k // 8] & (1 << (k % 8))]

def main():
    if os.path.exists(LOG): os.remove(LOG)
    d = display.Display(":0")
    root = d.screen().root

    w1 = root.create_window(
        60, 130, 260, 180, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        background_pixel=d.screen().white_pixel,
        event_mask=(X.EnterWindowMask|X.LeaveWindowMask|X.FocusChangeMask|X.KeyPressMask|X.KeyReleaseMask|X.StructureNotifyMask)
    )
    w1.set_wm_name("obs-w1")
    w1.map()

    or_w = root.create_window(
        400, 160, 30, 30, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        override_redirect=True, background_pixel=d.screen().black_pixel,
        event_mask=(X.EnterWindowMask|X.LeaveWindowMask|X.FocusChangeMask|X.KeyPressMask|X.KeyReleaseMask)
    )
    d.sync()
    log({"ev": "ready", "w1": hex(w1.id), "or_w": hex(or_w.id)})

    dyn = {}

    def arm():
        for k in PROBE_KEYS:
            xtest.fake_input(d, X.KeyRelease, k)
        d.sync()
        for k in PROBE_KEYS:
            xtest.fake_input(d, X.KeyPress, k)
        d.sync()
        time.sleep(0.05)
        log({"ev": "armed", "down": bits(d.query_keymap())})

    def disarm():
        for k in PROBE_KEYS:
            xtest.fake_input(d, X.KeyRelease, k)
        d.sync()

    def sample(tag):
        time.sleep(0.08)
        km = d.query_keymap()
        evs = []
        while d.pending_events():
            e = d.next_event()
            r = {"type": e.type}
            if hasattr(e, "window"): r["win"] = hex(e.window.id)
            if hasattr(e, "detail"): r["detail"] = e.detail
            if hasattr(e, "mode"): r["mode"] = e.mode
            if hasattr(e, "state"): r["state"] = e.state
            evs.append(r)
        log({"ev": "sample", "tag": tag, "down": bits(km), "evs": evs})

    last_seq = -1
    t0 = time.time()
    while time.time() - t0 < 150:
        while d.pending_events():
            e = d.next_event()
            if e.type == X.SelectionRequest:
                 target = e.target
                 prop = e.property if e.property != X.NONE else e.target
                 a_targets = d.intern_atom("TARGETS")
                 a_utf8 = d.intern_atom("UTF8_STRING")
                 if target == a_targets:
                     e.requestor.change_property(prop, Xatom.ATOM, 32, [a_targets, a_utf8, Xatom.STRING])
                 else:
                     e.requestor.change_property(prop, target, 8, b"CLIP_TEST_MARKER")
                 ev_notify = xevent.SelectionNotify(time=e.time, requestor=e.requestor, selection=e.selection, target=e.target, property=prop)
                 e.requestor.send_event(ev_notify, event_mask=X.NoEventMask)
                 d.sync()
            if e.type in (X.KeyPress, X.KeyRelease, X.FocusIn, X.FocusOut, X.EnterNotify, X.LeaveNotify):
                r = {"ev": "xev", "type": e.type}
                if hasattr(e, "window"): r["win"] = hex(e.window.id)
                if hasattr(e, "detail"): r["detail"] = e.detail
                if hasattr(e, "mode"): r["mode"] = e.mode
                if hasattr(e, "state"): r["state"] = e.state
                log(r)

        if os.path.exists(CTRL):
            try:
                cmd = json.load(open(CTRL))
            except Exception:
                cmd = None
            if cmd and cmd.get("seq", -1) != last_seq:
                last_seq = cmd["seq"]
                op = cmd["op"]
                if op == "arm":
                    arm()
                elif op == "disarm":
                    disarm()
                elif op == "sample":
                    sample(cmd.get("tag", ""))
                elif op == "or_cycle":
                    arm()
                    x, y = int(cmd["x"]), int(cmd["y"])
                    or_w.configure(x=x-15, y=y-15, width=30, height=30)
                    or_w.map()
                    d.sync()
                    time.sleep(0.18)
                    sample(cmd.get("tag", "or_cycle"))
                    or_w.unmap()
                    d.sync()
                    disarm()
                elif op == "create_win":
                    nm = cmd["name"]
                    ovr = bool(cmd.get("or", False))
                    w = root.create_window(
                        int(cmd.get("x", 120)), int(cmd.get("y", 180)),
                        int(cmd.get("w", 240)), int(cmd.get("h", 160)), 0,
                        d.screen().root_depth, X.InputOutput, X.CopyFromParent,
                        override_redirect=ovr,
                        background_pixel=d.screen().white_pixel,
                        event_mask=(X.FocusChangeMask|X.KeyPressMask|X.KeyReleaseMask|X.StructureNotifyMask)
                    )
                    w.set_wm_name(nm)
                    if cmd.get("transient_for") and cmd["transient_for"] in dyn:
                        p = dyn[cmd["transient_for"]]
                        w.set_wm_transient_for(p)
                    w.map()
                    d.sync()
                    dyn[nm] = w
                    log({"ev": "created", "name": nm, "wid": hex(w.id)})
                elif op == "unmap_win":
                    nm = cmd["name"]
                    if nm in dyn:
                        dyn[nm].unmap()
                        d.sync()
                        log({"ev": "unmapped", "name": nm})
                elif op == "destroy_win":
                    nm = cmd["name"]
                    if nm in dyn:
                        dyn[nm].destroy()
                        d.sync()
                        del dyn[nm]
                        log({"ev": "destroyed", "name": nm})
                elif op == "dock_tray":
                    nm = cmd["name"]
                    tw = root.create_window(
                        0, 0, 22, 22, 0, d.screen().root_depth, X.InputOutput, X.CopyFromParent,
                        background_pixel=d.screen().black_pixel,
                        event_mask=(X.FocusChangeMask|X.KeyPressMask|X.KeyReleaseMask|X.ButtonPressMask|X.StructureNotifyMask)
                    )
                    tw.set_wm_name(nm)
                    a_xembed = d.intern_atom("_XEMBED_INFO")
                    tw.change_property(a_xembed, a_xembed, 32, [0, 1])
                    a_tray = d.intern_atom("_NET_SYSTEM_TRAY_S0")
                    a_op = d.intern_atom("_NET_SYSTEM_TRAY_OPCODE")
                    owner = d.get_selection_owner(a_tray)
                    if owner and owner != X.NONE:
                        cm = xevent.ClientMessage(
                            window=owner, client_type=a_op,
                            data=(32, [X.CurrentTime, 0, tw.id, 0, 0])
                        )
                        owner.send_event(cm, event_mask=X.NoEventMask)
                    d.sync()
                    dyn[nm] = tw
                    log({"ev": "docked", "name": nm, "wid": hex(tw.id), "tray_owner": hex(owner.id) if owner and owner != X.NONE else "None"})
                elif op == "own_clipboard":
                    a_cb = d.intern_atom("CLIPBOARD")
                    w1.set_selection_owner(a_cb, X.CurrentTime)
                    d.sync()
                    log({"ev": "owned_clipboard"})
                elif op == "vm_grab_kbd":
                    rc = w1.grab_keyboard(True, X.GrabModeAsync, X.GrabModeAsync, X.CurrentTime)
                    d.sync()
                    log({"ev": "vm_grab_kbd", "rc": rc})
                elif op == "vm_ungrab_kbd":
                    d.ungrab_keyboard(X.CurrentTime)
                    d.sync()
                    log({"ev": "vm_ungrab_kbd"})
                elif op == "quit":
                    disarm()
                    log({"ev": "quit"})
                    break
        time.sleep(0.02)

if __name__ == "__main__":
    main()

