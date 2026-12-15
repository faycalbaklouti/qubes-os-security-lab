#!/usr/bin/python3
"""usage: keepabove_d0.py  (driven: MARK lines become framebuffer captures)"""
import os
import subprocess
import time

from Xlib import X, display

U = ["runuser", "-u", "user", "--", "env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
     "XDG_RUNTIME_DIR=/run/user/1000", "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"]
os.environ.update({"DISPLAY": ":0", "XAUTHORITY": "/run/lightdm/user/xauthority"})


def state(d, tag):
    r = d.screen().root
    order = []
    for i, top in enumerate(r.query_tree().children):
        try:
            if top.get_attributes().map_state != X.IsViewable:
                continue
            for w in [top] + [c for k in top.query_tree().children for c in [k] + list(k.query_tree().children)]:
                nm = w.get_full_property(d.intern_atom("_NET_WM_NAME"), X.AnyPropertyType)
                if nm and nm.value.decode("utf-8", "replace") in ("[untrusted] Keep me on top", "dom0 xterm"):
                    st = w.get_full_property(d.intern_atom("_NET_WM_STATE"), X.AnyPropertyType)
                    g = top.get_geometry()
                    order.append((i, nm.value.decode(), [d.get_atom_name(a).replace("_NET_WM_STATE_", "") for a in (st.value if st else [])],
                                  "%dx%d+%d+%d" % (g.width, g.height, g.x, g.y)))
                    break
        except Exception:
            continue
    print("STATE %s %s" % (tag, order), flush=True)


def main():
    print("host %s boot_id %s" % (os.uname().nodename, open("/proc/sys/kernel/random/boot_id").read().strip()), flush=True)
    xt = subprocess.Popen(U + ["xterm", "-T", "dom0 xterm", "-geometry", "70x20+300+180", "-e", "sleep", "60"], cwd="/tmp")
    time.sleep(4)
    q = subprocess.Popen(["qvm-run", "-q", "-u", "user", "untrusted", "DISPLAY=:0 python3 /home/user/u50/keepabove.py /home/user/u50/keepabove.log"])
    time.sleep(3)
    d = display.Display()
    state(d, "after-qube-map")
    subprocess.run(U + ["xdotool", "search", "--name", "^dom0 xterm$", "windowactivate"], cwd="/tmp", capture_output=True)
    time.sleep(1.5)
    state(d, "after-dom0-xterm-activated")
    print("MARK ka-1-dom0-xterm-activated", flush=True)
    time.sleep(4)
    state(d, "after-above-client-message")
    print("MARK ka-2-after-above-request", flush=True)
    time.sleep(4.5)
    state(d, "after-fullscreen-client-message")
    print("MARK ka-3-after-fullscreen-request", flush=True)
    q.wait(timeout=40)
    xt.terminate()
    r = subprocess.run(["qvm-run", "-p", "-u", "user", "untrusted", "cat /home/user/u50/keepabove.log"], capture_output=True, text=True)
    print("QUBE_LOG\n" + r.stdout.strip(), flush=True)
    print("KA_DONE", flush=True)


if __name__ == "__main__":
    main()
