#!/usr/bin/env python3
import hashlib
import os
import signal
import struct
import subprocess
import sys
import time
import zlib
from collections import Counter

from Xlib import X, display

GREEN = 0x00FF00
LABEL = 0xCC0000


def make_dpy():
    os.environ.setdefault("DISPLAY", ":0")
    os.environ.setdefault("XAUTHORITY", "/run/lightdm/user/xauthority")
    return display.Display(os.environ["DISPLAY"])


def kill_existing_guid(domid):
    subprocess.run(["pkill", "-9", "-f", f"qubes-guid.*-d {domid}(\\s|$)"], check=False)
    for prefix in ("guid-running", "guid-booting"):
        p = f"/var/run/qubes/{prefix}.{domid}"
        try:
            os.unlink(p)
        except FileNotFoundError:
            pass


def find_client(d, remote_wid):
    d.sync()
    r = d.screen().root
    a = d.intern_atom("_QUBES_VMWINDOWID")

    def walk(win, depth):
        try:
            kids = win.query_tree().children
        except Exception:
            return None
        for c in kids:
            try:
                p = c.get_full_property(a, X.AnyPropertyType)
            except Exception:
                p = None
            if p and len(p.value) and p.value[0] == remote_wid:
                return c
            if depth > 0:
                res = walk(c, depth - 1)
                if res is not None:
                    return res
        return None

    return walk(r, 3)


def get_state(d, remote_wid):
    r = d.screen().root
    w = find_client(d, remote_wid)
    if w is None:
        return None
    try:
        at = w.get_attributes()
        g = w.get_geometry()
        par = w.query_tree().parent
        tr = w.translate_coords(r, 0, 0)
        framed = par.id != r.id
        top = w
        while top.query_tree().parent.id != r.id:
            top = top.query_tree().parent
        fg = top.get_geometry() if framed else None
        fa = top.get_attributes() if framed else None
        ws = w.get_full_property(d.intern_atom("WM_STATE"), X.AnyPropertyType)
        fe = w.get_full_property(d.intern_atom("_NET_FRAME_EXTENTS"), X.AnyPropertyType)
    except Exception:
        return None
    s = dict(
        wid=w.id,
        map=at.map_state,
        ovr=int(at.override_redirect),
        framed=framed,
        x=(-tr.x - fg.x) if framed else g.x,
        y=(-tr.y - fg.y) if framed else g.y,
        w=g.width,
        h=g.height,
        rx=-tr.x,
        ry=-tr.y,
        wm_state=(int(ws.value[0]) if ws and len(ws.value) else None),
        extents=(list(fe.value)[:4] if fe and len(fe.value) >= 4 else None),
    )
    if framed:
        s.update(frame=top.id, wrapper=par.id if par.id != top.id else None,
                 fx=fg.x, fy=fg.y, fw=fg.width, fh=fg.height, fmap=fa.map_state)
    s["bad"] = bool(framed and s["ovr"] == 1 and at.map_state != X.IsUnmapped)
    s["viewable"] = at.map_state == X.IsViewable
    return s


def wait_state(d, remote_wid, pred, timeout=3.5):
    end = time.time() + timeout
    while time.time() < end:
        s = get_state(d, remote_wid)
        if s is not None and pred(s):
            return s
        time.sleep(0.03)
    return get_state(d, remote_wid)


def brief(s):
    if s is None:
        return "none"
    m = {X.IsUnmapped: "unmapped", X.IsUnviewable: "unviewable", X.IsViewable: "viewable"}.get(s["map"], str(s["map"]))
    if s["framed"]:
        f = "framed(frame=%dx%d+%d+%d client@frame+%d+%d)" % (
            s["fw"], s["fh"], s["fx"], s["fy"], s["x"], s["y"]
        )
    else:
        f = "on-root"
    return "%s ovr=%d %s client=%dx%d root+%d+%d wm_state=%s extents=%s%s" % (
        m,
        s["ovr"],
        f,
        s["w"],
        s["h"],
        s["rx"],
        s["ry"],
        s["wm_state"],
        s["extents"],
        " BAD(framed+ovr+mapped)" if s["bad"] else "",
    )


def grab_root(d, sw, sh):
    raw = d.screen().root.get_image(0, 0, sw, sh, X.ZPixmap, 0xFFFFFFFF).data
    if isinstance(raw, str):
        raw = raw.encode("latin-1")
    return raw, [raw[i + 2] << 16 | raw[i + 1] << 8 | raw[i] for i in range(0, sw * sh * 4, 4)]


def save_png(path, raw, w, h):
    rows = bytearray()
    for r in range(h):
        rows.append(0)
        line = raw[r * w * 4 : (r + 1) * w * 4]
        rgb = bytearray(w * 3)
        rgb[0::3] = line[2::4]
        rgb[1::3] = line[1::4]
        rgb[2::3] = line[0::4]
        rows += rgb

    def chunk(t, data):
        c = struct.pack(">I", len(data)) + t + data
        return c + struct.pack(">I", zlib.crc32(t + data) & 0xFFFFFFFF)

    with open(path, "wb") as f:
        f.write(
            b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(rows), 6))
            + chunk(b"IEND", b"")
        )


def visible_rect(s, sw, sh):
    x0, y0, x1, y1 = s["rx"], s["ry"], s["rx"] + s["w"], s["ry"] + s["h"]
    if s["framed"]:
        x0, y0 = max(x0, s["fx"]), max(y0, s["fy"])
        x1, y1 = min(x1, s["fx"] + s["fw"]), min(y1, s["fy"] + s["fh"])
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, sw), min(y1, sh)
    return x0, y0, max(x1 - x0, 0), max(y1 - y0, 0)


def edge_report(img, sw, sh, x0, y0, w, h, color, bw=2):
    def strip(xa, ya, xb, yb):
        hit = tot = 0
        for yy in range(max(ya, 0), min(yb, sh)):
            for xx in range(max(xa, 0), min(xb, sw)):
                tot += 1
                if img[yy * sw + xx] == color:
                    hit += 1
        return hit, tot

    return dict(
        top=strip(x0, y0, x0 + w, y0 + bw),
        bottom=strip(x0, y0 + h - bw, x0 + w, y0 + h),
        left=strip(x0, y0, x0 + bw, y0 + h),
        right=strip(x0 + w - bw, y0, x0 + w, y0 + h),
    )


def count_in(img, sw, sh, x0, y0, w, h, color):
    hit = tot = 0
    for yy in range(max(y0, 0), min(y0 + h, sh)):
        for xx in range(max(x0, 0), min(x0 + w, sw)):
            tot += 1
            if img[yy * sw + xx] == color:
                hit += 1
    return hit, tot


def measure_screen(d, sw, sh, wa, tag, s, title_h, shot_path=None):
    d.sync()
    time.sleep(0.22)
    raw, img = grab_root(d, sw, sh)
    if shot_path:
        save_png(shot_path, raw, sw, sh)
    if s is None or not s["viewable"]:
        return "%s: %s (not viewable)" % (tag, brief(s)), None
    vx, vy, vw, vh = visible_rect(s, sw, sh)
    e = edge_report(img, sw, sh, vx, vy, vw, vh, LABEL, bw=2)
    edges = " ".join("%s=%d/%d" % (k, e[k][0], e[k][1]) for k in ("top", "bottom", "left", "right"))
    line = "%s: %s | vis_qube=%dx%d+%d+%d | border_0xcc0000(%s)" % (
        tag, brief(s), vw, vh, vx, vy, edges
    )
    title_pct = 0.0
    if s["framed"] and title_h > 0:
        g_hit, tot = count_in(img, sw, sh, s["fx"], s["fy"], s["fw"], title_h, GREEN)
        r_hit, _ = count_in(img, sw, sh, s["fx"], s["fy"], s["fw"], title_h, LABEL)
        title_pct = 100.0 * g_hit / max(tot, 1)
        upper_uncovered_rows = max(0, min(title_h, s["y"]))
        line += " | wm_title_band(%dx%d@+%d+%d): qube_green=%d/%d (%.1f%% covered by qube content; label-colour px=%d, the Breeze title bar itself is the label colour) upper_frame_rows_uncovered=%d" % (
            s["fw"], title_h, s["fx"], s["fy"], g_hit, tot, title_pct, r_hit, upper_uncovered_rows
        )
    if wa:
        line += " | area=%.1f%%_workarea,%.1f%%_screen" % (
            100.0 * s["w"] * s["h"] / (wa[2] * wa[3]),
            100.0 * s["w"] * s["h"] / (sw * sh),
        )
    metrics = dict(edges=e, title_pct=title_pct, bad=s["bad"], ovr=s["ovr"], framed=s["framed"])
    return line, metrics


def run_suite(vmname, domid, guid_bin, run_tag, shot_dir, trials=5, extra_guid_args=None):
    kill_existing_guid(domid)
    time.sleep(0.2)

    d = make_dpy()
    r = d.screen().root
    rg = r.get_geometry()
    sw, sh = rg.width, rg.height
    wa_prop = r.get_full_property(d.intern_atom("_NET_WORKAREA"), X.AnyPropertyType)
    wa = list(wa_prop.value)[:4] if wa_prop else None
    print(
        "[%s] DISPLAY=:0 screen=%dx%d _NET_WORKAREA=%s guid=%s domid=%d"
        % (run_tag, sw, sh, wa, guid_bin, domid),
        flush=True,
    )

    guest = subprocess.Popen(
        ["qvm-run", "-p", "--no-gui", vmname, "/tmp/t42_guest_icccm"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )

    def g_expect(prefix):
        line = guest.stdout.readline()
        if not line:
            raise RuntimeError("guest EOF while expecting %s" % prefix)
        line = line.strip()
        if not line.startswith(prefix):
            raise RuntimeError("guest unexpected %r (wanted %s)" % (line, prefix))
        return line

    def g_cmd(cmd_str):
        guest.stdin.write(cmd_str + "\n")
        guest.stdin.flush()
        return g_expect("OK ")

    ready = g_expect("READY_LISTEN")
    print("[%s] guest: %s" % (run_tag, ready), flush=True)

    conf_path = "/var/run/qubes/guid-conf.%d" % domid
    if guid_bin == "QVM_START_DAEMON":
        launcher_cmd = [
            "runuser",
            "-u",
            "user",
            "--",
            "env",
            "DISPLAY=:0",
            "XAUTHORITY=/run/lightdm/user/xauthority",
            "/usr/bin/qvm-start-daemon",
            "--kde",
            vmname,
        ]
        subprocess.run(launcher_cmd, check=True)
        print("[%s] qvm-start-daemon wrote %s:" % (run_tag, conf_path), flush=True)
        print(open(conf_path, "r", encoding="utf-8").read().strip(), flush=True)
        guid_proc = None
    else:
        guid_cmd = [
            "runuser",
            "-u",
            "user",
            "--",
            "env",
            "DISPLAY=:0",
            "XAUTHORITY=/run/lightdm/user/xauthority",
            guid_bin,
            "-f",
            "-N",
            vmname,
            "-c",
            "0xcc0000",
            "-i",
            "/usr/share/icons/hicolor/128x128/devices/appvm-red.png",
            "-l",
            "1",
            "-q",
            "-C",
            conf_path,
            "-d",
            str(domid),
        ]
        if extra_guid_args:
            guid_cmd.extend(extra_guid_args)
        guid_proc = subprocess.Popen(guid_cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)

    conn = g_expect("CONNECTED ")
    pidfile = f"/var/run/qubes/guid-running.{domid}"
    active_pid = int(open(pidfile, "r", encoding="utf-8").read().strip())
    active_exe = os.readlink(f"/proc/{active_pid}/exe")
    active_sha = hashlib.sha256(open(f"/proc/{active_pid}/exe", "rb").read()).hexdigest()
    print(
        "[%s] guest: %s | active_guid_pid=%d exe=%s sha256=%s"
        % (run_tag, conn, active_pid, active_exe, active_sha[:16]),
        flush=True,
    )

    bad_count = 0
    try:
        for t in range(trials):
            wid = 0x700 + t
            g_cmd("CREATE 0x%x 200 200 400 300 t42-%s-%d" % (wid, run_tag, t))
            s0 = wait_state(d, wid, lambda s: s["viewable"] and s["framed"], timeout=3.5)
            title_h = s0["y"] if (s0 and s0["framed"]) else 24
            if s0 and s0["viewable"]:
                g_cmd("PAINT 0x%x %d %d" % (wid, s0["w"], s0["h"]))
            shot0 = os.path.join(shot_dir, "%s-t0-0-normal.png" % run_tag) if (shot_dir and t == 0) else None
            line0, _ = measure_screen(d, sw, sh, wa, "  trial=%d [0-normal]" % t, s0, title_h, shot0)
            if t == 0:
                _, img0 = grab_root(d, sw, sh)
                if s0 and s0["framed"] and title_h > 4:
                    samples = [
                        img0[(s0["fy"] + yy) * sw + (s0["fx"] + s0["fw"] // 2 + dx)]
                        for yy in range(2, title_h - 2)
                        for dx in range(-20, 21)
                    ]
                    top_rgb, top_cnt = Counter(samples).most_common(1)[0]
                    line0 += " | xfwm4_title_dominant_rgb=0x%06x(%d/%d)" % (top_rgb, top_cnt, len(samples))
            print(line0, flush=True)

            g_cmd("MINIMIZE 0x%x" % wid)
            s_min = wait_state(d, wid, lambda s: s["map"] == X.IsUnmapped, timeout=2.5)
            g_cmd("UNMAP 0x%x" % wid)
            time.sleep(0.25)
            s_unm = get_state(d, wid)
            if t == 0:
                print(
                    "  trial=%d [1-minimized->2-unmap]: min=(%s) after_unmap=(%s => %s)"
                    % (
                        t,
                        brief(s_min),
                        brief(s_unm),
                        "WITHDRAWN_ON_ROOT" if (s_unm and not s_unm["framed"]) else "STILL_IN_WM_FRAME",
                    ),
                    flush=True,
                )

            g_cmd("S09 0x%x" % wid)
            time.sleep(0.45)
            g_cmd("SETTLE 0x%x" % wid)
            s_a = wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)

            if s_a and s_a["viewable"]:
                g_cmd("CONFIGURE 0x%x 0 0 400 300 1" % wid)
                time.sleep(0.30)
                g_cmd("SETTLE 0x%x" % wid)
                s_b = get_state(d, wid)
                if s_b and s_b["viewable"]:
                    g_cmd("PAINT 0x%x %d %d" % (wid, s_b["w"], s_b["h"]))
                shot_b = os.path.join(shot_dir, "%s-t0-B-400x300.png" % run_tag) if (shot_dir and t == 0) else None
                line_b, _ = measure_screen(d, sw, sh, wa, "  trial=%d [B-400x300@0,0]" % t, s_b, title_h, shot_b)
                if t == 0:
                    print(line_b, flush=True)

                # 600x450: larger than the 408x328 frame in both dimensions, <90% workarea (27.5%),
                # and fits within 1280x800 from Xfwm4 centered frame (436+600=1036<=1280, 258+450=708<=800)
                g_cmd("CONFIGURE 0x%x 0 0 600 450 1" % wid)
                time.sleep(0.35)
                g_cmd("SETTLE 0x%x" % wid)
                s_c = get_state(d, wid)
                if s_c and s_c["viewable"]:
                    g_cmd("PAINT 0x%x %d %d" % (wid, s_c["w"], s_c["h"]))
                shot_c = os.path.join(shot_dir, "%s-t0-C-600x450.png" % run_tag) if (shot_dir and t == 0) else None
                line_c, met_c = measure_screen(d, sw, sh, wa, "  trial=%d [C-600x450@0,0]" % t, s_c, title_h, shot_c)
                print(line_c, flush=True)
                if met_c and met_c["bad"]:
                    bad_count += 1

                if t == 0:
                    g_cmd("FULLSCREEN 0x%x" % wid)
                    time.sleep(0.45)
                    g_cmd("SETTLE 0x%x" % wid)
                    s_d = get_state(d, wid)
                    if s_d and s_d["viewable"]:
                        g_cmd("PAINT 0x%x %d %d" % (wid, s_d["w"], s_d["h"]))
                    shot_d = os.path.join(shot_dir, "%s-t0-D-fullscreen.png" % run_tag) if shot_dir else None
                    th_d = s_d["y"] if (s_d and s_d["framed"] and s_d["y"] > 0) else title_h
                    line_d, _ = measure_screen(d, sw, sh, wa, "  trial=%d [D-fullscreen]" % t, s_d, th_d, shot_d)
                    print(line_d, flush=True)
            else:
                print("  trial=%d [A-after-S09]: %s (window withdrawn/unmapped)" % (t, brief(s_a)), flush=True)

            g_cmd("DESTROY 0x%x" % wid)
            time.sleep(0.15)
    finally:
        # Terminate active qubes-guid BEFORE guest closes vchan, preventing vchan_register_at_eof(restart_guid)
        # from re-execing /usr/bin/qubes-guid for the next run!
        try:
            os.kill(active_pid, signal.SIGKILL)
        except Exception:
            pass
        kill_existing_guid(domid)
        try:
            guest.stdin.write("QUIT\n")
            guest.stdin.flush()
        except Exception:
            pass
        try:
            guest.wait(timeout=5)
        except Exception:
            guest.kill()
        if guid_proc is not None:
            try:
                guid_proc.wait(timeout=3)
            except Exception:
                guid_proc.kill()

    print(
        "[%s] SUMMARY: trials=%d framed_ovr_bad_states=%d/%d active_exe=%s(%s)"
        % (run_tag, trials, bad_count, trials, active_exe, active_sha[:16]),
        flush=True,
    )


if __name__ == "__main__":
    vmname = sys.argv[1]
    domid = int(sys.argv[2])
    guid_bin = sys.argv[3]
    run_tag = sys.argv[4]
    shot_dir = sys.argv[5] if sys.argv[5] != "-" else None
    trials = int(sys.argv[6]) if len(sys.argv) > 6 else 5
    run_suite(vmname, domid, guid_bin, run_tag, shot_dir, trials=trials)
