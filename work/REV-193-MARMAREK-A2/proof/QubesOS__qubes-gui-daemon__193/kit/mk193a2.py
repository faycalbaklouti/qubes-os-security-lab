#!/usr/bin/env python3
# mk193.py <vm> <tag> <shot_dir>: must-keep-working checks with the qube's normal GUI agent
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


run_in_vm("xterm -title test-terminal -geometry 70x12+150+150 -e sleep 300")
xt = find("test-terminal", 60)
end = time.time() + 10
while xt is not None and time.time() < end and state(xt)["map"] != "viewable":
    time.sleep(0.2)
s = state(xt) if xt else None
check("xterm is managed: framed, not override-redirect", bool(s and s["framed"] and not s["ovr"] and s["map"] == "viewable"), fmt(s) if s else "not found")
shot("xterm-managed")
if xt is None:
    sys.exit("xterm window not found")

run_in_vm("/tmp/orclient menu")
w = find("orclient-menu", 10)
time.sleep(1.5)
s = state(w) if w else None
check("override-redirect popup (orclient menu) maps on root", bool(s and s["ovr"] and not s["framed"] and s["map"] == "viewable"), fmt(s) if s else "not found")
shot("orclient-menu")
subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill -f 'orclient menu'"], check=False)
if only == "menu":
    subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill xterm"], check=False)
    sys.exit(0)

xdo("windowminimize", str(xt.id))
time.sleep(1.5)
s = state(xt)
check("xterm minimizes (WM_STATE IconicState)", s["wm_state"] == 3 and s["map"] != "viewable", fmt(s))
xdo("windowactivate", str(xt.id))
time.sleep(1.5)
s = state(xt)
check("xterm restores, framed again", s["framed"] and s["map"] == "viewable" and not s["ovr"], fmt(s))

for mode, expect in (("released", "override-redirect on root"), ("quick", "reported"), ("large", "loses override-redirect"),
                     ("grow", "loses override-redirect when it grows"), ("demote", "maps again as a managed window")):
    run_in_vm("/tmp/orclient %s" % mode)
    w = find("orclient-%s" % mode, 10)
    time.sleep(3.5 if mode == "demote" else 2.5)
    s = state(w) if w else None
    if mode == "released":
        ok = bool(s and s["ovr"] and not s["framed"] and s["map"] == "viewable")
    elif mode in ("large", "grow", "demote"):
        ok = bool(s and not s["ovr"] and s["framed"] and s["map"] == "viewable")
    else:
        ok = s is not None
    check("orclient %s: %s" % (mode, expect), ok, fmt(s) if s else "not found")
    shot("orclient-%s" % mode)
    subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill -f 'orclient %s'" % mode], check=False)
    time.sleep(1)

run_in_vm("zenity --info --title=test-dialog --text=test-dialog")
w = find("test-dialog", 20)
time.sleep(1)
s = state(w) if w else None
check("zenity dialog is managed: framed, not override-redirect", bool(s and s["framed"] and not s["ovr"] and s["map"] == "viewable"), fmt(s) if s else "not found")
shot("zenity-dialog")
subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill -x zenity"], check=False)


def popups(exclude):
    out = []
    for w, n, chain in qube_windows():
        if w.id == exclude:
            continue
        try:
            st = state(w)
        except Exception:
            continue
        if st["ovr"] and not st["framed"] and st["map"] == "viewable":
            out.append(st)
    return out


run_in_vm("xfce4-terminal --disable-server --title=test-gtk --geometry=70x12+260+160 -x sleep 300")
term = find("test-gtk", 20)
time.sleep(1.5)
before = popups(term.id) if term else []
if term:
    xdo("mousemove", "--window", str(term.id), "120", "60", "click", "3")
    time.sleep(1.5)
after = popups(term.id) if term else []
check("GTK context menu (xfce4-terminal right-click) maps on root", bool(term and len(after) > len(before)),
      ("override-redirect windows %d -> %d: " % (len(before), len(after)) + ("; ".join(fmt(st) for st in after) or "none")) if term else "terminal not found")
shot("gtk-context-menu")
xdo("key", "Escape")
subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill -f 'title=test-gtk'"], check=False)
time.sleep(1)

owner = d.get_selection_owner(d.intern_atom("_NET_SYSTEM_TRAY_S0"))
run_in_vm("/tmp/orclient tray")
time.sleep(5)
docked = []
for w, n, chain in qube_windows():
    st = state(w)
    if "xfce4-panel" in [c.lower() for c in chain if c] and st["w"] <= 64 and st["h"] <= 64:
        docked.append(st)
check("tray icon (XEmbed dock request) docks in the panel", bool(docked),
      ("dom0 tray owner 0x%x; " % owner.id if owner else "no dom0 tray; ") + ("; ".join(fmt(st) for st in docked) or "none"))
shot("tray")
subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill -f 'orclient tray'"], check=False)

panel = subprocess.run(["pgrep", "-u", "user", "-x", "xfce4-panel"], capture_output=True, text=True).stdout.split()[0]
keep = ("DISPLAY=", "XAUTHORITY=", "DBUS_SESSION_BUS_ADDRESS=", "XDG_RUNTIME_DIR=", "SESSION_MANAGER=", "HOME=", "PATH=", "USER=", "LOGNAME=", "LANG=")
senv = [e for e in open("/proc/%s/environ" % panel, "rb").read().decode(errors="replace").split("\0") if e.startswith(keep)]
subprocess.run(["env", "-i"] + senv + ["runuser", "-u", "user", "--", "setsid", "-f", "xfwm4", "--replace"],
               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
time.sleep(5)
print("   xfwm4 after --replace: %s" % subprocess.run(["pgrep", "-a", "-u", "user", "xfwm4"], capture_output=True, text=True).stdout.strip(), flush=True)
s = state(xt)
check("after xfwm4 --replace the xterm is framed again", s["framed"] and not s["ovr"] and s["map"] == "viewable", fmt(s))
shot("after-xfwm4-replace")
# the new xfwm4 can come up without the panel's strut; leave the shared desktop as it was
if workarea() != wa0:
    subprocess.run(["env", "-i"] + senv + ["runuser", "-u", "user", "--", "xfce4-panel", "-r"],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
    time.sleep(8)
    print("   work area after xfwm4 --replace differed from %s; xfce4-panel restarted: %s" % (wa0, workarea()), flush=True)

subprocess.run(["qvm-run", "-q", "--no-gui", vm, "pkill xterm; pkill -f orclient"], check=False)
subprocess.run(["runuser", "-u", "user", "--", "pkill", "-x", "xfce4-notifyd"], check=False)
for p in procs:
    try:
        p.wait(timeout=5)
    except Exception:
        p.kill()
