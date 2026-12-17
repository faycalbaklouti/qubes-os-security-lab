#!/usr/bin/python3
"""Dom0 side of the test: record where a qube's popups sit in the window
stack, and act as the user at the keyboard.

usage: prompt_check.py QUBE OUTDIR prompt [--escape] [--gone] [--stop PID]
         wait for the qrexec confirmation dialog; from the moment it is the
         active window, sample how much of it the qube's windows cover;
         1.5 s later save a whole-screen screenshot and press Enter (or
         Escape), and Escape if Enter left the dialog open; record the
         stack again after the dialog closed
         --gone  instead, wait until the qube's popup covered the dialog and
                 is gone again, then press Enter 0.4 s and (if the dialog
                 is still open) 1.5 s after that, with a screenshot each
         --stop PID  send SIGSTOP to PID (the qube's qubes-guid) once the
                     qube's popup is up, SIGCONT at the end
       prompt_check.py QUBE OUTDIR stack T1[,T2...] [--dom0-window] [--pin]
         no dialog: record the stack T1, T2... seconds after the qube's
         test window appeared
         --dom0-window  first map a plain dom0 window over the screen centre
         --pin          make the qube's window "always on top" and active, as
                        the user can from the window menu
       prompt_check.py QUBE OUTDIR churn PID
         map and destroy a dom0 window that asks to stay above others, 60
         times, while the qube maps popups; report whether PID still runs
"""
import json
import os
import random
import signal
import sys
import time

from PIL import Image
from Xlib import X, XK, Xatom, display, protocol
from Xlib.error import BadDrawable, BadMatch, BadWindow
from Xlib.ext import xtest

QUBE, OUT, CMD = sys.argv[1], sys.argv[2], sys.argv[3]
ARGS = sys.argv[4:]
TITLE = "Operation execution"
ERRORS = (BadWindow, BadDrawable, BadMatch)
d = display.Display()
root = d.screen().root
ACTIVE = d.intern_atom("_NET_ACTIVE_WINDOW")
VMNAME = d.intern_atom("_QUBES_VMNAME")
WM_STATE = d.intern_atom("_NET_WM_STATE")
NET_WM_NAME = d.intern_atom("_NET_WM_NAME")
ABOVE = d.intern_atom("_NET_WM_STATE_ABOVE")
T0 = time.monotonic()
events = []


def now():
    return round(time.monotonic() - T0, 3)


def note(msg, **kw):
    events.append({"t": now(), "event": msg, **kw})


def vm_of(win):
    try:
        prop = win.get_full_property(VMNAME, X.AnyPropertyType)
    except ERRORS:
        return None
    if prop is None:
        return None
    value = prop.value
    return value.decode() if isinstance(value, bytes) else str(value)


def rect(win):
    geom = win.get_geometry()
    return (geom.x, geom.y, geom.width, geom.height)


def title(win):
    name = win.get_wm_name()
    if name:
        return name
    prop = win.get_full_property(NET_WM_NAME, X.AnyPropertyType)
    if prop is None or not prop.value:
        return None
    value = prop.value
    return value.decode(errors="replace") if isinstance(value, bytes) else value


def client_of(top):
    level = [top]
    for _ in range(3):
        below = []
        for win in level:
            if vm_of(win) or title(win):
                return win
            below.extend(win.query_tree().children)
        level = below
    return top


def describe(index, top):
    attrs = top.get_attributes()
    if attrs.map_state != X.IsViewable:
        return None
    client = top if attrs.override_redirect else client_of(top)
    wm_class = top.get_wm_class() or client.get_wm_class()
    return {"index": index, "id": hex(top.id), "client": hex(client.id),
            "override_redirect": int(attrs.override_redirect),
            "vm": vm_of(client), "name": title(client),
            "class": wm_class[0] if wm_class else None, "rect": rect(top)}


def stack():
    out = []
    for index, top in enumerate(root.query_tree().children):
        try:
            entry = describe(index, top)
        except ERRORS:
            continue
        if entry:
            out.append(entry)
    return out


def find(match):
    for entry in stack():
        if match(entry):
            return entry
    return None


def is_dialog(entry):
    return entry["name"] == TITLE and entry["vm"] is None


def is_popup(entry):
    return entry["vm"] == QUBE and entry["override_redirect"]


def is_test_window(entry):
    return (entry["vm"] == QUBE and not entry["override_redirect"]
            and "Test window" in (entry["name"] or ""))


def active_window():
    prop = root.get_full_property(ACTIVE, X.AnyPropertyType)
    return int(prop.value[0]) if prop and len(prop.value) else 0


def covered_percent(target, rects):
    tx, ty, tw, th = target
    covered = total = 0
    for y in range(ty, ty + th, 4):
        for x in range(tx, tx + tw, 4):
            total += 1
            if any(rx <= x < rx + rw and ry <= y < ry + rh
                   for rx, ry, rw, rh in rects):
                covered += 1
    return round(100.0 * covered / total, 1)


def sample(dialog_frame_id, dialog_client_id):
    children = root.query_tree().children
    ids = [win.id for win in children]
    if dialog_frame_id not in ids:
        return None
    rects = []
    target = None
    for win in children[ids.index(dialog_frame_id):]:
        try:
            if win.id == dialog_frame_id:
                target = rect(win)
                continue
            if win.get_attributes().map_state != X.IsViewable:
                continue
            owner = vm_of(win) or next(
                (vm_of(c) for c in win.query_tree().children if vm_of(c)),
                None)
            if owner == QUBE:
                rects.append(rect(win))
        except ERRORS:
            continue
    return {"t": now(), "covered": covered_percent(target, rects),
            "qube_windows_above": len(rects),
            "dialog_active": active_window() == dialog_client_id}


def screenshot(name):
    geom = root.get_geometry()
    raw = root.get_image(0, 0, geom.width, geom.height, X.ZPixmap,
                         0xffffffff).data
    Image.frombytes("RGB", (geom.width, geom.height), raw, "raw",
                    "BGRX").save(os.path.join(OUT, name))


def press(keysym):
    keycode = d.keysym_to_keycode(XK.string_to_keysym(keysym))
    xtest.fake_input(d, X.KeyPress, keycode)
    xtest.fake_input(d, X.KeyRelease, keycode)
    d.sync()
    note(keysym + " pressed")


def wait_for(cond, seconds, step=0.01):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        value = cond()
        if value:
            return value
        time.sleep(step)
    return None


def order(entries):
    popups = [e["index"] for e in entries if is_popup(e)]
    sizes = ["%dx%d" % tuple(e["rect"][2:]) for e in entries if is_popup(e)]
    own = [e["index"] for e in entries if is_test_window(e)]
    dom0 = [e["index"] for e in entries if e["name"] == "dom0 test window"]
    dialog = [e["index"] for e in entries if is_dialog(e)]
    locker = [e["index"] for e in entries
              if e["class"] == "xfce4-screensaver" and e["override_redirect"]
              and e["rect"][2] > 100]
    out = {"popups": popups, "popup_sizes_bottom_to_top": sizes}
    if popups and own:
        out["popup_above_own_window"] = min(popups) > max(own)
    if popups and dom0:
        out["popup_above_dom0_window"] = min(popups) > max(dom0)
    if popups and dialog:
        out["popup_below_dialog"] = max(popups) < min(dialog)
    if popups and locker:
        out["popup_below_locker"] = max(popups) < min(locker)
    return out


def check_prompt():
    stop_pid = int(ARGS[ARGS.index("--stop") + 1]) if "--stop" in ARGS else 0
    try:
        if stop_pid:
            if wait_for(lambda: find(is_popup), 20):
                os.kill(stop_pid, signal.SIGSTOP)
                note("qubes-guid stopped", pid=stop_pid)
        dialog = wait_for(lambda: find(is_dialog), 30)
        if dialog is None:
            note("no dialog")
            return {"result": "no dialog"}
        frame_id, client_id = int(dialog["id"], 16), int(dialog["client"], 16)
        note("dialog mapped")
        if not wait_for(lambda: active_window() == client_id, 10, 0.005):
            note("dialog never active")
        focus_time = time.monotonic()
        note("dialog active")
        framed = find(is_dialog)
        if framed:
            frame_id = int(framed["id"], 16)
        if "--gone" in ARGS:
            return check_gone(frame_id, client_id)
        samples = []
        while time.monotonic() < focus_time + 1.4:
            entry = sample(frame_id, client_id)
            if entry:
                entry["since_active"] = round(
                    time.monotonic() - focus_time, 3)
                samples.append(entry)
            time.sleep(0.01 if time.monotonic() < focus_time + 0.3 else 0.05)
        at_key = stack()
        screenshot("screen-at-key.png")
        time.sleep(max(0.0, focus_time + 1.5 - time.monotonic()))
        last = sample(frame_id, client_id)
        if last:
            last["since_active"] = round(time.monotonic() - focus_time, 3)
            samples.append(last)
        press("Escape" if "--escape" in ARGS else "Return")
        closed = wait_for(lambda: find(is_dialog) is None, 3)
        note("dialog closed" if closed else "dialog still shown")
        closed_by_escape = None
        if not closed:
            press("Escape")
            closed_by_escape = bool(wait_for(
                lambda: find(is_dialog) is None, 3))
            note("dialog closed" if closed_by_escape else "dialog still shown")
        time.sleep(0.6)
        after = stack()
        screenshot("screen-after.png")
    finally:
        if stop_pid:
            os.kill(stop_pid, signal.SIGCONT)
            note("qubes-guid continued", pid=stop_pid)
    late = [s for s in samples if s["since_active"] >= 0.3]
    clear = [s["since_active"] for s in samples if s["covered"] == 0.0]
    return {
        "dialog_closed_by_key": bool(closed),
        "dialog_closed_by_escape_after_it": closed_by_escape,
        "covered_at_key": samples[-1]["covered"] if samples else None,
        "covered_max_from_0.3s": max((s["covered"] for s in late),
                                     default=None),
        "covered_max": max((s["covered"] for s in samples), default=None),
        "first_sample_not_covered": clear[0] if clear else None,
        "dialog_active_in_all_samples": bool(samples) and all(
            s["dialog_active"] for s in samples),
        "samples": samples,
        "at_key": order(at_key), "after_close": order(after),
        "stack_at_key": at_key, "stack_after_close": after,
    }


def check_gone(frame_id, client_id):
    def covered():
        entry = sample(frame_id, client_id)
        return entry["covered"] if entry else None

    was_covered = wait_for(lambda: (covered() or 0) > 0, 10)
    note("dialog covered" if was_covered else "dialog never covered")
    gone = wait_for(lambda: covered() == 0.0, 15, 0.005)
    gone_time = time.monotonic()
    note("popup gone" if gone else "popup still there")
    keys = []
    for n, delay in enumerate((0.4, 1.5), 1):
        time.sleep(max(0.0, gone_time + delay - time.monotonic()))
        screenshot("screen-at-key-%d.png" % n)
        entry = sample(frame_id, client_id)
        press("Return")
        closed = wait_for(lambda: find(is_dialog) is None, 0.6 if n == 1 else 3)
        note("dialog closed" if closed else "dialog still shown")
        keys.append({"enter_after_gone": delay, "covered_at_key": entry
                     and entry["covered"], "dialog_active": entry
                     and entry["dialog_active"], "dialog_closed": bool(closed)})
        if closed:
            break
    if not keys[-1]["dialog_closed"]:
        press("Escape")
    time.sleep(0.6)
    screenshot("screen-after.png")
    return {"was_covered": bool(was_covered), "popup_gone": bool(gone),
            "keys": keys,
            "closed_by_enter_0.4s_after_gone": keys[0]["dialog_closed"],
            "closed_by_enter_1.5s_after_gone": len(keys) > 1
            and keys[1]["dialog_closed"]}


def make_dom0_window(above=False):
    win = root.create_window(80, 120, 700, 450, 0, d.screen().root_depth,
                             X.InputOutput, X.CopyFromParent,
                             background_pixel=d.screen().white_pixel)
    win.set_wm_name("dom0 test window")
    if above:
        win.change_property(WM_STATE, Xatom.ATOM, 32, [ABOVE])
    win.map()
    d.sync()
    return win


def client_message(window, atom, data):
    event = protocol.event.ClientMessage(window=window, client_type=atom,
                                         data=(32, data))
    root.send_event(event, event_mask=X.SubstructureRedirectMask
                    | X.SubstructureNotifyMask)
    d.sync()


def check_stack():
    times = [float(t) for t in ARGS[0].split(",")]
    own = wait_for(lambda: find(is_test_window), 30)
    if own is None:
        return {"result": "no test window"}
    start = time.monotonic()
    note("test window mapped")
    dom0_win = None
    if "--dom0-window" in ARGS:
        dom0_win = make_dom0_window()
        active = wait_for(lambda: find(
            lambda e: e["name"] == "dom0 test window"
            and int(e["client"], 16) == active_window()), 5)
        note("dom0 window active" if active else "dom0 window not active")
    if "--pin" in ARGS:
        client = d.create_resource_object("window", int(own["client"], 16))
        client_message(client, WM_STATE, [1, ABOVE, 0, 2, 0])
        client_message(client, ACTIVE, [2, X.CurrentTime, 0, 0, 0])
        ok = wait_for(lambda: active_window() == client.id, 3)
        note("qube window pinned and active" if ok else "pin failed")
    out = {"snapshots": []}
    for moment in times:
        time.sleep(max(0.0, start + moment - time.monotonic()))
        entries = stack()
        screenshot("screen-%s.png" % moment)
        out["snapshots"].append({"t": moment, **order(entries),
                                 "stack": entries})
        note("snapshot", t_planned=moment)
    if dom0_win is not None:
        dom0_win.destroy()
        d.sync()
    return out


def check_churn():
    pid = int(ARGS[0])
    wait_for(lambda: find(is_test_window), 30)
    time.sleep(1.2)
    for _ in range(60):
        win = make_dom0_window(above=True)
        time.sleep(random.uniform(0.005, 0.05))
        win.destroy()
        d.sync()
        time.sleep(0.03)
    time.sleep(1.0)
    return {"dom0_windows_mapped_and_destroyed": 60,
            "qubes_guid_still_running": os.path.exists("/proc/%d" % pid)}


os.makedirs(OUT, exist_ok=True)
result = {"prompt": check_prompt, "stack": check_stack,
          "churn": check_churn}[CMD]()
result["events"] = events
with open(os.path.join(OUT, "check.json"), "w") as fp:
    json.dump(result, fp, indent=1)
summary = {k: v for k, v in result.items()
           if k not in ("events", "samples", "stack_at_key",
                        "stack_after_close", "stack_after_raise",
                        "snapshots")}
if "snapshots" in result:
    summary["snapshots"] = [{k: v for k, v in s.items() if k != "stack"}
                            for s in result["snapshots"]]
print(json.dumps(summary))
