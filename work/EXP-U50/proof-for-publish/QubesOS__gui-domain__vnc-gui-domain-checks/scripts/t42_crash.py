#!/usr/bin/env python3
"""Stale-frame-extents abort sequence against the qubes-guid of one qube, run where that qubes-guid runs.

usage: t42_crash.py VMNAME DOMID SHOT_DIR

Normal window -> unmap -> map again with override_redirect=1 -> configure to
x=-16384, then a paint. Reports whether qubes-guid is still alive and saves
whole-screen captures before and after.
"""
import os
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import t42_dom0_measure as m  # pylint: disable=wrong-import-position

vm, domid, shot_dir = sys.argv[1], int(sys.argv[2]), sys.argv[3]
m.kill_existing_guid(domid)
time.sleep(0.2)
d = m.make_dpy()
rg = d.screen().root.get_geometry()
sw, sh = rg.width, rg.height
guest = subprocess.Popen(["qvm-run", "-p", "--no-gui", vm, "/tmp/t42_guest_icccm"],
                         stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, text=True, bufsize=1)


def expect(prefix):
    line = guest.stdout.readline().strip()
    if not line.startswith(prefix):
        raise RuntimeError("guest said %r, wanted %s" % (line, prefix))
    return line


def cmd(c):
    guest.stdin.write(c + "\n")
    guest.stdin.flush()
    return expect("OK ")


def shot(name):
    raw, _ = m.grab_root(d, sw, sh)
    m.save_png(os.path.join(shot_dir, name), raw, sw, sh)


print("guest:", expect("READY_LISTEN"), flush=True)
subprocess.run(["runuser", "-u", "user", "--", "env", "DISPLAY=:0",
                "XAUTHORITY=/run/lightdm/user/xauthority", "/usr/bin/qvm-start-daemon", vm],
               check=True)
print("guest:", expect("CONNECTED "), flush=True)
pid = int(open("/var/run/qubes/guid-running.%d" % domid).read().strip())
print("qubes-guid pid=%d exe=%s" % (pid, os.readlink("/proc/%d/exe" % pid)), flush=True)
wid = 0x900
cmd("CREATE 0x%x 200 200 400 300 u22-01" % wid)
s = m.wait_state(d, wid, lambda s: s["viewable"] and s["framed"], timeout=3.5)
print("1 normal:   ", m.brief(s), flush=True)
shot("crash-1-normal.png")
cmd("UNMAP 0x%x" % wid)
time.sleep(0.3)
print("2 unmapped: ", m.brief(m.get_state(d, wid)), flush=True)
cmd("MAPOR 0x%x" % wid)
time.sleep(0.5)
print("3 map ovr=1:", m.brief(m.get_state(d, wid)), flush=True)
shot("crash-2-mapped-or.png")
cmd("CONFIGURE 0x%x -16384 100 400 300 1" % wid)
time.sleep(0.5)
cmd("PAINT 0x%x 400 300" % wid)
time.sleep(1.5)
alive = os.path.exists("/proc/%d" % pid) and "zombie" not in open("/proc/%d/status" % pid).read()
print("4 after configure x=-16384 + paint: qubes-guid pid %d %s" % (pid, "ALIVE" if alive else "GONE"),
      flush=True)
print("  window state:", m.brief(m.get_state(d, wid)), flush=True)
shot("crash-3-after.png")
print("  qubes-guid processes now:", subprocess.run(["pgrep", "-af", "qubes-guid"], capture_output=True,
                                                     text=True).stdout.strip(), flush=True)
print("  journal:", subprocess.run(["journalctl", "-b", "--since", "-2min", "--no-pager", "-o", "cat",
                                    "-g", "qubes-guid|abort|Assertion|core"], capture_output=True,
                                   text=True).stdout.strip()[-1500:], flush=True)
try:
    os.kill(pid, 9)
except OSError:
    pass
m.kill_existing_guid(domid)
guest.stdin.write("QUIT\n")
guest.stdin.flush()
try:
    guest.wait(timeout=5)
except subprocess.TimeoutExpired:
    guest.kill()
