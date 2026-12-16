#!/usr/bin/env python3
# m193.py <vm> <domid> <tag> <shot_dir|-> <minimized_trials> <race_tries> <delays_us,...> <guid_log> [<reuse_trials>]
# Drives t42_guest_icccm in the qube (in place of its GUI agent) against an installed qubes-guid
# started with -v, and reads the X server state of the qube's window after each try.
#   minimized: CREATE, MINIMIZE, UNMAP, S09 (map, unmap, map with override-redirect), then
#              MSG_CONFIGURE to 0,0 so that a framed override-redirect window covers the title bar
#   race:      CREATEU (never mapped), RACE <delay>: map (managed), unmap, wait, map with override-redirect
#              plus MSG_CONFIGURE to 0,0 in the same write; qubes-guid -v -v logs the order of both
#   reuse:     CREATE, MINIMIZE, UNMAP, dom0 restores the window (the window manager maps it again),
#              RACE 1.5 s: map (the window is mapped already), unmap, wait, map with override-redirect,
#              then the same RACE once more (the next remap of that window with override-redirect)
#   quick:     CREATE (managed, framed), S09 (unmap and map with override-redirect in one write), then RACE 1.5 s
#              (the next remap with override-redirect)
# M193_TITLE, if set, is the title of the minimized-test windows (shown in the screenshots)
import os
import subprocess
import sys
import time
import hashlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import t42_dom0_measure as m  # noqa: E402
from Xlib import X  # noqa: E402


def main():
    vm, domid, tag = sys.argv[1], int(sys.argv[2]), sys.argv[3]
    shot_dir = None if sys.argv[4] == "-" else sys.argv[4]
    min_trials, race_tries = int(sys.argv[5]), int(sys.argv[6])
    delays = [int(x) for x in sys.argv[7].split(",") if x]
    guid_log = sys.argv[8]
    reuse_trials = int(sys.argv[9]) if len(sys.argv) > 9 else 0
    quick_trials = int(sys.argv[10]) if len(sys.argv) > 10 else 0
    title = os.environ.get("M193_TITLE")

    m.kill_existing_guid(domid)
    time.sleep(0.3)
    d = m.make_dpy()
    r = d.screen().root
    rg = r.get_geometry()
    sw, sh = rg.width, rg.height
    wa_prop = r.get_full_property(d.intern_atom("_NET_WORKAREA"), X.AnyPropertyType)
    wa = list(wa_prop.value)[:4] if wa_prop else None
    print("[%s] screen=%dx%d _NET_WORKAREA=%s domid=%d" % (tag, sw, sh, wa, domid), flush=True)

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

    def xdo(*args):
        return subprocess.run(["runuser", "-u", "user", "--", "env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
                               "timeout", "5", "xdotool"] + list(args), capture_output=True, text=True).stdout.strip()

    bad_min = 0
    race = []
    reuse = dict(ovr_on_root=0, framed_managed=0, other=0)
    reuse_next = dict(ovr_on_root=0, framed_managed=0, other=0)
    quick = dict(bad=0, ovr_on_root=0, framed_managed=0, other=0)
    quick_next = dict(bad=0, ovr_on_root=0, framed_managed=0, other=0)

    def classify(s, cnt):
        if s is None:
            cnt["other"] += 1
        elif s["bad"]:
            cnt["bad"] += 1
        elif not s["framed"] and s["ovr"] == 1:
            cnt["ovr_on_root"] += 1
        elif s["framed"] and s["ovr"] == 0:
            cnt["framed_managed"] += 1
        else:
            cnt["other"] += 1
    try:
        for t in range(min_trials):
            wid = 0x700 + t
            g_cmd("CREATE 0x%x 200 200 400 300 %s" % (wid, title or "t42-%s-%d" % (tag, t)))
            s0 = m.wait_state(d, wid, lambda s: s["viewable"] and s["framed"], timeout=3.5)
            title_h = s0["y"] if (s0 and s0["framed"]) else 24
            if s0 and s0["viewable"]:
                g_cmd("PAINT 0x%x %d %d" % (wid, s0["w"], s0["h"]))
            shot = os.path.join(shot_dir, "%s-min-0-normal.png" % tag) if (shot_dir and t == 0) else None
            line0, _ = m.measure_screen(d, sw, sh, wa, "  minimized trial=%d [0-normal]" % t, s0, title_h, shot)
            print(line0, flush=True)
            g_cmd("MINIMIZE 0x%x" % wid)
            s_min = m.wait_state(d, wid, lambda s: s["map"] == X.IsUnmapped, timeout=2.5)
            g_cmd("UNMAP 0x%x" % wid)
            time.sleep(0.25)
            s_unm = m.get_state(d, wid)
            print("  minimized trial=%d [1-minimized, 2-unmapped]: %s | %s" % (
                t, m.brief(s_min), m.brief(s_unm)), flush=True)
            g_cmd("S09 0x%x" % wid)
            time.sleep(0.45)
            g_cmd("SETTLE 0x%x" % wid)
            s_a = m.wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)
            print("  minimized trial=%d [3-after map/unmap/map(override-redirect)]: %s" % (t, m.brief(s_a)), flush=True)
            if s_a and s_a["viewable"]:
                g_cmd("CONFIGURE 0x%x 0 0 600 450 1" % wid)
                time.sleep(0.35)
                g_cmd("SETTLE 0x%x" % wid)
                s_c = m.get_state(d, wid)
                if s_c and s_c["viewable"]:
                    g_cmd("PAINT 0x%x %d %d" % (wid, s_c["w"], s_c["h"]))
                shot = os.path.join(shot_dir, "%s-min-4-configure-600x450.png" % tag) if (shot_dir and t == 0) else None
                line_c, met = m.measure_screen(d, sw, sh, wa, "  minimized trial=%d [4-MSG_CONFIGURE 600x450 at 0,0]" % t,
                                               s_c, title_h, shot)
                print(line_c, flush=True)
                if met and met["bad"]:
                    bad_min += 1
            g_cmd("DESTROY 0x%x" % wid)
            time.sleep(0.15)

        for t in range(reuse_trials):
            wid = 0xb00 + t
            g_cmd("CREATE 0x%x 200 200 400 300 u-%s-%d" % (wid, tag, t))
            m.wait_state(d, wid, lambda s: s["viewable"] and s["framed"], timeout=3.5)
            g_cmd("MINIMIZE 0x%x" % wid)
            m.wait_state(d, wid, lambda s: s["map"] == X.IsUnmapped, timeout=2.5)
            g_cmd("UNMAP 0x%x" % wid)
            time.sleep(0.25)
            s_unm = m.get_state(d, wid)
            if s_unm:
                xdo("windowactivate", str(s_unm["wid"]))
            s_res = m.wait_state(d, wid, lambda s: s["viewable"], timeout=2.5)
            g_cmd("RACE 0x%x 1500000" % wid)
            m.wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)
            time.sleep(0.3)
            s = m.get_state(d, wid)
            if s is not None and not s["framed"] and s["ovr"] == 1:
                reuse["ovr_on_root"] += 1
            elif s is not None and s["framed"] and s["ovr"] == 0:
                reuse["framed_managed"] += 1
            else:
                reuse["other"] += 1
            g_cmd("RACE 0x%x 1500000" % wid)
            m.wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)
            time.sleep(0.3)
            s_next = m.get_state(d, wid)
            if s_next is not None and not s_next["framed"] and s_next["ovr"] == 1:
                reuse_next["ovr_on_root"] += 1
            elif s_next is not None and s_next["framed"] and s_next["ovr"] == 0:
                reuse_next["framed_managed"] += 1
            else:
                reuse_next["other"] += 1
            print("  reuse trial=%d [restored by dom0]: %s | [map, unmap, 1.5 s, map with override-redirect]: %s | [the same once more]: %s" % (
                t, m.brief(s_res), m.brief(s), m.brief(s_next)), flush=True)
            g_cmd("DESTROY 0x%x" % wid)
            time.sleep(0.15)

        for t in range(quick_trials):
            wid = 0xc00 + t
            g_cmd("CREATE 0x%x 200 200 400 300 q-%s-%d" % (wid, tag, t))
            m.wait_state(d, wid, lambda s: s["viewable"] and s["framed"], timeout=3.5)
            g_cmd("S09 0x%x" % wid)
            m.wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)
            time.sleep(0.3)
            s_q = m.get_state(d, wid)
            classify(s_q, quick)
            g_cmd("RACE 0x%x 1500000" % wid)
            m.wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)
            time.sleep(0.3)
            s_next = m.get_state(d, wid)
            classify(s_next, quick_next)
            print("  quick trial=%d [unmap and map with override-redirect at once]: %s | [map, unmap, 1.5 s, map with override-redirect]: %s" % (
                t, m.brief(s_q), m.brief(s_next)), flush=True)
            g_cmd("DESTROY 0x%x" % wid)
            time.sleep(0.15)

        n = 0
        shot_taken = False
        for delay in delays:
            cnt = dict(bad=0, framed_managed=0, ovr_on_root=0, other=0)
            for _ in range(race_tries):
                wid = 0x900 + n
                n += 1
                g_cmd("CREATEU 0x%x 200 200 400 300 r-%s-%d" % (wid, tag, n))
                g_cmd("RACE 0x%x %d" % (wid, delay))
                m.wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)
                time.sleep(0.3)
                s = m.get_state(d, wid)
                if s is None:
                    cnt["other"] += 1
                elif s["bad"]:
                    cnt["bad"] += 1
                elif s["framed"] and s["ovr"] == 0:
                    cnt["framed_managed"] += 1
                elif not s["framed"] and s["ovr"] == 1:
                    cnt["ovr_on_root"] += 1
                else:
                    cnt["other"] += 1
                if s is not None and s["bad"] and shot_dir and not shot_taken:
                    title_h = s["y"] if s["y"] > 0 else 24
                    g_cmd("CONFIGURE 0x%x 0 0 600 450 1" % wid)
                    time.sleep(0.35)
                    g_cmd("SETTLE 0x%x" % wid)
                    s_c = m.get_state(d, wid)
                    if s_c and s_c["viewable"]:
                        g_cmd("PAINT 0x%x %d %d" % (wid, s_c["w"], s_c["h"]))
                    line_c, _ = m.measure_screen(d, sw, sh, wa, "  race delay_us=%d first framed override-redirect window, MSG_CONFIGURE 600x450 at 0,0" % delay,
                                                 s_c, title_h, os.path.join(shot_dir, "%s-race-configure-600x450.png" % tag))
                    print(line_c, flush=True)
                    shot_taken = True
                g_cmd("DESTROY 0x%x" % wid)
                time.sleep(0.1)
            race.append((delay, cnt))
            print("[%s] race delay_us=%d tries=%d: framed+override-redirect(BAD)=%d framed-managed=%d override-redirect-on-root=%d other=%d" % (
                tag, delay, race_tries, cnt["bad"], cnt["framed_managed"], cnt["ovr_on_root"], cnt["other"]), flush=True)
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

    total_bad = sum(c["bad"] for _, c in race)
    total = race_tries * len(delays)
    print("[%s] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE %d/%d" % (tag, bad_min, min_trials), flush=True)
    print("[%s] SUMMARY race: framed+override-redirect (BAD) %d/%d" % (tag, total_bad, total), flush=True)
    if reuse_trials:
        print("[%s] SUMMARY reuse after a redundant map: override-redirect on root %d, framed and managed %d, other %d (of %d)" % (
            tag, reuse["ovr_on_root"], reuse["framed_managed"], reuse["other"], reuse_trials), flush=True)
        print("[%s] SUMMARY reuse, the next remap with override-redirect: override-redirect on root %d, framed and managed %d, other %d (of %d)" % (
            tag, reuse_next["ovr_on_root"], reuse_next["framed_managed"], reuse_next["other"], reuse_trials), flush=True)
    if quick_trials:
        for label, cnt in (("quick: unmap and map with override-redirect at once", quick),
                           ("quick, the next remap with override-redirect", quick_next)):
            print("[%s] SUMMARY %s: framed+override-redirect (BAD) %d, override-redirect on root %d, framed and managed %d, other %d (of %d)" % (
                tag, label, cnt["bad"], cnt["ovr_on_root"], cnt["framed_managed"], cnt["other"], quick_trials), flush=True)


if __name__ == "__main__":
    main()
