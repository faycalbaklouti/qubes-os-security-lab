#!/usr/bin/env python3
# mk193b.py <vm> <tag> <shot_dir>: must-keep-working checks with the qube's normal GUI agent; every check waits
# (bounded) for its expected state instead of a fixed time, and an app is started once more if no window appears
import os
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import t42_dom0_measure as m  # noqa: E402
from Xlib import X  # noqa: E402

vm, tag, shot_dir = sys.argv[1], sys.argv[2], sys.argv[3]
only = sys.argv[4] if len(sys.argv) > 4 else ""
UENV = ["env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority"]
d = m.make_dpy()
root = d.screen().root
A_WA = d.intern_atom("_NET_WORKAREA")


def workarea():
    p = root.get_full_property(A_WA, X.AnyPropertyType)
    return list(p.value)[:4] if p else None


wa0 = workarea()
A_NAME = d.intern_atom("_QUBES_VMNAME")
A_TITLE = d.intern_atom("_NET_WM_NAME")
procs = []


def run_in_vm(cmd):
    p = subprocess.Popen(["qvm-run", "-q", vm, cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    procs.append(p)


def qube_windows():
    out = []

    def walk(w, depth, chain):
        try:
            kids = w.query_tree().children
        except Exception:
            return
        for c in kids:
            try:
                p = c.get_full_property(A_NAME, X.AnyPropertyType)
            except Exception:
                p = None
            name = None
            try:
                nw = c.get_full_property(A_TITLE, X.AnyPropertyType)
                name = nw.value.decode(errors="replace") if nw is not None else None
            except Exception:
                pass
            if p is not None and p.value:
                v = p.value.decode() if isinstance(p.value, bytes) else str(p.value)
                if v == vm:
                    out.append((c, name, chain))
            if depth > 0:
                cls = None
                try:
                    cls = c.get_wm_class()
                except Exception:
                    pass
                walk(c, depth - 1, chain + [cls[1] if cls else None])
    walk(root, 6, [])
    return out


def state(w):
    d.sync()
    at = w.get_attributes()
    g = w.get_geometry()
    par = w.query_tree().parent
    ws = w.get_full_property(d.intern_atom("WM_STATE"), X.AnyPropertyType)
    return dict(ovr=int(at.override_redirect), framed=par.id != root.id,
                map={0: "unmapped", 1: "unviewable", 2: "viewable"}[at.map_state],
                w=g.width, h=g.height, wm_state=int(ws.value[0]) if ws and len(ws.value) else None)


def find(title, timeout=8):
    end = time.time() + timeout
    while time.time() < end:
        for w, name, chain in qube_windows():
            if name and title in name:
                return w
        time.sleep(0.3)
    return None


def fmt(s):
    return "ovr=%d %s %s %dx%d wm_state=%s" % (s["ovr"], "framed" if s["framed"] else "on-root", s["map"], s["w"], s["h"], s["wm_state"])


def shot(name):
    rg = root.get_geometry()
    raw, _ = m.grab_root(d, rg.width, rg.height)
    path = os.path.join(shot_dir, "%s-%s.png" % (tag, name))
    m.save_png(path, raw, rg.width, rg.height)
    print("   screenshot %s" % path, flush=True)


def xdo(*args):
    return subprocess.run(["runuser", "-u", "user", "--"] + UENV + ["timeout", "5", "xdotool"] + list(args),
                          capture_output=True, text=True).stdout.strip()


def check(label, ok, detail):
    print("[%s] %-58s %s  (%s)" % (tag, label, "PASS" if ok else "FAIL", detail), flush=True)



MANAGED = lambda s: s["framed"] and not s["ovr"] and s["map"] == "viewable"
POPUP = lambda s: s["ovr"] and not s["framed"] and s["map"] == "viewable"


def wait_state(w, pred, timeout=15):
    end = time.time() + timeout
    s = None
    while time.time() < end:
        try:
            s = state(w)
        except Exception:
            s = None
        if s is not None and pred(s):
            return s, True
        time.sleep(0.2)
    return s, False


def launch(cmd, title, timeout=30):
    for attempt in range(2):
        run_in_vm(cmd)
        w = find(title, timeout)
        if w is not None:
            return w
        print("   %s: no window after %d s, starting it once more" % (title, timeout), flush=True)
    return None


def gone(title, timeout=10):
    end = time.time() + timeout
    while time.time() < end and find(title, 0.3) is not None:
        time.sleep(0.2)


def vmkill(pattern, title):
    subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill -f '%s'" % pattern], check=False)
    gone(title)


def expect(label, w, pred, timeout=15, what=None):
    if w is None:
        check(label, False, "not found")
        return None
    s, ok = wait_state(w, pred, timeout)
    check(label, ok, fmt(s) if s else "gone")
    return s


xt = launch("xterm -title test-terminal -geometry 70x12+150+150 -e sleep 900", "test-terminal")
expect("xterm is managed: framed, not override-redirect", xt, MANAGED)
shot("xterm-managed")
if xt is None:
    sys.exit("xterm window not found")

w = launch("/tmp/orclient menu", "orclient-menu", 20)
expect("override-redirect popup (orclient menu) maps on root", w, POPUP)
shot("orclient-menu")
vmkill("orclient menu", "orclient-menu")

xdo("windowminimize", str(xt.id))
expect("xterm minimizes (WM_STATE IconicState)", xt, lambda s: s["wm_state"] == 3 and s["map"] != "viewable", 10)
xdo("windowactivate", str(xt.id))
expect("xterm restores, framed again", xt, MANAGED, 10)

w = launch("/tmp/orclient released", "orclient-released", 20)
expect("orclient released: override-redirect on root", w, POPUP)
shot("orclient-released")
vmkill("orclient released", "orclient-released")

outcome = dict(managed=0, popup=0, not_shown=0, other=0)
for i in range(5):
    w = launch("/tmp/orclient quick", "orclient-quick", 20)
    s, ok = wait_state(w, lambda s: s["map"] == "viewable", 15) if w else (None, False)
    if s is None:
        k = "other"
    elif not ok:
        k = "not_shown"
    elif MANAGED(s):
        k = "managed"
    elif POPUP(s):
        k = "popup"
    else:
        k = "other"
    outcome[k] += 1
    print("   orclient quick try %d: %s (%s)" % (i, k, fmt(s) if s else "not found"), flush=True)
    if i == 0:
        shot("orclient-quick")
    vmkill("orclient quick", "orclient-quick")
print("[%s] orclient quick, 5 tries (withdrawn and mapped again with override-redirect at once): managed %d, popup %d, not shown after 15 s %d, other %d" % (
    tag, outcome["managed"], outcome["popup"], outcome["not_shown"], outcome["other"]), flush=True)

for mode, label in (("large", "orclient large: loses override-redirect"),
                    ("grow", "orclient grow: loses override-redirect when it grows"),
                    ("demote", "orclient demote: maps again as a managed window")):
    w = launch("/tmp/orclient %s" % mode, "orclient-%s" % mode, 20)
    expect(label, w, MANAGED)
    shot("orclient-%s" % mode)
    vmkill("orclient %s" % mode, "orclient-%s" % mode)

w = launch("zenity --info --title=test-dialog --text=test-dialog", "test-dialog", 30)
expect("zenity dialog is managed: framed, not override-redirect", w, MANAGED)
shot("zenity-dialog")
subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill -x zenity"], check=False)
gone("test-dialog")


def popups(exclude):
    out = []
    for w, n, chain in qube_windows():
        if w.id == exclude:
            continue
        try:
            st = state(w)
        except Exception:
            continue
        if POPUP(st):
            out.append(st)
    return out


term = launch("xfce4-terminal --disable-server --title=test-gtk --geometry=70x12+260+160 -x sleep 900", "test-gtk", 30)
ts = expect("xfce4-terminal is managed", term, MANAGED)
before = popups(term.id) if term else []
after = before
if term and ts is not None and MANAGED(ts):
    xdo("mousemove", "--window", str(term.id), "120", "60", "click", "3")
    end = time.time() + 10
    while time.time() < end:
        after = popups(term.id)
        if len(after) > len(before):
            break
        time.sleep(0.2)
check("GTK context menu (xfce4-terminal right-click) maps on root", bool(term and len(after) > len(before)),
      ("override-redirect windows %d -> %d: " % (len(before), len(after)) + ("; ".join(fmt(st) for st in after) or "none")) if term else "terminal not found")
shot("gtk-context-menu")
xdo("key", "Escape")
vmkill("title=test-gtk", "test-gtk")

owner = d.get_selection_owner(d.intern_atom("_NET_SYSTEM_TRAY_S0"))
run_in_vm("/tmp/orclient tray")
docked = []
end = time.time() + 20
while time.time() < end and not docked:
    for w, n, chain in qube_windows():
        try:
            st = state(w)
        except Exception:
            continue
        if "xfce4-panel" in [c.lower() for c in chain if c] and st["w"] <= 64 and st["h"] <= 64:
            docked.append(st)
    time.sleep(0.3)
check("tray icon (XEmbed dock request) docks in the panel", bool(docked),
      ("dom0 tray owner 0x%x; " % owner.id if owner else "no dom0 tray; ") + ("; ".join(fmt(st) for st in docked) or "none"))
shot("tray")
subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill -f 'orclient tray'"], check=False)

panel = subprocess.run(["pgrep", "-u", "user", "-x", "xfce4-panel"], capture_output=True, text=True).stdout.split()[0]
keep = ("DISPLAY=", "XAUTHORITY=", "DBUS_SESSION_BUS_ADDRESS=", "XDG_RUNTIME_DIR=", "SESSION_MANAGER=", "HOME=", "PATH=", "USER=", "LOGNAME=", "LANG=")
senv = [e for e in open("/proc/%s/environ" % panel, "rb").read().decode(errors="replace").split("\0") if e.startswith(keep)]
subprocess.run(["env", "-i"] + senv + ["runuser", "-u", "user", "--", "setsid", "-f", "xfwm4", "--replace"],
               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
print("   xfwm4 after --replace: %s" % subprocess.run(["pgrep", "-a", "-u", "user", "xfwm4"], capture_output=True, text=True).stdout.strip(), flush=True)
expect("after xfwm4 --replace the xterm is framed again", xt, MANAGED, 20)
shot("after-xfwm4-replace")
if workarea() != wa0:
    subprocess.run(["env", "-i"] + senv + ["runuser", "-u", "user", "--", "xfce4-panel", "-r"],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
    end = time.time() + 15
    while time.time() < end and workarea() != wa0:
        time.sleep(0.5)
    print("   work area after xfwm4 --replace differed from %s; xfce4-panel restarted: %s" % (wa0, workarea()), flush=True)

subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill xterm; pkill -f orclient"], check=False)
subprocess.run(["runuser", "-u", "user", "--", "pkill", "-x", "xfce4-notifyd"], check=False)
for p in procs:
    try:
        p.wait(timeout=5)
    except Exception:
        p.kill()
