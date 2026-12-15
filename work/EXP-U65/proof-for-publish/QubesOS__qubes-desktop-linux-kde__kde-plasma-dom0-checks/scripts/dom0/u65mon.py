#!/usr/bin/python3
"""dom0 side of the EXP-U50 prompt run (runs as the desktop user on :0).

usage: u50mon.py OUTDIR PLAN.json

Records, all on the dom0 clock: root-window stacking and focus changes
(_NET_ACTIVE_WINDOW), the geometry of the qrexec prompt ("Operation
execution"), whole-screen frames with the pointer position, and every key or
click this script injects through XTEST on behalf of the simulated user.
"""
import json
import os
import sys
import threading
import time

from PIL import Image
from Xlib import X, XK, display
from Xlib.error import BadWindow, BadDrawable, BadMatch
from Xlib.ext import xtest

OUT = sys.argv[1]
PLAN = json.load(open(sys.argv[2]))
os.makedirs(os.path.join(OUT, "frames"), exist_ok=True)
EVLOG = open(os.path.join(OUT, "events.jsonl"), "a")
LOCK = threading.Lock()
STOP = threading.Event()
STATE = {"prompt_win": None, "prompt_focus_t": None, "prompt_gone_t": None,
         "prompt_geom": None, "prompt_map_t": None, "plan_base": None, "plan_base_kind": None,
         "prompt_clients": [], "prompt2_map_t": None}


def log(kind, **kw):
    rec = {"t": round(time.time(), 4), "kind": kind}
    rec.update(kw)
    with LOCK:
        EVLOG.write(json.dumps(rec) + "\n")
        EVLOG.flush()


def descendants(win, depth):
    found = [win]
    if depth:
        try:
            kids = win.query_tree().children
        except (BadWindow, BadDrawable):
            return found
        for k in kids:
            found += descendants(k, depth - 1)
    return found


def wm_info(d, win):
    for w in descendants(win, 2):
        try:
            name = w.get_wm_name()
            cls = w.get_wm_class()
            vm = w.get_full_property(d.intern_atom("_QUBES_VMNAME"), X.AnyPropertyType)
        except (BadWindow, BadDrawable, BadMatch):
            continue
        if name or cls:
            return {"name": name if isinstance(name, str) else str(name),
                    "class": list(cls) if cls else None,
                    "vm": vm.value.decode() if vm else "dom0",
                    "client": w.id}
    return {}


def window_props(d, wid):
    w = d.create_resource_object("window", wid)
    try:
        ut = w.get_full_property(d.intern_atom("_NET_WM_USER_TIME"), X.AnyPropertyType)
        st = w.get_full_property(d.intern_atom("_NET_WM_STATE"), X.AnyPropertyType)
    except (BadWindow, BadDrawable, BadMatch):
        return {}
    return {"user_time": int(ut.value[0]) if ut and len(ut.value) else None,
            "net_wm_state": [d.get_atom_name(a) for a in st.value] if st else []}


def is_prompt(info):
    return info.get("name") == "Operation execution" or (
        info.get("class") and "policy" in " ".join(info["class"]).lower())


def stacking(d):
    root = d.screen().root
    res = []
    for w in root.query_tree().children:
        try:
            a = w.get_attributes()
            if a.map_state != X.IsViewable:
                continue
            g = w.get_geometry()
        except (BadWindow, BadDrawable):
            continue
        info = wm_info(d, w)
        res.append({"id": w.id, "or": a.override_redirect, "x": g.x, "y": g.y,
                    "w": g.width, "h": g.height, **info})
    return res


def event_thread():
    d = display.Display()
    root = d.screen().root
    active_atom = d.intern_atom("_NET_ACTIVE_WINDOW")
    root.change_attributes(event_mask=X.SubstructureNotifyMask | X.PropertyChangeMask)
    last_stack = None
    dirty = True
    last_stack_t = 0.0
    while not STOP.is_set():
        while d.pending_events():
            e = d.next_event()
            if e.type == X.PropertyNotify and e.atom == active_atom:
                prop = root.get_full_property(active_atom, X.AnyPropertyType)
                wid = prop.value[0] if prop and len(prop.value) else 0
                info = wm_info(d, d.create_resource_object("window", wid)) if wid else {}
                log("active", win=wid, xtime=e.time, **info)
                if info and is_prompt(info) and STATE["prompt_focus_t"] is None:
                    STATE["prompt_focus_t"] = time.time()
                    STATE["prompt_win"] = info.get("client")
                    log("prompt-focus")
            elif e.type == X.MapNotify:
                log("map", win=e.window.id, **wm_info(d, e.window))
                dirty = True
            elif e.type == X.UnmapNotify:
                log("unmap", win=e.window.id)
                dirty = True
            elif e.type in (X.ConfigureNotify, X.DestroyNotify):
                dirty = True
        if dirty and time.time() - last_stack_t > 0.1:
            dirty = False
            last_stack_t = time.time()
            st = stacking(d)
            key = [(s["id"], s["x"], s["y"], s["w"], s["h"]) for s in st]
            if key != last_stack:
                last_stack = key
                log("stack", order=st)
                pr = [s for s in st if is_prompt(s)]
                if pr:
                    STATE["prompt_geom"] = pr[-1]
                    cid = pr[-1].get("client")
                    if cid not in STATE["prompt_clients"]:
                        STATE["prompt_clients"].append(cid)
                        n = len(STATE["prompt_clients"])
                        if n == 1:
                            STATE["prompt_map_t"] = time.time()
                        elif n == 2:
                            STATE["prompt2_map_t"] = time.time()
                        log("prompt-mapped", n=n, client=cid, **window_props(d, cid))
                elif (STATE["prompt_focus_t"] or STATE["prompt_map_t"]) and STATE["prompt_gone_t"] is None:
                    STATE["prompt_gone_t"] = time.time()
                    log("prompt-gone")
        time.sleep(0.005)


def frame_thread():
    d = display.Display()
    root = d.screen().root
    g = root.get_geometry()
    fps = PLAN.get("fps", 8)
    n = 0
    idx = open(os.path.join(OUT, "frames.tsv"), "a")
    while not STOP.is_set():
        t = time.time()
        raw = root.get_image(0, 0, g.width, g.height, X.ZPixmap, 0xffffffff).data
        p = root.query_pointer()
        Image.frombytes("RGB", (g.width, g.height), raw, "raw", "BGRX").save(
            os.path.join(OUT, "frames", "f%05d.png" % n), compress_level=1)
        idx.write("%d\t%.4f\t%d\t%d\n" % (n, t, p.root_x, p.root_y))
        idx.flush()
        n += 1
        time.sleep(max(0, 1.0 / fps - (time.time() - t)))


class Input:
    def __init__(self):
        self.d = display.Display()

    def key(self, name, why):
        ks = XK.string_to_keysym(name) if len(name) > 1 else ord(name)
        kc = self.d.keysym_to_keycode(ks)
        shift = name.isalpha() and name.isupper()
        if shift:
            xtest.fake_input(self.d, X.KeyPress, self.d.keysym_to_keycode(XK.XK_Shift_L))
        xtest.fake_input(self.d, X.KeyPress, kc)
        xtest.fake_input(self.d, X.KeyRelease, kc)
        if shift:
            xtest.fake_input(self.d, X.KeyRelease, self.d.keysym_to_keycode(XK.XK_Shift_L))
        self.d.sync()
        focus = self.d.get_input_focus().focus
        fid = focus.id if hasattr(focus, "id") else int(focus)
        info = wm_info(self.d, focus) if hasattr(focus, "id") else {}
        log("input-key", key=name, why=why, focus=fid, focus_name=info.get("name"),
            focus_vm=info.get("vm"))

    def click(self, x, y, why):
        xtest.fake_input(self.d, X.MotionNotify, x=x, y=y)
        xtest.fake_input(self.d, X.ButtonPress, 1)
        xtest.fake_input(self.d, X.ButtonRelease, 1)
        self.d.sync()
        log("input-click", x=x, y=y, why=why)


def char_name(c):
    return {" ": "space", "\n": "Return", ".": "period", "-": "minus"}.get(c, c)


def main():
    log("start", plan=PLAN, host=os.uname().nodename,
        boot_id=open("/proc/sys/kernel/random/boot_id").read().strip())
    threads = [threading.Thread(target=event_thread, daemon=True),
               threading.Thread(target=frame_thread, daemon=True)]
    for t in threads:
        t.start()
    inp = Input()
    t0 = time.time()
    typing = PLAN.get("typing", [])
    queue = []
    for item in typing:
        for i, c in enumerate(item["text"]):
            queue.append((t0 + (item["at_ms"] + i * item.get("rate_ms", 150)) / 1000.0,
                          "key", char_name(c), "typing"))
    for c in PLAN.get("clicks_at", []):
        queue.append((t0 + c["at_ms"] / 1000.0, "click", tuple(c["xy"]), "user-click-before-call"))
    after = PLAN.get("after_prompt_focus", [])
    after_done = set()
    after2 = PLAN.get("after_prompt2", [])
    after2_done = set()
    queue.sort()
    end_t = t0 + PLAN.get("duration", 25)
    while time.time() < end_t:
        now = time.time()
        while queue and queue[0][0] <= now:
            _, kind, arg, why = queue.pop(0)
            if kind == "click":
                inp.click(arg[0], arg[1], why)
            else:
                inp.key(arg, why)
        if STATE["plan_base"] is None:
            pf, pm = STATE["prompt_focus_t"], STATE["prompt_map_t"]
            if pf:
                STATE["plan_base"], STATE["plan_base_kind"] = pf, "focus"
            elif pm and now > pm + PLAN.get("focus_wait_ms", 500) / 1000.0:
                STATE["plan_base"], STATE["plan_base_kind"] = pm, "map"
            if STATE["plan_base"]:
                log("plan-base", base=STATE["plan_base_kind"], t_base=STATE["plan_base"])
        pf = STATE["plan_base"]
        if pf:
            for i, a in enumerate(after):
                if i in after_done or now < pf + a["at_ms"] / 1000.0:
                    continue
                after_done.add(i)
                why = "after-prompt-%s+%dms" % (STATE["plan_base_kind"], a["at_ms"])
                if "key" in a:
                    inp.key(a["key"], why)
                elif a.get("click") == "center" and STATE["prompt_geom"]:
                    g = STATE["prompt_geom"]
                    inp.click(g["x"] + g["w"] // 2, g["y"] + 70, why)
                elif a.get("click") == "ok" and STATE["prompt_geom"]:
                    g = STATE["prompt_geom"]
                    inp.click(g["x"] + g["w"] - a.get("dx", 60), g["y"] + g["h"] - a.get("dy", 25), why)
                elif "click_xy" in a:
                    inp.click(a["click_xy"][0], a["click_xy"][1], why)
        p2 = STATE["prompt2_map_t"]
        if p2:
            for i, a in enumerate(after2):
                if i in after2_done or now < p2 + a["at_ms"] / 1000.0:
                    continue
                after2_done.add(i)
                inp.key(a["key"], "after-prompt2-map+%dms" % a["at_ms"])
        gone = STATE["prompt_gone_t"]
        if gone and now > gone + PLAN.get("end_after_prompt_gone_ms", 3000) / 1000.0 and not queue:
            break
        time.sleep(0.005)
    STOP.set()
    time.sleep(0.5)
    log("end", prompt_focus_t=STATE["prompt_focus_t"], prompt_gone_t=STATE["prompt_gone_t"])


if __name__ == "__main__":
    main()
