#!/usr/bin/env python3
"""QubesOS/qubes-issues#11050 unlock test scenario driver for a private nested Qubes OS 4.3.2 lab.

Drives the lab's real emulated keyboard and PS/2 mouse over QMP, takes full-screen QMP screendumps,
and reads dom0 state over ssh (virtio-serial). Every input event is logged with a timestamp to
run/input-events.jsonl; every run's result goes to run/results.jsonl.

usage: drive.py menu-shot              # open the user menu once and save a screenshot (to find item positions)
       drive.py run <config> <scenario> <rep>
       drive.py ensure-desktop
"""
import datetime
import json
import os
import re
import shlex
import socket
import subprocess
import sys
import time

LAB = "t11050"
VM = f"/srv/e2e/{LAB}/vm"
RUN = f"/srv/e2e/{LAB}/run"
SHOTS = f"{RUN}/shots"
FRAMES = f"{RUN}/frames"
PASSWORD = "<redacted>"
USER_MENU = (1262, 15)            # "user" button of the Action Buttons panel plugin (top right)
MENU_ITEM_X = 1265                # right end of the menu rows: a tray tooltip can cover the labels (run stock-b2)
ITEMS = json.load(open(f"{RUN}/menu-items.json")) if os.path.exists(f"{RUN}/menu-items.json") else {}
SKIP = f"{RUN}/skip-runs.txt"   # run names left out of a running batch, one per line
os.makedirs(SHOTS, exist_ok=True)
os.makedirs(FRAMES, exist_ok=True)
LOG = open(f"{RUN}/driver.log", "a", buffering=1)
EV = open(f"{RUN}/input-events.jsonl", "a", buffering=1)


def ts():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%H:%M:%S.%f")[:-3]


def log(*a):
    line = f"{ts()} " + " ".join(str(x) for x in a)
    print(line, flush=True)
    LOG.write(line + "\n")


def event(kind, **kw):
    kw.update({"t": time.time(), "kind": kind})
    EV.write(json.dumps(kw) + "\n")


class QMP:
    def __enter__(self):
        self.s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.s.settimeout(30)
        self.s.connect(f"{VM}/qmp.sock")
        self.f = self.s.makefile("rwb")
        self.f.readline()
        self.call("qmp_capabilities")
        return self

    def call(self, cmd, **args):
        o = {"execute": cmd}
        if args:
            o["arguments"] = args
        self.f.write(json.dumps(o).encode() + b"\n")
        self.f.flush()
        while True:
            r = json.loads(self.f.readline())
            if "event" not in r:
                return r

    def __exit__(self, *a):
        self.f.close()
        self.s.close()


def d0(cmd, t=120):
    r = subprocess.run(["timeout", str(t), "ssh", "-F", f"{VM}/ssh_config", "t11050-dom0", cmd],
                       capture_output=True, text=True)
    return r.stdout.strip()


def d0_console(cmd, t=60):
    # hvc1 root console: used for the suspend request, which cuts the ssh channel
    r = subprocess.run(["flock", "-w", str(t + 60), f"{VM}/hvc1.lock", "python3", "/srv/e2e/scripts/dom0-exec.py",
                        f"{VM}/hvc1.sock", cmd, str(t)], capture_output=True, text=True)
    return r.stdout.replace("\r", "").strip()


def state():
    line = d0("/root/t11050/h state")
    st = {"raw": line}
    for k in ("active", "class", "vt", "user_session", "LockedHint", "xss-lock"):
        m = re.search(rf"{k}=(\S*)", line)
        st[k] = m.group(1) if m else ""
    m = re.search(r"saver='([^']*)'", line)
    st["saver"] = m.group(1) if m else ""
    st["saver_active"] = "is active" in st["saver"]
    st["desktop"] = st["class"] == "user" and "is inactive" in st["saver"]
    return st


def mark(text):
    d0(f"/root/t11050/h mark {shlex.quote(text)}")
    log("MARK", text)


def shot(name):
    ppm = f"{SHOTS}/{name}.ppm"
    with QMP() as q:
        q.call("screendump", filename=ppm)
    from PIL import Image
    Image.open(ppm).save(f"{SHOTS}/{name}.png")
    os.remove(ppm)
    log("full-screen capture", f"{name}.png")


def burst(name, seconds, fps=3.0):
    d = f"{FRAMES}/{name}"
    os.makedirs(d, exist_ok=True)
    n = 0
    end = time.time() + seconds
    with QMP() as q:
        while time.time() < end:
            t0 = time.time()
            q.call("screendump", filename=f"{d}/{n:05d}-{t0:.2f}.ppm")
            n += 1
            time.sleep(max(0, 1 / fps - (time.time() - t0)))
    log(f"burst {name}: {n} frames in {seconds}s")


def keys(*names, hold_ms=60):
    with QMP() as q:
        q.call("send-key", keys=[{"type": "qcode", "data": k} for k in names], **{"hold-time": hold_ms})
    event("key", keys="+".join(names))
    log("keys:", "+".join(names))


def type_text(text, label):
    qmap = {"\n": "ret", " ": "spc", "-": "minus", ".": "dot", "/": "slash"}
    with QMP() as q:
        for ch in text:
            q.call("send-key", keys=[{"type": "qcode", "data": qmap.get(ch, ch)}])
            time.sleep(0.06)
    event("type", text=label)
    log("typed:", label)


def type_password():
    type_text(PASSWORD + "\n", "password + Enter")


def mouse_pos():
    out = d0("/root/t11050/h mouse")
    m = re.search(r"x:(\d+) y:(\d+)", out)
    return (int(m.group(1)), int(m.group(2))) if m else None


def move_to(x, y):
    with QMP() as q:
        for _ in range(30):
            q.call("input-send-event", events=[{"type": "rel", "data": {"axis": "x", "value": -100}},
                                              {"type": "rel", "data": {"axis": "y", "value": -100}}])
            time.sleep(0.01)
    for attempt in range(8):
        p = mouse_pos()
        if p is None:
            log("mouse position unknown")
            return False
        dx, dy = x - p[0], y - p[1]
        if abs(dx) <= 1 and abs(dy) <= 1:
            event("move", x=x, y=y)
            return True
        with QMP() as q:
            while dx or dy:
                sx = max(-4, min(4, dx))
                sy = max(-4, min(4, dy))
                q.call("input-send-event", events=[{"type": "rel", "data": {"axis": "x", "value": sx}},
                                                  {"type": "rel", "data": {"axis": "y", "value": sy}}])
                dx -= sx
                dy -= sy
                time.sleep(0.02)
    p = mouse_pos()
    event("move", x=p[0], y=p[1])
    return abs(p[0] - x) <= 2 and abs(p[1] - y) <= 2


def click(x, y, label):
    ok = move_to(x, y)
    with QMP() as q:
        q.call("input-send-event", events=[{"type": "btn", "data": {"down": True, "button": "left"}}])
        time.sleep(0.08)
        q.call("input-send-event", events=[{"type": "btn", "data": {"down": False, "button": "left"}}])
    event("click", x=x, y=y, button="left", label=label)
    log(f"click {label} at ({x},{y}) pointer-ok={ok}")


def menu(item):
    click(*USER_MENU, "user menu")
    time.sleep(1.5)
    click(MENU_ITEM_X, ITEMS[item][1], item)


def s3_exits():
    with open(f"{VM}/com1-boot.log", errors="ignore") as f:
        return f.read().count("PM: suspend exit")


def suspend_wake(name):
    # dom0 may wake by itself right after entering S3, so wait for its "PM: suspend exit" line on the serial
    # console and send QMP system_wakeup only while QEMU reports the guest as suspended
    before = s3_exits()
    out = d0_console("setsid -f bash -c 'sleep 2; systemctl suspend' </dev/null >/dev/null 2>&1; echo requested $(date -u +%T)")
    log("suspend:", out)
    resumed = False
    for _ in range(210):
        with QMP() as q:
            if q.call("query-status")["return"]["status"] == "suspended":
                q.call("system_wakeup")
                event("wakeup", how="QMP system_wakeup (stands in for opening the lid)")
                log("QEMU suspended; sent QMP system_wakeup")
        if s3_exits() > before:
            resumed = True
            break
        time.sleep(2)
    log("dom0 back from S3:", resumed)
    burst(f"{name}-resume", seconds=20)


def quick_unlock(name, locked, prompt):
    t0 = time.time()
    st = state()
    while not locked(st) and time.time() - t0 < 12:
        st = state()
    log(f"locked {time.time() - t0:.1f}s after the click:", st["raw"])
    shot(f"{name}-quick-locked")
    if st["saver_active"]:
        keys("shift")
        time.sleep(1.2)
    type_password()
    log(f"quick unlock typed {time.time() - t0:.1f}s after the click")
    return [prompt]


def unlock(name, max_prompts=4, settle=4):
    prompts = []
    for _ in range(max_prompts + 2):
        st = state()
        log("state:", st["raw"])
        if st["desktop"]:
            time.sleep(settle)
            st2 = state()
            log("state (recheck):", st2["raw"])
            if st2["desktop"]:
                break
            continue
        if st["class"] == "greeter":
            if len(prompts) >= max_prompts:
                break
            shot(f"{name}-p{len(prompts) + 1}-greeter")
            type_password()
            prompts.append("lightdm greeter")
        elif st["saver_active"]:
            keys("shift")
            time.sleep(2.5)
            st = state()
            if not st["saver_active"]:
                log("a key press was enough, no password needed")
                continue
            if len(prompts) >= max_prompts:
                break
            shot(f"{name}-p{len(prompts) + 1}-xfce")
            type_password()
            prompts.append("xfce4-screensaver")
        else:
            time.sleep(3)
            continue
        burst(f"{name}-after-p{len(prompts)}", seconds=8)
    shot(f"{name}-end")
    final = state()
    return prompts, final


def run(config, scenario, rep):
    name = f"{config}-{scenario}{rep}"
    if os.path.exists(SKIP) and name in open(SKIP).read().split():
        log("SKIPPED (listed in skip-runs.txt):", name)
        return
    mark(f"START {name}")
    t0 = time.time()
    before = state()
    log("before:", before["raw"])
    note = ""
    if not before["desktop"]:
        pre, _ = unlock(f"{name}-pre")
        note = f"session was not on the desktop at the start (idle lock); unlocked first with {pre}"
        before = state()
    prompts = []
    if scenario == "a":                      # Lock Screen from the user menu, then unlock
        menu("Lock Screen")
        time.sleep(6)
        shot(f"{name}-locked")
    elif scenario == "b":                    # Lock Screen, suspend, wake, unlock
        menu("Lock Screen")
        time.sleep(6)
        shot(f"{name}-locked")
        suspend_wake(name)
    elif scenario == "c":                    # suspend from the unlocked desktop, wake, unlock
        suspend_wake(name)
    elif scenario == "d":                    # Switch User from the user menu, then back
        menu("Switch User")
        time.sleep(6)
        shot(f"{name}-switched")
    elif scenario == "q":                    # Lock Screen, then unlock at once (before the 5 s DPMS standby)
        menu("Lock Screen")
        prompts = quick_unlock(name, lambda st: st["saver_active"], "xfce4-screensaver")
    elif scenario == "s":                    # Switch User, then log in at the greeter at once
        menu("Switch User")
        prompts = quick_unlock(name, lambda st: st["class"] == "greeter", "lightdm greeter")
    elif scenario == "p":                    # Lock Screen, then log the display's DPMS state for 10 s
        menu("Lock Screen")
        t0 = time.time()
        while time.time() - t0 < 10:
            log(f"DPMS +{time.time() - t0:.1f}s:", d0("/root/t11050-u xset q | grep -i 'monitor is'"))
        shot(f"{name}-dpms")
    more, final = unlock(name, settle=12 if scenario in "qs" else 4)
    prompts += more
    res = {"run": name, "config": config, "scenario": scenario, "rep": rep, "start": t0,
           "seconds": round(time.time() - t0, 1), "before": before["raw"], "prompts": prompts,
           "count": len(prompts), "final": final["raw"], "desktop_back": final["desktop"], "note": note}
    with open(f"{RUN}/results.jsonl", "a") as f:
        f.write(json.dumps(res) + "\n")
    mark(f"END {name} prompts={len(prompts)} {prompts}")
    log("RESULT", json.dumps(res))


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "menu-shot":
        click(*USER_MENU, "user menu")
        time.sleep(1.5)
        shot("menu-open")
        keys("esc")
    elif cmd == "ensure-desktop":
        print(unlock("ensure"))
    elif cmd == "run":
        run(sys.argv[2], sys.argv[3], int(sys.argv[4]))
    elif cmd == "state":
        print(state()["raw"])
