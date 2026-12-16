#!/usr/bin/env python3
# m193wd.py <vm> <domid> <tag> <shot_dir|-> <trials> <guid_log>
# The withdraw check for qubes-gui-daemon#193 (ICCCM 4.1.4): drives t42_guest_icccm in the qube (in place of its
# GUI agent) against an installed qubes-guid started with -v, and reads the X server state of the qube's window
# after each step:
#   CREATE (managed, framed), MINIMIZE (the window manager unmaps it, WM_STATE Iconic), UNMAP (MSG_UNMAP: does the
#   window manager withdraw it: parent back to root, WM_STATE Withdrawn or gone, no _NET_CLIENT_LIST entry),
#   MAP 0 (the remap still shows the window), then UNMAP and MAP 1 at once (immediate reuse with override-redirect),
#   then UNMAP, 1.5 s, MAP 1 (delayed reuse). A try is WITHDRAWN when the window left the window manager after
#   MSG_UNMAP, and KEPT when it stayed framed. Reuse results: popup (override-redirect on the root window, legitimate),
#   managed (framed, no override-redirect), BAD (override-redirect inside a frame), other.
# M193_TITLE, if set, is the window title (shown in the screenshots and the taskbar)
import os
import subprocess
import sys
import time
import hashlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import t42_dom0_measure as m  # noqa: E402
from Xlib import X  # noqa: E402


def client_list(d):
    r = d.screen().root
    p = r.get_full_property(d.intern_atom("_NET_CLIENT_LIST"), X.AnyPropertyType)
    return set(p.value) if p else set()


def desc(s, cl):
    if s is None:
        return "none"
    return "%s in_client_list=%s" % (m.brief(s), "yes" if s["wid"] in cl else "no")


def classify(s):
    if s is None:
        return "other"
    if s["bad"]:
        return "BAD"
    if not s["framed"] and s["ovr"] == 1 and s["viewable"]:
        return "popup"
    if s["framed"] and s["ovr"] == 0 and s["viewable"]:
        return "managed"
    return "other"


def main():
    vm, domid, tag = sys.argv[1], int(sys.argv[2]), sys.argv[3]
    shot_dir = None if sys.argv[4] == "-" else sys.argv[4]
    trials = int(sys.argv[5])
    guid_log = sys.argv[6]
    title = os.environ.get("M193_TITLE")

    m.kill_existing_guid(domid)
    time.sleep(0.3)
    d = m.make_dpy()
    r = d.screen().root
    rg = r.get_geometry()
    sw, sh = rg.width, rg.height
    print("[%s] screen=%dx%d domid=%d" % (tag, sw, sh, domid), flush=True)

    guest = subprocess.Popen(["qvm-run", "-p", "--no-gui", vm, "/tmp/t42_guest_icccm"],
                             stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                             stderr=subprocess.STDOUT, text=True, bufsize=1)

    def g_expect(prefix):
        line = guest.stdout.readline()
        if not line:
            raise RuntimeError("guest EOF while expecting %s" % prefix)
        line = line.strip()
        if not line.startswith(prefix):
            raise RuntimeError("guest unexpected %r (wanted %s)" % (line, prefix))
        return line

    def g_cmd(cmd):
        guest.stdin.write(cmd + "\n")
        guest.stdin.flush()
        return g_expect("OK ")

    print("[%s] guest: %s" % (tag, g_expect("READY_LISTEN")), flush=True)
    conf = "/var/run/qubes/guid-conf.%d" % domid
    logf = open(guid_log, "w")
    guid = subprocess.Popen(
        ["runuser", "-u", "user", "--", "env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
         "/usr/bin/qubes-guid", "-f", "-N", vm, "-c", "0xcc0000",
         "-i", "/usr/share/icons/hicolor/128x128/devices/appvm-red.png",
         "-l", "1", "-q", "-C", conf, "-d", str(domid), "-v", "-v"],
        stdout=logf, stderr=subprocess.STDOUT)
    conn = g_expect("CONNECTED ")
    pid = int(open("/var/run/qubes/guid-running.%d" % domid).read().strip())
    sha = hashlib.sha256(open("/proc/%d/exe" % pid, "rb").read()).hexdigest()
    print("[%s] guest: %s | qubes-guid pid=%d exe=%s sha256=%s args=-v -v" % (
        tag, conn, pid, os.readlink("/proc/%d/exe" % pid), sha[:16]), flush=True)

    def shot(name):
        if not shot_dir:
            return
        d.sync()
        time.sleep(0.4)
        raw, _ = m.grab_root(d, sw, sh)
        m.save_png(os.path.join(shot_dir, "%s-%s.png" % (tag, name)), raw, sw, sh)

    withdrawn = kept = other = 0
    remap_ok = 0
    imm = dict(popup=0, managed=0, BAD=0, other=0)
    dly = dict(popup=0, managed=0, BAD=0, other=0)
    try:
        for t in range(trials):
            wid = 0xd00 + t
            g_cmd("CREATE 0x%x 200 200 400 300 %s" % (wid, title or "w-%s-%d" % (tag, t)))
            s0 = m.wait_state(d, wid, lambda s: s["viewable"] and s["framed"], timeout=3.5)
            if s0 and s0["viewable"]:
                g_cmd("PAINT 0x%x %d %d" % (wid, s0["w"], s0["h"]))
            time.sleep(0.3)
            print("  withdraw trial=%d [0-mapped]: %s" % (t, desc(s0, client_list(d))), flush=True)
            if t == 0:
                shot("wd-0-mapped")
            g_cmd("MINIMIZE 0x%x" % wid)
            s_min = m.wait_state(d, wid, lambda s: s["map"] == X.IsUnmapped, timeout=2.5)
            time.sleep(0.3)
            print("  withdraw trial=%d [1-minimized by the qube]: %s" % (t, desc(s_min, client_list(d))), flush=True)
            if t == 0:
                shot("wd-1-minimized")
            g_cmd("UNMAP 0x%x" % wid)
            s_wd = m.wait_state(d, wid, lambda s: not s["framed"], timeout=2.0)
            time.sleep(0.3)
            s_wd = m.get_state(d, wid)
            cl = client_list(d)
            verdict = "other"
            if s_wd is not None and not s_wd["framed"] and s_wd["wid"] not in cl:
                verdict = "WITHDRAWN"
                withdrawn += 1
            elif s_wd is not None and s_wd["framed"]:
                verdict = "KEPT"
                kept += 1
            else:
                other += 1
            print("  withdraw trial=%d [2-after MSG_UNMAP]: %s => %s" % (t, desc(s_wd, cl), verdict), flush=True)
            if t == 0:
                shot("wd-2-after-unmap")
            g_cmd("MAP 0x%x 0" % wid)
            s_re = m.wait_state(d, wid, lambda s: s["viewable"] and s["framed"], timeout=3.5)
            time.sleep(0.3)
            if s_re and s_re["viewable"]:
                g_cmd("PAINT 0x%x %d %d" % (wid, s_re["w"], s_re["h"]))
            c_re = classify(s_re)
            if c_re == "managed":
                remap_ok += 1
            print("  withdraw trial=%d [3-mapped again by the qube]: %s => %s" % (t, desc(s_re, client_list(d)), c_re), flush=True)
            if t == 0:
                shot("wd-3-remapped")
            g_cmd("UNMAP 0x%x" % wid)
            g_cmd("MAP 0x%x 1" % wid)
            s_imm = m.wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)
            time.sleep(0.3)
            s_imm = m.get_state(d, wid)
            c_imm = classify(s_imm)
            imm[c_imm] += 1
            print("  withdraw trial=%d [4-unmap and map with override-redirect at once]: %s => %s" % (t, desc(s_imm, client_list(d)), c_imm), flush=True)
            g_cmd("UNMAP 0x%x" % wid)
            time.sleep(1.5)
            g_cmd("MAP 0x%x 1" % wid)
            s_dly = m.wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)
            time.sleep(0.3)
            s_dly = m.get_state(d, wid)
            c_dly = classify(s_dly)
            dly[c_dly] += 1
            print("  withdraw trial=%d [5-unmap, 1.5 s, map with override-redirect]: %s => %s" % (t, desc(s_dly, client_list(d)), c_dly), flush=True)
            g_cmd("DESTROY 0x%x" % wid)
            time.sleep(0.2)
    finally:
        try:
            os.kill(pid, 9)
        except Exception:
            pass
        m.kill_existing_guid(domid)
        try:
            guest.stdin.write("QUIT\n")
            guest.stdin.flush()
            guest.wait(timeout=5)
        except Exception:
            guest.kill()
        try:
            guid.wait(timeout=3)
        except Exception:
            guid.kill()
        logf.close()

    print("[%s] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn %d, kept in the frame %d, other %d (of %d)" % (
        tag, withdrawn, kept, other, trials), flush=True)
    print("[%s] SUMMARY withdraw, mapped again by the qube: managed and shown %d (of %d)" % (tag, remap_ok, trials), flush=True)
    print("[%s] SUMMARY withdraw, unmap and map with override-redirect at once: popup %d, managed %d, BAD %d, other %d (of %d)" % (
        tag, imm["popup"], imm["managed"], imm["BAD"], imm["other"], trials), flush=True)
    print("[%s] SUMMARY withdraw, unmap, 1.5 s, map with override-redirect: popup %d, managed %d, BAD %d, other %d (of %d)" % (
        tag, dly["popup"], dly["managed"], dly["BAD"], dly["other"], trials), flush=True)


if __name__ == "__main__":
    main()
