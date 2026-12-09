#!/usr/bin/env python3
"""
dom0 live measurement & harness driver for Trace 43:
  - part_a: #11316 / QSB-128 override_redirect=1 popup window 2px colored border
            measurement on live dom0 :0 + full-screen :0 PNG screenshot.
  - part_b: 08-MEDIUM (P4-01) ICCCM border-clip & title-bar coverage 5-trial measurement
            on live dom0 :0 (official signed 4.3.20-1.fc41 default vs qvm-features
            gui-override-redirect=disabled via real qvm_start_daemon vs CLI flag).
  - part_c: 47-MEDIUM (P4-02) short _NET_WORKAREA BadValue exit -> alive check on
            isolated dom0 Xvnc :99 (plain stock 4.3.18, plain official 4.3.20,
            Dec-08 F1-revised 4.3.18+P4, Dec-08 F1-revised 4.3.20+P4).
"""
import hashlib
import os
import signal
import struct
import subprocess
import sys
import time
import zlib
from collections import Counter

from Xlib import X, Xatom, display

GREEN = 0x00FF00
LABEL = 0xCC0000
INTERIOR_BLUE = 0x336699


def make_dpy(dpy_name=":0", xauth="/run/lightdm/user/xauthority"):
    if xauth:
        os.environ["XAUTHORITY"] = xauth
    else:
        os.environ.pop("XAUTHORITY", None)
    os.environ["DISPLAY"] = dpy_name
    return display.Display(dpy_name)


def kill_existing_guid(domid):
    subprocess.run(["pkill", "-9", "-f", rf"qubes-guid.*-d {domid}(\s|$)"], check=False)
    for prefix in ("guid-running", "guid-booting"):
        p = f"/var/run/qubes/{prefix}.{domid}"
        try:
            os.unlink(p)
        except FileNotFoundError:
            pass


def read_proc_identity(pid):
    exe = os.readlink(f"/proc/{pid}/exe")
    sha = hashlib.sha256(open(f"/proc/{pid}/exe", "rb").read()).hexdigest()
    raw_cmd = open(f"/proc/{pid}/cmdline", "rb").read().rstrip(b"\x00").split(b"\x00")
    cmdline = " ".join(tok.decode("utf-8", "replace") for tok in raw_cmd)
    return exe, sha, cmdline


def wait_guid_pid(domid, timeout=5.0):
    pidfile = f"/var/run/qubes/guid-running.{domid}"
    end = time.time() + timeout
    while time.time() < end:
        if os.path.exists(pidfile):
            txt = open(pidfile, "r", encoding="utf-8").read().strip()
            if txt.isdigit() and os.path.exists(f"/proc/{txt}/exe"):
                return int(txt)
        time.sleep(0.05)
    raise RuntimeError(f"Timed out waiting for {pidfile}")


def grab_drawable(drawable, w, h):
    raw = drawable.get_image(0, 0, w, h, X.ZPixmap, 0xFFFFFFFF).data
    if isinstance(raw, str):
        raw = raw.encode("latin-1")
    pixels = [raw[i + 2] << 16 | raw[i + 1] << 8 | raw[i] for i in range(0, w * h * 4, 4)]
    return raw, pixels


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


def find_vm_or_window(d, vmname):
    d.sync()
    r = d.screen().root
    a_vmname = d.intern_atom("_QUBES_VMNAME")

    def walk(win):
        try:
            at = win.get_attributes()
            if at.map_state == X.IsViewable and at.override_redirect:
                p = win.get_full_property(a_vmname, X.AnyPropertyType)
                if p and p.value:
                    val = p.value.decode("utf-8", "replace") if isinstance(p.value, bytes) else str(p.value)
                    if val == vmname:
                        return win
            kids = win.query_tree().children
        except Exception:
            return None
        for c in reversed(kids):
            res = walk(c)
            if res is not None:
                return res
        return None

    return walk(r)


def run_part_a(vmname, domid, guid_bin, run_tag, shot_path):
    kill_existing_guid(domid)
    time.sleep(0.2)
    d = make_dpy(":0", "/run/lightdm/user/xauthority")
    r = d.screen().root
    rg = r.get_geometry()
    sw, sh = rg.width, rg.height

    guest = subprocess.Popen(
        ["qvm-run", "-p", "-u", "root", "--no-gui", vmname, "/tmp/t43_guest_popup_and_p402 --qsb128"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )

    def g_wait(substr):
        while True:
            line = guest.stdout.readline()
            if not line:
                raise RuntimeError(f"guest EOF waiting for {substr!r}")
            line = line.rstrip("\r\n")
            print(f"[{run_tag}] {line}", flush=True)
            if substr in line:
                return line

    g_wait("LISTENING")

    conf_path = f"/var/run/qubes/guid-conf.{domid}"
    guid_cmd = [
        "runuser", "-u", "user", "--",
        "env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
        guid_bin, "-f",
        "-N", vmname,
        "-c", "0xcc0000",
        "-i", "/usr/share/icons/hicolor/128x128/devices/appvm-red.png",
        "-l", "1", "-q",
        "-C", conf_path,
        "-d", str(domid),
    ]
    guid_proc = subprocess.Popen(guid_cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    active_pid = None
    try:
        g_wait("READY win=")
        active_pid = wait_guid_pid(domid)
        active_exe, active_sha, active_cmd = read_proc_identity(active_pid)
        print(
            f"[{run_tag}] active_guid_pid={active_pid} exe={active_exe} sha256={active_sha}",
            flush=True,
        )
        print(f"[{run_tag}] active_guid_argv: {active_cmd}", flush=True)

        w = None
        end = time.time() + 3.0
        while time.time() < end:
            w = find_vm_or_window(d, vmname)
            if w is not None:
                break
            time.sleep(0.05)
        if w is None:
            raise RuntimeError(f"No mapped override_redirect window found for {vmname}")

        w.configure(stack_mode=X.Above)
        d.sync()
        time.sleep(0.20)
        at = w.get_attributes()
        wg = w.get_geometry()
        tr = w.translate_coords(r, 0, 0)
        rx, ry = -tr.x, -tr.y

        _, wpx = grab_drawable(w, wg.width, wg.height)
        root_raw, rpx = grab_drawable(r, sw, sh)
        save_png(shot_path, root_raw, sw, sh)
        shot_sha = hashlib.sha256(open(shot_path, "rb").read()).hexdigest()

        tot_border = red_win = red_root = 0
        tot_int = blue_win = 0
        for yy in range(wg.height):
            for xx in range(wg.width):
                px = wpx[yy * wg.width + xx]
                rpx_val = rpx[(ry + yy) * sw + (rx + xx)]
                if xx < 2 or xx >= wg.width - 2 or yy < 2 or yy >= wg.height - 2:
                    tot_border += 1
                    if px == LABEL:
                        red_win += 1
                    if rpx_val == LABEL:
                        red_root += 1
                else:
                    tot_int += 1
                    if px == INTERIOR_BLUE:
                        blue_win += 1
        p00 = wpx[0]
        pmid = wpx[(wg.height // 2) * wg.width + (wg.width // 2)]
        pct = 100.0 * red_win / max(tot_border, 1)
        print(
            f"[{run_tag}] DOM0_X11_INSPECT win=0x{w.id:x} vm={vmname} override_redirect={int(at.override_redirect)} "
            f"geom={wg.width}x{wg.height}+{rx}+{ry} label_color=0x{LABEL:06x} "
            f"pixel(0,0)=0x{p00:06x} pixel(center)=0x{pmid:06x} "
            f"red_border_pixels={red_win}/{tot_border} ({pct:.1f}%) root_screen_red_border={red_root}/{tot_border} "
            f"blue_interior_pixels={blue_win}/{tot_int}",
            flush=True,
        )
        print(
            f"[{run_tag}] SCREENSHOT_SAVED path={os.path.basename(shot_path)} geom={sw}x{sh} sha256={shot_sha}",
            flush=True,
        )
    finally:
        if active_pid is not None:
            try:
                os.kill(active_pid, signal.SIGKILL)
            except Exception:
                pass
        kill_existing_guid(domid)
        try:
            guest.stdin.write("QUIT\n")
            guest.stdin.flush()
            guest.wait(timeout=4)
        except Exception:
            guest.kill()
        try:
            guid_proc.wait(timeout=3)
        except Exception:
            guid_proc.kill()


# ---- Part B (ICCCM P4-01 measurement, matching t42_dom0_measure.py) ----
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
        fg = par.get_geometry() if framed else None
        fa = par.get_attributes() if framed else None
        ws = w.get_full_property(d.intern_atom("WM_STATE"), X.AnyPropertyType)
        fe = w.get_full_property(d.intern_atom("_NET_FRAME_EXTENTS"), X.AnyPropertyType)
    except Exception:
        return None
    s = dict(
        wid=w.id,
        map=at.map_state,
        ovr=int(at.override_redirect),
        framed=framed,
        x=g.x,
        y=g.y,
        w=g.width,
        h=g.height,
        rx=-tr.x,
        ry=-tr.y,
        wm_state=(int(ws.value[0]) if ws and len(ws.value) else None),
        extents=(list(fe.value)[:4] if fe and len(fe.value) >= 4 else None),
    )
    if framed:
        s.update(frame=par.id, fx=fg.x, fy=fg.y, fw=fg.width, fh=fg.height, fmap=fa.map_state)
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
        m, s["ovr"], f, s["w"], s["h"], s["rx"], s["ry"], s["wm_state"], s["extents"],
        " BAD(framed+ovr+mapped)" if s["bad"] else "",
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
    raw, img = grab_drawable(d.screen().root, sw, sh)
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
        title_pct = 100.0 * (g_hit + r_hit) / max(tot, 1)
        upper_uncovered_rows = max(0, min(title_h, s["y"]))
        line += " | wm_title_band(%dx%d@+%d+%d): qube_green=%d+guid_border=%d/%d (%.1f%% covered, upper_frame_rows_uncovered=%d)" % (
            s["fw"], title_h, s["fx"], s["fy"], g_hit, r_hit, tot, title_pct, upper_uncovered_rows
        )
    if wa:
        line += " | area=%.1f%%_workarea,%.1f%%_screen" % (
            100.0 * s["w"] * s["h"] / (wa[2] * wa[3]),
            100.0 * s["w"] * s["h"] / (sw * sh),
        )
    metrics = dict(edges=e, title_pct=title_pct, bad=s["bad"], ovr=s["ovr"], framed=s["framed"])
    return line, metrics


def run_part_b(vmname, domid, mode, guid_bin, run_tag, shot_dir, trials=5):
    kill_existing_guid(domid)
    time.sleep(0.2)
    d = make_dpy(":0", "/run/lightdm/user/xauthority")
    r = d.screen().root
    rg = r.get_geometry()
    sw, sh = rg.width, rg.height
    wa_prop = r.get_full_property(d.intern_atom("_NET_WORKAREA"), X.AnyPropertyType)
    wa = list(wa_prop.value)[:4] if wa_prop else None
    print(
        f"[{run_tag}] DISPLAY=:0 screen={sw}x{sh} _NET_WORKAREA={wa} mode={mode} guid={guid_bin} domid={domid}",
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
    print(f"[{run_tag}] guest: {ready}", flush=True)

    conf_path = f"/var/run/qubes/guid-conf.{domid}"
    guid_proc = None
    if mode == "QVM_START_DAEMON_BIN":
        py_code = (
            "import sys, qubesadmin.tools.qvm_start_daemon as qsd; "
            "qsd.GUI_DAEMON_PATH = sys.argv[1]; "
            "sys.argv = ['/usr/bin/qvm-start-daemon', sys.argv[2]]; "
            "sys.exit(qsd.main())"
        )
        launcher_cmd = [
            "runuser", "-u", "user", "--",
            "env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
            "python3", "-c", py_code, guid_bin, vmname,
        ]
        subprocess.run(launcher_cmd, check=True)
        print(f"[{run_tag}] qvm_start_daemon wrote {conf_path}:", flush=True)
        print(open(conf_path, "r", encoding="utf-8").read().strip(), flush=True)
    else:
        open(conf_path, "w", encoding="utf-8").write("# Auto-generated file, do not edit!\n\nglobal: {\n}\n")
        guid_cmd = [
            "runuser", "-u", "user", "--",
            "env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
            guid_bin, "-f",
            "-N", vmname,
            "-c", "0xcc0000",
            "-i", "/usr/share/icons/hicolor/128x128/devices/appvm-red.png",
            "-l", "1", "-q",
            "-C", conf_path,
            "-d", str(domid),
        ]
        if mode == "CLI_FLAG":
            guid_cmd.append("--override-redirect=disabled")
        guid_proc = subprocess.Popen(guid_cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)

    conn = g_expect("CONNECTED ")
    active_pid = wait_guid_pid(domid)
    active_exe, active_sha, active_cmd = read_proc_identity(active_pid)
    print(
        f"[{run_tag}] guest: {conn} | active_guid_pid={active_pid} exe={active_exe} sha256={active_sha}",
        flush=True,
    )
    print(f"[{run_tag}] active_guid_argv: {active_cmd}", flush=True)

    bad_count = 0
    max_title_pct = 0.0
    try:
        for t in range(trials):
            wid = 0x700 + t
            g_cmd(f"CREATE 0x{wid:x} 200 200 400 300 t43-{run_tag}-{t}")
            s0 = wait_state(d, wid, lambda s: s["viewable"] and s["framed"], timeout=3.5)
            title_h = s0["y"] if (s0 and s0["framed"]) else 24
            if s0 and s0["viewable"]:
                g_cmd(f"PAINT 0x{wid:x} {s0['w']} {s0['h']}")
            shot0 = os.path.join(shot_dir, f"{run_tag}-t0-0-normal.png") if (shot_dir and t == 0) else None
            line0, _ = measure_screen(d, sw, sh, wa, f"  trial={t} [0-normal]", s0, title_h, shot0)
            if t == 0:
                _, img0 = grab_drawable(r, sw, sh)
                if s0 and s0["framed"] and title_h > 4:
                    samples = [
                        img0[(s0["fy"] + yy) * sw + (s0["fx"] + s0["fw"] // 2 + dx)]
                        for yy in range(2, title_h - 2)
                        for dx in range(-20, 21)
                    ]
                    top_rgb, top_cnt = Counter(samples).most_common(1)[0]
                    line0 += f" | xfwm4_title_dominant_rgb=0x{top_rgb:06x}({top_cnt}/{len(samples)})"
            print(line0, flush=True)

            g_cmd(f"MINIMIZE 0x{wid:x}")
            s_min = wait_state(d, wid, lambda s: s["map"] == X.IsUnmapped, timeout=2.5)
            g_cmd(f"UNMAP 0x{wid:x}")
            time.sleep(0.25)
            s_unm = get_state(d, wid)
            if t == 0:
                st_label = "WITHDRAWN_ON_ROOT" if (s_unm and not s_unm["framed"]) else "STILL_IN_WM_FRAME"
                print(
                    f"  trial={t} [1-minimized->2-unmap]: min=({brief(s_min)}) after_unmap=({brief(s_unm)} => {st_label})",
                    flush=True,
                )

            g_cmd(f"S09 0x{wid:x}")
            time.sleep(0.45)
            g_cmd(f"SETTLE 0x{wid:x}")
            s_a = wait_state(d, wid, lambda s: s["viewable"], timeout=1.5)

            if s_a and s_a["viewable"]:
                g_cmd(f"CONFIGURE 0x{wid:x} 0 0 400 300 1")
                time.sleep(0.30)
                g_cmd(f"SETTLE 0x{wid:x}")
                s_b = get_state(d, wid)
                if s_b and s_b["viewable"]:
                    g_cmd(f"PAINT 0x{wid:x} {s_b['w']} {s_b['h']}")
                shot_b = os.path.join(shot_dir, f"{run_tag}-t0-B-400x300.png") if (shot_dir and t == 0) else None
                line_b, met_b = measure_screen(d, sw, sh, wa, f"  trial={t} [B-400x300@0,0]", s_b, title_h, shot_b)
                if met_b:
                    max_title_pct = max(max_title_pct, met_b["title_pct"])
                if t == 0:
                    print(line_b, flush=True)

                g_cmd(f"CONFIGURE 0x{wid:x} 0 0 600 450 1")
                time.sleep(0.35)
                g_cmd(f"SETTLE 0x{wid:x}")
                s_c = get_state(d, wid)
                if s_c and s_c["viewable"]:
                    g_cmd(f"PAINT 0x{wid:x} {s_c['w']} {s_c['h']}")
                shot_c = os.path.join(shot_dir, f"{run_tag}-t0-C-600x450.png") if (shot_dir and t == 0) else None
                line_c, met_c = measure_screen(d, sw, sh, wa, f"  trial={t} [C-600x450@0,0]", s_c, title_h, shot_c)
                print(line_c, flush=True)
                if met_c:
                    max_title_pct = max(max_title_pct, met_c["title_pct"])
                    if met_c["bad"]:
                        bad_count += 1

                if t == 0:
                    g_cmd(f"FULLSCREEN 0x{wid:x}")
                    time.sleep(0.45)
                    g_cmd(f"SETTLE 0x{wid:x}")
                    s_d = get_state(d, wid)
                    if s_d and s_d["viewable"]:
                        g_cmd(f"PAINT 0x{wid:x} {s_d['w']} {s_d['h']}")
                    shot_d = os.path.join(shot_dir, f"{run_tag}-t0-D-fullscreen.png") if shot_dir else None
                    th_d = s_d["y"] if (s_d and s_d["framed"] and s_d["y"] > 0) else title_h
                    line_d, _ = measure_screen(d, sw, sh, wa, f"  trial={t} [D-fullscreen]", s_d, th_d, shot_d)
                    print(line_d, flush=True)
            else:
                print(f"  trial={t} [A-after-S09]: {brief(s_a)} (window withdrawn/unmapped)", flush=True)

            g_cmd(f"DESTROY 0x{wid:x}")
            time.sleep(0.15)
    finally:
        try:
            os.kill(active_pid, signal.SIGKILL)
        except Exception:
            pass
        kill_existing_guid(domid)
        try:
            guest.stdin.write("QUIT\n")
            guest.stdin.flush()
            guest.wait(timeout=5)
        except Exception:
            guest.kill()
        if guid_proc is not None:
            try:
                guid_proc.wait(timeout=3)
            except Exception:
                guid_proc.kill()

    print(
        f"[{run_tag}] SUMMARY: trials={trials} framed_ovr_bad_states={bad_count}/{trials} "
        f"max_title_band_covered={max_title_pct:.1f}% active_exe={active_exe}({active_sha[:16]})",
        flush=True,
    )


# ---- Part C (P4-02 short _NET_WORKAREA on isolated Xvnc :99) ----
def run_part_c(vmname, domid, guid_bin, run_tag):
    kill_existing_guid(domid)
    time.sleep(0.2)
    d99 = make_dpy(":99", None)
    r99 = d99.screen().root
    rg = r99.get_geometry()
    rw, rh = rg.width, rg.height
    a_wa = d99.intern_atom("_NET_WORKAREA")
    a_cd = d99.intern_atom("_NET_CURRENT_DESKTOP")

    r99.change_property(a_wa, Xatom.CARDINAL, 32, [0, 0, rw, rh], X.PropModeReplace)
    r99.change_property(a_cd, Xatom.CARDINAL, 32, [0], X.PropModeReplace)
    d99.sync()
    print(f"[{run_tag}] P402_INIT display=:99 root={rw}x{rh} current_desktop=0 workarea_entries=1", flush=True)

    guest = subprocess.Popen(
        ["qvm-run", "-p", "-u", "root", "--no-gui", vmname, "/tmp/t43_guest_popup_and_p402 --p402"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )

    def g_wait(substr):
        while True:
            line = guest.stdout.readline()
            if not line:
                raise RuntimeError(f"guest EOF waiting for {substr!r}")
            line = line.rstrip("\r\n")
            print(f"[{run_tag}] {line}", flush=True)
            if substr in line:
                return line

    g_wait("LISTENING")

    conf_path = f"/var/run/qubes/guid-conf.{domid}"
    open(conf_path, "w", encoding="utf-8").write("# Auto-generated file, do not edit!\n\nglobal: {\n}\n")
    guid_cmd = [
        "runuser", "-u", "user", "--",
        "env", "DISPLAY=:99",
        guid_bin, "-f",
        "-N", vmname,
        "-c", "0xcc0000",
        "-i", "/usr/share/icons/hicolor/128x128/devices/appvm-red.png",
        "-l", "1", "-q",
        "-C", conf_path,
        "-d", str(domid),
    ]
    guid_proc = subprocess.Popen(guid_cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    active_pid = None
    try:
        g_wait("MAPPED win=0x300200")
        active_pid = wait_guid_pid(domid)
        active_exe, active_sha, _ = read_proc_identity(active_pid)
        print(
            f"[{run_tag}] active_guid_pid={active_pid} exe={active_exe} sha256={active_sha}",
            flush=True,
        )

        # Trigger P4-02: _NET_CURRENT_DESKTOP=2 while _NET_WORKAREA has only 1 entry (4 cardinals < long_offset 8)
        r99.change_property(a_wa, Xatom.CARDINAL, 32, [0, 0, rw, rh], X.PropModeReplace)
        r99.change_property(a_cd, Xatom.CARDINAL, 32, [2], X.PropModeReplace)
        d99.sync()
        print(
            f"[{run_tag}] P402_MISMATCH_SET display=:99 current_desktop=2 workarea_entries=1 (long_offset=8 > nitems=4)",
            flush=True,
        )

        end = time.time() + 1.6
        exited = False
        while time.time() < end:
            if guid_proc.poll() is not None or not os.path.exists(f"/proc/{active_pid}"):
                exited = True
                break
            time.sleep(0.05)

        guest.stdin.write("CHECK\n")
        guest.stdin.flush()
        res_line = g_wait("RESULT=")
        vchan_res = res_line.split("RESULT=", 1)[1].strip()

        if exited:
            rc = guid_proc.wait(timeout=3)
            out_txt = guid_proc.stdout.read().strip() if guid_proc.stdout else ""
            for ln in out_txt.splitlines()[:10]:
                print(f"[{run_tag}] guid_stderr: {ln}", flush=True)
            print(
                f"[{run_tag}] DOM0_P402_RESULT guid_state=EXITED exit_code={rc} guest_vchan={vchan_res} "
                f"active_exe={active_exe}({active_sha[:16]})",
                flush=True,
            )
        else:
            # Kill active qubes-guid BEFORE closing guest vchan so restart_guid never re-execs /usr/bin/qubes-guid
            try:
                os.kill(active_pid, signal.SIGKILL)
            except Exception:
                pass
            guid_proc.wait(timeout=3)
            out_txt = guid_proc.stdout.read().strip() if guid_proc.stdout else ""
            for ln in out_txt.splitlines()[:10]:
                print(f"[{run_tag}] guid_stderr: {ln}", flush=True)
            print(
                f"[{run_tag}] DOM0_P402_RESULT guid_state=ALIVE exits=0 guest_vchan={vchan_res} "
                f"active_exe={active_exe}({active_sha[:16]})",
                flush=True,
            )
    finally:
        if active_pid is not None:
            try:
                os.kill(active_pid, signal.SIGKILL)
            except Exception:
                pass
        kill_existing_guid(domid)
        try:
            guest.stdin.write("QUIT\n")
            guest.stdin.flush()
            guest.wait(timeout=4)
        except Exception:
            guest.kill()
        if guid_proc.poll() is None:
            guid_proc.kill()


if __name__ == "__main__":
    sub = sys.argv[1]
    if sub == "part_a":
        run_part_a(sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5], sys.argv[6])
    elif sub == "part_b":
        shots = sys.argv[7] if sys.argv[7] != "-" else None
        run_part_b(sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5], sys.argv[6], shots, int(sys.argv[8]))
    elif sub == "part_c":
        run_part_c(sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5])
    else:
        raise SystemExit(f"Unknown subcommand: {sub}")
