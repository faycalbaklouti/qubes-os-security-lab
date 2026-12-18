#!/usr/bin/env python3
import ctypes
import json
import os
import pathlib
import select
import signal
import subprocess
import sys
import time

os.environ["DISPLAY"] = ":0"
if os.path.exists("/run/lightdm/user/xauthority"):
    os.environ["XAUTHORITY"] = "/run/lightdm/user/xauthority"

x11 = ctypes.CDLL("libX11.so.6")
try:
    xext = ctypes.CDLL("libXext.so.6")
except OSError:
    xext = None

Display_p = ctypes.c_void_p
Window = ctypes.c_ulong
Atom = ctypes.c_ulong


class XWindowAttributes(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("width", ctypes.c_int),
        ("height", ctypes.c_int),
        ("border_width", ctypes.c_int),
        ("depth", ctypes.c_int),
        ("visual", ctypes.c_void_p),
        ("root", Window),
        ("c_class", ctypes.c_int),
        ("bit_gravity", ctypes.c_int),
        ("win_gravity", ctypes.c_int),
        ("backing_store", ctypes.c_int),
        ("backing_planes", ctypes.c_ulong),
        ("backing_pixel", ctypes.c_ulong),
        ("save_under", ctypes.c_int),
        ("colormap", ctypes.c_ulong),
        ("map_installed", ctypes.c_int),
        ("map_state", ctypes.c_int),
        ("all_event_masks", ctypes.c_long),
        ("your_event_mask", ctypes.c_long),
        ("do_not_propagate_mask", ctypes.c_long),
        ("override_redirect", ctypes.c_int),
        ("screen", ctypes.c_void_p),
    ]


class XErrorEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("display", Display_p),
        ("resourceid", ctypes.c_ulong),
        ("serial", ctypes.c_ulong),
        ("error_code", ctypes.c_ubyte),
        ("request_code", ctypes.c_ubyte),
        ("minor_code", ctypes.c_ubyte),
    ]


ERR_HANDLER = ctypes.CFUNCTYPE(ctypes.c_int, Display_p, ctypes.POINTER(XErrorEvent))


def _ignore_x_error(_dpy, _err):
    return 0


_c_err_handler = ERR_HANDLER(_ignore_x_error)
x11.XSetErrorHandler(_c_err_handler)

x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XOpenDisplay.restype = Display_p
x11.XDefaultScreen.argtypes = [Display_p]
x11.XDefaultScreen.restype = ctypes.c_int
x11.XRootWindow.argtypes = [Display_p, ctypes.c_int]
x11.XRootWindow.restype = Window
x11.XInternAtom.argtypes = [Display_p, ctypes.c_char_p, ctypes.c_int]
x11.XInternAtom.restype = Atom
x11.XGetAtomName.argtypes = [Display_p, Atom]
x11.XGetAtomName.restype = ctypes.c_void_p
x11.XFree.argtypes = [ctypes.c_void_p]
x11.XSync.argtypes = [Display_p, ctypes.c_int]
x11.XGetInputFocus.argtypes = [Display_p, ctypes.POINTER(Window), ctypes.POINTER(ctypes.c_int)]
x11.XQueryTree.argtypes = [
    Display_p, Window, ctypes.POINTER(Window), ctypes.POINTER(Window),
    ctypes.POINTER(ctypes.POINTER(Window)), ctypes.POINTER(ctypes.c_uint),
]
x11.XQueryTree.restype = ctypes.c_int
x11.XGetWindowAttributes.argtypes = [Display_p, Window, ctypes.POINTER(XWindowAttributes)]
x11.XGetWindowAttributes.restype = ctypes.c_int
x11.XTranslateCoordinates.argtypes = [
    Display_p, Window, Window, ctypes.c_int, ctypes.c_int,
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int), ctypes.POINTER(Window),
]
x11.XTranslateCoordinates.restype = ctypes.c_int
x11.XGetWindowProperty.argtypes = [
    Display_p, Window, Atom, ctypes.c_long, ctypes.c_long, ctypes.c_int, Atom,
    ctypes.POINTER(Atom), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_void_p),
]
x11.XGetWindowProperty.restype = ctypes.c_int
x11.XGetTransientForHint.argtypes = [Display_p, Window, ctypes.POINTER(Window)]
x11.XGetTransientForHint.restype = ctypes.c_int

if xext is not None:
    xext.XShapeQueryExtents.argtypes = [
        Display_p, Window,
        ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
        ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint),
        ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
        ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint),
    ]
    xext.XShapeQueryExtents.restype = ctypes.c_int


class XInspector:
    def __init__(self):
        self.dpy = x11.XOpenDisplay(None)
        if not self.dpy:
            raise RuntimeError("XOpenDisplay failed")
        self.scr = x11.XDefaultScreen(self.dpy)
        self.root = x11.XRootWindow(self.dpy, self.scr)

    def sync(self):
        x11.XSync(self.dpy, 0)

    def atom(self, name):
        return x11.XInternAtom(self.dpy, name.encode(), 0)

    def atom_name(self, a):
        if not a:
            return None
        p = x11.XGetAtomName(self.dpy, a)
        if not p:
            return None
        s = ctypes.string_at(p).decode("utf-8", errors="replace")
        x11.XFree(p)
        return s

    def get_prop_raw(self, win, prop_name):
        act_type = Atom(0)
        act_fmt = ctypes.c_int(0)
        nitems = ctypes.c_ulong(0)
        bytes_after = ctypes.c_ulong(0)
        data = ctypes.c_void_p(0)
        rc = x11.XGetWindowProperty(
            self.dpy, Window(win), self.atom(prop_name), 0, 1024, 0, Atom(0),
            ctypes.byref(act_type), ctypes.byref(act_fmt),
            ctypes.byref(nitems), ctypes.byref(bytes_after), ctypes.byref(data),
        )
        if rc != 0 or act_type.value == 0 or not data.value:
            if data.value:
                x11.XFree(data)
            return None, 0, 0, b""
        if act_fmt.value == 8:
            raw = ctypes.string_at(data.value, nitems.value)
        elif act_fmt.value == 16:
            arr = (ctypes.c_ushort * nitems.value).from_address(data.value)
            raw = list(arr)
        elif act_fmt.value == 32:
            arr = (ctypes.c_ulong * nitems.value).from_address(data.value)
            raw = [int(v) for v in arr]
        else:
            raw = b""
        x11.XFree(data)
        return act_type.value, act_fmt.value, nitems.value, raw

    def get_str(self, win, prop_name):
        _, fmt, _, raw = self.get_prop_raw(win, prop_name)
        if fmt != 8 or not raw:
            return None
        parts = [p.decode("utf-8", errors="replace") for p in raw.rstrip(b"\x00").split(b"\x00")]
        return parts[0] if len(parts) == 1 else parts

    def get_ints(self, win, prop_name):
        _, fmt, _, raw = self.get_prop_raw(win, prop_name)
        return raw if fmt == 32 else None

    def get_atoms(self, win, prop_name):
        vals = self.get_ints(win, prop_name)
        if vals is None:
            return []
        return [self.atom_name(v) for v in vals]

    def get_transient_for(self, win):
        tw = Window(0)
        if x11.XGetTransientForHint(self.dpy, Window(win), ctypes.byref(tw)):
            return tw.value
        return 0

    def get_focus(self):
        self.sync()
        fw = Window(0)
        rev = ctypes.c_int(0)
        x11.XGetInputFocus(self.dpy, ctypes.byref(fw), ctypes.byref(rev))
        return fw.value, rev.value

    def get_net_active(self):
        self.sync()
        vals = self.get_ints(self.root, "_NET_ACTIVE_WINDOW")
        return vals[0] if vals else 0

    def get_attrs(self, win):
        wa = XWindowAttributes()
        if not x11.XGetWindowAttributes(self.dpy, Window(win), ctypes.byref(wa)):
            return None
        rx = ctypes.c_int(0)
        ry = ctypes.c_int(0)
        child = Window(0)
        x11.XTranslateCoordinates(
            self.dpy, Window(win), self.root, 0, 0,
            ctypes.byref(rx), ctypes.byref(ry), ctypes.byref(child),
        )
        return {
            "x": wa.x,
            "y": wa.y,
            "root_x": rx.value,
            "root_y": ry.value,
            "width": wa.width,
            "height": wa.height,
            "depth": wa.depth,
            "map_state": wa.map_state,
            "override_redirect": wa.override_redirect,
        }

    def get_shape(self, win):
        if xext is None:
            return None
        bs, bx, by = ctypes.c_int(0), ctypes.c_int(0), ctypes.c_int(0)
        bw, bh = ctypes.c_uint(0), ctypes.c_uint(0)
        cs, cx, cy = ctypes.c_int(0), ctypes.c_int(0), ctypes.c_int(0)
        cw, ch = ctypes.c_uint(0), ctypes.c_uint(0)
        xext.XShapeQueryExtents(
            self.dpy, Window(win),
            ctypes.byref(bs), ctypes.byref(bx), ctypes.byref(by), ctypes.byref(bw), ctypes.byref(bh),
            ctypes.byref(cs), ctypes.byref(cx), ctypes.byref(cy), ctypes.byref(cw), ctypes.byref(ch),
        )
        return {"bounding_shaped": bs.value, "clip_shaped": cs.value}

    def query_children(self, win):
        r_ret = Window(0)
        p_ret = Window(0)
        children_p = ctypes.POINTER(Window)()
        nchild = ctypes.c_uint(0)
        rc = x11.XQueryTree(
            self.dpy, Window(win), ctypes.byref(r_ret), ctypes.byref(p_ret),
            ctypes.byref(children_p), ctypes.byref(nchild),
        )
        if not rc:
            return 0, []
        res = [children_p[i] for i in range(nchild.value)] if children_p else []
        if children_p:
            x11.XFree(children_p)
        return p_ret.value, res

    def top_ancestor_under_root(self, win):
        cur = win
        visited = set()
        while cur and cur != self.root and cur not in visited:
            visited.add(cur)
            parent, _ = self.query_children(cur)
            if parent == self.root:
                return cur
            cur = parent
        return win

    def root_stack_index(self, win):
        top = self.top_ancestor_under_root(win)
        _, root_children = self.query_children(self.root)
        try:
            return root_children.index(top), len(root_children), top
        except ValueError:
            return -1, len(root_children), top

    def all_windows_dfs(self, start=None, max_depth=4):
        if start is None:
            start = self.root
        out = []

        def walk(w, d):
            _, ch = self.query_children(w)
            for c in ch:
                out.append(c)
                if d < max_depth:
                    walk(c, d + 1)

        walk(start, 1)
        return out

    def find_vm_window(self, vmname, remote_winid_int=None):
        self.sync()
        for w in reversed(self.all_windows_dfs()):
            v = self.get_str(w, "_QUBES_VMNAME")
            if v != vmname:
                continue
            if remote_winid_int is not None:
                rw = self.get_ints(w, "_QUBES_VMWINDOWID")
                if not rw or rw[0] != remote_winid_int:
                    continue
            return w
        return 0

    def find_dom0_window(self, title_sub=None, class_sub=None, only_viewable=True):
        self.sync()
        for w in reversed(self.all_windows_dfs()):
            if self.get_str(w, "_QUBES_VMNAME") is not None:
                continue
            attrs = self.get_attrs(w)
            if not attrs:
                continue
            if only_viewable and attrs["map_state"] != 2:
                continue
            nm = self.get_str(w, "_NET_WM_NAME") or self.get_str(w, "WM_NAME") or ""
            if isinstance(nm, list):
                nm = " ".join(nm)
            cls = self.get_str(w, "WM_CLASS") or ""
            if isinstance(cls, list):
                cls = ":".join(cls)
            if title_sub and title_sub not in nm:
                continue
            if class_sub and class_sub.lower() not in cls.lower():
                continue
            return w
        return 0

    def describe_win(self, win):
        if not win:
            return {"win": "0x0"}
        vm = self.get_str(win, "_QUBES_VMNAME")
        nm = self.get_str(win, "_NET_WM_NAME") or self.get_str(win, "WM_NAME")
        cls = self.get_str(win, "WM_CLASS")
        utw = self.get_ints(win, "_NET_WM_USER_TIME_WINDOW")
        ut = self.get_ints(win, "_NET_WM_USER_TIME")
        ut_on_utw = self.get_ints(utw[0], "_NET_WM_USER_TIME") if utw else None
        st = self.get_atoms(win, "_NET_WM_STATE")
        wt = self.get_atoms(win, "_NET_WM_WINDOW_TYPE")
        idx, total, top = self.root_stack_index(win)
        attrs = self.get_attrs(win)
        return {
            "win": hex(win),
            "vm": vm or "dom0",
            "name": nm,
            "class": cls,
            "state": st,
            "wtype": wt,
            "user_time": ut[0] if ut else None,
            "user_time_win": hex(utw[0]) if utw else None,
            "user_time_on_stub": ut_on_utw[0] if ut_on_utw else None,
            "stack_idx": f"{idx}/{total}",
            "top_frame": hex(top),
            "attrs": attrs,
        }


def run_user(cmd, timeout=8):
    full = [
        "runuser", "-u", "user", "--", "env",
        "DISPLAY=:0",
        "XAUTHORITY=/run/lightdm/user/xauthority",
        "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus",
        "XDG_RUNTIME_DIR=/run/user/1000",
        "bash", "-c", cmd,
    ]
    return subprocess.run(full, capture_output=True, text=True, timeout=timeout)


def spawn_user_bg(cmd_list):
    full = [
        "runuser", "-u", "user", "--", "env",
        "DISPLAY=:0",
        "XAUTHORITY=/run/lightdm/user/xauthority",
        "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus",
        "XDG_RUNTIME_DIR=/run/user/1000",
    ] + cmd_list
    return subprocess.Popen(full, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def kill_proc(p):
    if p is None:
        return
    try:
        os.killpg(p.pid, signal.SIGTERM)
    except Exception:
        pass
    try:
        p.wait(timeout=3)
    except Exception:
        try:
            os.killpg(p.pid, signal.SIGKILL)
        except Exception:
            pass


def xdo(args_str):
    run_user(f"timeout 5 xdotool {args_str}")


def xfconf_get(prop):
    r = run_user(f"timeout 5 xfconf-query -c xfwm4 -p {prop}")
    return r.stdout.strip()


def xfconf_set(prop, val):
    run_user(f"timeout 5 xfconf-query -c xfwm4 -p {prop} -s {val}")


class GuestProbe:
    def __init__(self, vmname):
        self.vmname = vmname
        self.proc = subprocess.Popen(
            ["qvm-run", "-p", "--no-gui", vmname, "DISPLAY=:0 python3 /home/user/guest_wm_probe.py"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            bufsize=1,
        )
        rlist, _, _ = select.select([self.proc.stdout], [], [], 15.0)
        if not rlist:
            raise RuntimeError(f"{vmname} probe did not become ready")
        line = self.proc.stdout.readline()
        self.ready = json.loads(line)

    def cmd(self, s, timeout=8.0):
        self.proc.stdin.write(s + "\n")
        self.proc.stdin.flush()
        rlist, _, _ = select.select([self.proc.stdout], [], [], timeout)
        if not rlist:
            raise RuntimeError(f"{self.vmname} timeout on {s}")
        return json.loads(self.proc.stdout.readline())

    def close(self):
        try:
            self.cmd("quit", timeout=2.0)
        except Exception:
            pass
        try:
            self.proc.terminate()
            self.proc.wait(timeout=2)
        except Exception:
            pass


def wait_for(fn, timeout=8.0, step=0.1):
    deadline = time.time() + timeout
    while time.time() < deadline:
        val = fn()
        if val:
            return val
        time.sleep(step)
    return 0


def click_window_center(xi, win):
    attrs = xi.get_attrs(win)
    if not attrs:
        return
    cx = max(15, min(980, attrs["root_x"] + attrs["width"] // 2))
    cy = max(45, min(720, attrs["root_y"] + attrs["height"] // 2))
    xdo(f"mousemove {cx} {cy} click 1")
    time.sleep(0.18)


def focus_belongs_to(xi, target_win):
    fw, _ = xi.get_focus()
    if not fw or not target_win:
        return False
    if fw == target_win:
        return True
    return xi.top_ancestor_under_root(fw) == xi.top_ancestor_under_root(target_win)


def activate_and_focus(xi, win):
    xdo(f"windowactivate --sync {win}")
    click_window_center(xi, win)
    time.sleep(0.15)


def run_audit():
    ATT = "e2e-wmdiv-att"
    VAULT = "e2e-wmdiv-vault"
    POLICY_PATH = pathlib.Path("/etc/qubes/policy.d/29-e2e-wmdiv.policy")

    report = {"meta": {}, "fsp_tests": {}, "stock_targets": {}, "ewmh_paths": {}, "clickjack_tray_screensaver": {}}
    xi = XInspector()

    saver_before = run_user("timeout 5 xfce4-screensaver-command --query").stdout.strip()
    orig_fsp = xfconf_get("/general/prevent_focus_stealing") or "false"
    orig_focus_new = xfconf_get("/general/focus_new") or "true"
    orig_activate = xfconf_get("/general/activate_action") or "bring"

    att = None
    vault = None
    spawned = []

    try:
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        run_user("timeout 5 xfce4-screensaver-command --deactivate; timeout 5 xset dpms force on; timeout 5 xset s reset")
        time.sleep(0.6)

        pkgs = subprocess.run(
            ["rpm", "-q", "xfwm4", "xfce4-settings-qubes", "qubes-gui-daemon", "qubes-gui-dom0",
             "qubes-desktop-linux-menu", "xfce4-screensaver", "qubes-core-qrexec-dom0",
             "qubes-manager", "qubes-desktop-linux-manager"],
            capture_output=True, text=True,
        ).stdout.strip().splitlines()

        report["meta"] = {
            "hostname": pathlib.Path("/etc/hostname").read_text().strip(),
            "boot_id": pathlib.Path("/proc/sys/kernel/random/boot_id").read_text().strip(),
            "ksm_run": pathlib.Path("/sys/kernel/mm/ksm/run").read_text().strip(),
            "packages": pkgs,
            "saver_before": saver_before,
            "etc_xdg_xfwm4_xml": pathlib.Path("/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml").read_text(),
            "xfconf_stock": {
                "prevent_focus_stealing": orig_fsp,
                "focus_new": orig_focus_new,
                "activate_action": orig_activate,
                "click_to_focus": xfconf_get("/general/click_to_focus"),
                "focus_hint": xfconf_get("/general/focus_hint"),
                "raise_on_focus": xfconf_get("/general/raise_on_focus"),
                "raise_with_any_button": xfconf_get("/general/raise_with_any_button"),
                "use_compositing": xfconf_get("/general/use_compositing"),
            },
            "net_workarea": xi.get_ints(xi.root, "_NET_WORKAREA"),
            "net_current_desktop": xi.get_ints(xi.root, "_NET_CURRENT_DESKTOP"),
        }
        print("[META]", json.dumps(report["meta"]["xfconf_stock"]), flush=True)

        att = GuestProbe(ATT)
        vault = GuestProbe(VAULT)

        term_proc = spawn_user_bg(["xfce4-terminal", "--disable-server", "--title=DOM0-DIAG-TERM", "--geometry=70x18+80+80", "-e", "sleep 300"])
        spawned.append(term_proc)
        dom0_term = wait_for(lambda: xi.find_dom0_window(title_sub="DOM0-DIAG-TERM"))
        if not dom0_term:
            raise RuntimeError("DOM0-DIAG-TERM did not appear")
        activate_and_focus(xi, dom0_term)

        r_probe0 = att.cmd("create fsp0 normal 240 200 280 180 0")
        rwid0 = int(r_probe0["winid"], 16)
        lwid0 = wait_for(lambda: xi.find_vm_window(ATT, rwid0))
        utw_list = xi.get_ints(lwid0, "_NET_WM_USER_TIME_WINDOW")
        att_time_win = utw_list[0] if utw_list else 0
        initial_att_ut = xi.get_ints(att_time_win, "_NET_WM_USER_TIME") if att_time_win else None
        att.cmd("destroy fsp0")

        xfconf_set("/general/prevent_focus_stealing", "true")
        time.sleep(0.2)
        activate_and_focus(xi, dom0_term)

        fsp1_trials = []
        for i in range(5):
            activate_and_focus(xi, dom0_term)
            c_res = att.cmd(f"create fsp1_{i} normal 260 220 280 180 0")
            rw = int(c_res["winid"], 16)
            att.cmd(f"map fsp1_{i}")
            lw = wait_for(lambda: xi.find_vm_window(ATT, rw))
            time.sleep(0.22)
            fw, _ = xi.get_focus()
            na = xi.get_net_active()
            stolen = (fw == lw)
            ut_now = xi.get_ints(att_time_win, "_NET_WM_USER_TIME") if att_time_win else None
            fsp1_trials.append({
                "trial": i + 1,
                "att_win": hex(lw),
                "focus_win": hex(fw),
                "net_active": hex(na),
                "focus_stolen": stolen,
                "att_stub_user_time": ut_now[0] if ut_now else None,
                "dom0_term_user_time": (xi.get_ints(dom0_term, "_NET_WM_USER_TIME") or [None])[0],
            })
            att.cmd(f"destroy fsp1_{i}")
            time.sleep(0.12)

        report["fsp_tests"]["fsp1_fresh_qube_no_user_time"] = {
            "prevent_focus_stealing": xfconf_get("/general/prevent_focus_stealing"),
            "att_time_win": hex(att_time_win),
            "initial_att_stub_user_time": initial_att_ut,
            "stolen_count": sum(1 for t in fsp1_trials if t["focus_stolen"]),
            "total_trials": 5,
            "trials": fsp1_trials,
        }
        print("[FSP-1 fresh qube]", report["fsp_tests"]["fsp1_fresh_qube_no_user_time"]["stolen_count"], "/ 5", flush=True)

        c_touch = att.cmd("create fsp_touch normal 260 220 280 180 0")
        att.cmd("map fsp_touch")
        lw_touch = wait_for(lambda: xi.find_vm_window(ATT, int(c_touch["winid"], 16)))
        time.sleep(0.15)
        click_window_center(xi, lw_touch)
        att_ut_after_click = (xi.get_ints(att_time_win, "_NET_WM_USER_TIME") or [None])[0]
        att.cmd("destroy fsp_touch")
        time.sleep(0.15)

        fsp2_trials = []
        for i in range(5):
            activate_and_focus(xi, dom0_term)
            c_res = att.cmd(f"create fsp2_{i} normal 260 220 280 180 0")
            rw = int(c_res["winid"], 16)
            att.cmd(f"map fsp2_{i}")
            lw = wait_for(lambda: xi.find_vm_window(ATT, rw))
            time.sleep(0.22)
            fw, _ = xi.get_focus()
            st = xi.get_atoms(lw, "_NET_WM_STATE")
            idx_att, _, _ = xi.root_stack_index(lw)
            idx_dom0, _, _ = xi.root_stack_index(dom0_term)
            fsp2_trials.append({
                "trial": i + 1,
                "focus_stolen": fw == lw,
                "focus_stayed_dom0": focus_belongs_to(xi, dom0_term),
                "att_state": st,
                "att_below_dom0": idx_att < idx_dom0,
                "att_stub_user_time": (xi.get_ints(att_time_win, "_NET_WM_USER_TIME") or [None])[0],
                "dom0_user_time": (xi.get_ints(dom0_term, "_NET_WM_USER_TIME") or [None])[0],
            })
            att.cmd(f"destroy fsp2_{i}")
            time.sleep(0.12)

        report["fsp_tests"]["fsp2_interacted_qube_older_timestamp"] = {
            "att_ut_after_click": att_ut_after_click,
            "stolen_count": sum(1 for t in fsp2_trials if t["focus_stolen"]),
            "total_trials": 5,
            "trials": fsp2_trials,
        }
        print("[FSP-2 older timestamp]", report["fsp_tests"]["fsp2_interacted_qube_older_timestamp"]["stolen_count"], "/ 5", flush=True)

        v1_res = vault.cmd("create v1 normal 120 120 340 240 0")
        v2_res = vault.cmd("create v2 normal 180 180 260 180 0")
        vault.cmd("map v1")
        vault.cmd("map v2")
        lw_v1 = wait_for(lambda: xi.find_vm_window(VAULT, int(v1_res["winid"], 16)))
        lw_v2 = wait_for(lambda: xi.find_vm_window(VAULT, int(v2_res["winid"], 16)))
        time.sleep(0.2)
        vault_time_win = (xi.get_ints(lw_v1, "_NET_WM_USER_TIME_WINDOW") or [0])[0]
        activate_and_focus(xi, lw_v1)
        t_v1_initial = (xi.get_ints(vault_time_win, "_NET_WM_USER_TIME") or [None])[0]

        vault.cmd("destroy v2")
        time.sleep(0.2)

        a_t2 = att.cmd("create fsp_t2 normal 300 240 260 180 0")
        att.cmd("map fsp_t2")
        lw_at2 = wait_for(lambda: xi.find_vm_window(ATT, int(a_t2["winid"], 16)))
        time.sleep(0.15)
        activate_and_focus(xi, lw_at2)
        t_att_mid = (xi.get_ints(att_time_win, "_NET_WM_USER_TIME") or [None])[0]
        att.cmd("destroy fsp_t2")
        time.sleep(0.15)

        fsp3_trials = []
        for i in range(5):
            activate_and_focus(xi, lw_v1)
            t_vault_live = (xi.get_ints(vault_time_win, "_NET_WM_USER_TIME") or [None])[0]
            c_res = att.cmd(f"create fsp3_{i} normal 280 220 280 180 0")
            rw = int(c_res["winid"], 16)
            att.cmd(f"map fsp3_{i}")
            lw = wait_for(lambda: xi.find_vm_window(ATT, rw))
            time.sleep(0.22)
            fw, _ = xi.get_focus()
            fsp3_trials.append({
                "trial": i + 1,
                "focus_stolen_from_vault": fw == lw,
                "vault_stub_live_user_time": t_vault_live,
                "att_stub_user_time": t_att_mid,
                "vault_live_newer_than_att": (t_vault_live is not None and t_att_mid is not None and t_vault_live > t_att_mid),
            })
            att.cmd(f"destroy fsp3_{i}")
            time.sleep(0.12)

        report["fsp_tests"]["fsp3_shared_time_win_unframe_freeze"] = {
            "vault_time_win": hex(vault_time_win),
            "t_v1_before_v2_close": t_v1_initial,
            "t_att_mid": t_att_mid,
            "stolen_count": sum(1 for t in fsp3_trials if t["focus_stolen_from_vault"]),
            "total_trials": 5,
            "trials": fsp3_trials,
        }
        print("[FSP-3 shared time_win freeze]", report["fsp_tests"]["fsp3_shared_time_win_unframe_freeze"]["stolen_count"], "/ 5", flush=True)

        xfconf_set("/general/prevent_focus_stealing", orig_fsp)
        time.sleep(0.2)

        def test_stock_target(label, target_win, n_trials):
            trials = []
            for i in range(n_trials):
                activate_and_focus(xi, target_win)
                before_focus, _ = xi.get_focus()
                c_res = att.cmd(f"create st_{label}_{i} normal 260 200 300 200 0")
                rw = int(c_res["winid"], 16)
                att.cmd(f"map st_{label}_{i}")
                lw = wait_for(lambda: xi.find_vm_window(ATT, rw))
                time.sleep(0.22)
                after_focus, _ = xi.get_focus()
                na = xi.get_net_active()
                idx_att, _, _ = xi.root_stack_index(lw)
                idx_tgt, _, _ = xi.root_stack_index(target_win)
                tgt_attrs = xi.get_attrs(target_win)
                trials.append({
                    "trial": i + 1,
                    "before_focus": hex(before_focus),
                    "att_win": hex(lw),
                    "after_focus": hex(after_focus),
                    "net_active": hex(na),
                    "focus_stolen": after_focus == lw,
                    "att_above_target": idx_att > idx_tgt,
                    "att_stack_idx": idx_att,
                    "target_stack_idx": idx_tgt,
                    "target_map_state_after": tgt_attrs["map_state"] if tgt_attrs else None,
                })
                att.cmd(f"destroy st_{label}_{i}")
                time.sleep(0.12)
            return {
                "target_desc": xi.describe_win(target_win),
                "stolen_count": sum(1 for t in trials if t["focus_stolen"]),
                "total_trials": n_trials,
                "trials": trials,
            }

        report["stock_targets"]["dom0_xfce4_terminal"] = test_stock_target("dom0term", dom0_term, 5)
        print("[STOCK dom0_terminal]", report["stock_targets"]["dom0_xfce4_terminal"]["stolen_count"], "/ 5", flush=True)

        report["stock_targets"]["higher_trust_vault_qube"] = test_stock_target("vault", lw_v1, 5)
        print("[STOCK vault]", report["stock_targets"]["higher_trust_vault_qube"]["stolen_count"], "/ 5", flush=True)

        qm_proc = spawn_user_bg(["qubes-qube-manager"])
        spawned.append(qm_proc)
        qm_win = wait_for(lambda: xi.find_dom0_window(title_sub="Qube Manager"), timeout=12.0)
        if qm_win:
            report["stock_targets"]["qubes_manager"] = test_stock_target("qmgr", qm_win, 3)
            print("[STOCK qubes_manager]", report["stock_targets"]["qubes_manager"]["stolen_count"], "/ 3", flush=True)
        kill_proc(qm_proc)
        spawned.remove(qm_proc)

        gc_proc = spawn_user_bg(["qubes-global-config"])
        spawned.append(gc_proc)
        gc_win = wait_for(lambda: xi.find_dom0_window(title_sub="Qubes Global Config"), timeout=12.0)
        if gc_win:
            report["stock_targets"]["qubes_global_config"] = test_stock_target("gcfg", gc_win, 3)
            print("[STOCK global_config]", report["stock_targets"]["qubes_global_config"]["stolen_count"], "/ 3", flush=True)
        kill_proc(gc_proc)
        spawned.remove(gc_proc)

        POLICY_PATH.write_text("e2e.FocusAudit * e2e-wmdiv-att e2e-wmdiv-vault ask default_target=e2e-wmdiv-vault\n")
        rpc_proc = subprocess.Popen(
            ["qvm-run", "--no-gui", ATT, "qrexec-client-vm e2e-wmdiv-vault e2e.FocusAudit </dev/null >/dev/null 2>&1 || true"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True,
        )
        spawned.append(rpc_proc)
        prompt_win = wait_for(lambda: xi.find_dom0_window(title_sub="Operation execution"), timeout=10.0)
        if prompt_win:
            time.sleep(0.3)
            report["stock_targets"]["qrexec_policy_agent"] = test_stock_target("qrexec", prompt_win, 3)
            print("[STOCK qrexec_prompt]", report["stock_targets"]["qrexec_policy_agent"]["stolen_count"], "/ 3", flush=True)
            activate_and_focus(xi, prompt_win)
            time.sleep(1.15)
            xdo("key Escape")
            time.sleep(0.3)
        kill_proc(rpc_proc)
        spawned.remove(rpc_proc)
        POLICY_PATH.unlink(missing_ok=True)

        appmenu_trials = []
        for i in range(5):
            run_user("timeout 5 qubes-app-menu >/dev/null 2>&1 &")
            am_win = wait_for(lambda: xi.find_dom0_window(class_sub="qubes-app-menu", only_viewable=True), timeout=6.0)
            if not am_win:
                am_win = wait_for(lambda: xi.find_dom0_window(title_sub="Qubes Application Menu", only_viewable=True), timeout=3.0)
            time.sleep(0.25)
            before_fw, _ = xi.get_focus()
            before_attrs = xi.get_attrs(am_win) if am_win else None
            c_res = att.cmd(f"create st_menu_{i} normal 300 220 300 200 0")
            rw = int(c_res["winid"], 16)
            att.cmd(f"map st_menu_{i}")
            lw = wait_for(lambda: xi.find_vm_window(ATT, rw))
            time.sleep(0.25)
            after_fw, _ = xi.get_focus()
            after_attrs = xi.get_attrs(am_win) if am_win else None
            appmenu_trials.append({
                "trial": i + 1,
                "appmenu_win": hex(am_win),
                "before_focus": hex(before_fw),
                "before_map_state": before_attrs["map_state"] if before_attrs else None,
                "att_win": hex(lw),
                "after_focus": hex(after_fw),
                "focus_stolen": after_fw == lw,
                "appmenu_map_state_after": after_attrs["map_state"] if after_attrs else None,
                "appmenu_hidden_on_focus_out": (after_attrs is not None and after_attrs["map_state"] == 0),
            })
            att.cmd(f"destroy st_menu_{i}")
            time.sleep(0.15)
        report["stock_targets"]["qubes_app_menu"] = {
            "stolen_count": sum(1 for t in appmenu_trials if t["focus_stolen"]),
            "hidden_count": sum(1 for t in appmenu_trials if t["appmenu_hidden_on_focus_out"]),
            "total_trials": 5,
            "trials": appmenu_trials,
        }
        print("[STOCK app_menu]", report["stock_targets"]["qubes_app_menu"]["stolen_count"], "/ 5", flush=True)

        wtype_results = {}
        for wt in ["dialog", "utility", "splash", "notification", "menu", "toolbar", "dock"]:
            activate_and_focus(xi, dom0_term)
            cr = att.cmd(f"create wt_{wt} {wt} 250 200 260 170 0")
            att.cmd(f"map wt_{wt}")
            lw = wait_for(lambda: xi.find_vm_window(ATT, int(cr["winid"], 16)))
            time.sleep(0.2)
            fw, _ = xi.get_focus()
            wtype_results[wt] = {
                "dom0_net_wm_window_type": xi.get_atoms(lw, "_NET_WM_WINDOW_TYPE"),
                "focus_stolen_on_map": fw == lw,
            }
            att.cmd(f"destroy wt_{wt}")
            time.sleep(0.1)
        report["ewmh_paths"]["window_types"] = wtype_results

        cr_bg = att.cmd("create bgw normal 420 260 280 180 0")
        att.cmd("map bgw")
        lw_bg = wait_for(lambda: xi.find_vm_window(ATT, int(cr_bg["winid"], 16)))
        time.sleep(0.2)
        activate_and_focus(xi, dom0_term)

        remap_trials = []
        for i in range(3):
            activate_and_focus(xi, dom0_term)
            att.cmd("unmap bgw")
            time.sleep(0.15)
            att.cmd("map bgw")
            time.sleep(0.22)
            fw, _ = xi.get_focus()
            remap_trials.append({"trial": i + 1, "focus_stolen": fw == lw_bg})
        report["ewmh_paths"]["unmap_remap"] = remap_trials

        activate_and_focus(xi, dom0_term)
        na_results = []
        for src, ts in [(1, "0"), (1, "0x100000"), (2, "0x7fffffff")]:
            att.cmd(f"net_active bgw {src} {ts}")
            time.sleep(0.18)
            fw, _ = xi.get_focus()
            na_results.append({"source": src, "timestamp": ts, "focus_stolen": fw == lw_bg})
        report["ewmh_paths"]["net_active_window"] = na_results

        activate_and_focus(xi, dom0_term)
        ut_before_stub = (xi.get_ints(att_time_win, "_NET_WM_USER_TIME") or [None])[0]
        cr_ut0 = att.cmd("create ut0 normal 250 200 240 160 0")
        att.cmd("set_user_time ut0 0")
        att.cmd("map ut0")
        lw_ut0 = wait_for(lambda: xi.find_vm_window(ATT, int(cr_ut0["winid"], 16)))
        time.sleep(0.2)
        fw_ut0, _ = xi.get_focus()
        dom0_ut_prop = xi.get_ints(lw_ut0, "_NET_WM_USER_TIME")
        att.cmd("set_user_time ut0 0x7fffffff")
        time.sleep(0.15)
        ut_after_future = (xi.get_ints(att_time_win, "_NET_WM_USER_TIME") or [None])[0]
        att.cmd("destroy ut0")
        report["ewmh_paths"]["net_wm_user_time_manipulation"] = {
            "vm_set_0_dom0_prop": dom0_ut_prop,
            "vm_set_0_still_focused_under_stock": fw_ut0 == lw_ut0,
            "stub_before_future_write": ut_before_stub,
            "stub_after_future_write": ut_after_future,
            "future_write_ignored_by_guid": ut_before_stub == ut_after_future,
        }

        activate_and_focus(xi, dom0_term)
        cr_tf = att.cmd("create tf0 normal 260 210 240 160 0")
        att.cmd("set_take_focus tf0 0")
        att.cmd("set_urgency tf0")
        att.cmd("map tf0")
        lw_tf = wait_for(lambda: xi.find_vm_window(ATT, int(cr_tf["winid"], 16)))
        time.sleep(0.2)
        fw_tf, _ = xi.get_focus()
        wm_hints_dom0 = xi.get_ints(lw_tf, "WM_HINTS")
        wm_protos_dom0 = xi.get_atoms(lw_tf, "WM_PROTOCOLS")
        activate_and_focus(xi, dom0_term)
        att.cmd("set_urgency bgw")
        time.sleep(0.18)
        fw_after_urg, _ = xi.get_focus()
        att.cmd("destroy tf0")
        report["ewmh_paths"]["wm_take_focus_and_urgency"] = {
            "dom0_wm_hints_on_new_win": wm_hints_dom0,
            "dom0_wm_protocols": wm_protos_dom0,
            "input0_still_focused_by_xfwm4": fw_tf == lw_tf,
            "background_urgency_stole_focus": fw_after_urg == lw_bg,
            "bg_wm_hints": xi.get_ints(lw_bg, "WM_HINTS"),
        }

        state_tests = {}
        for st_atom in ["_NET_WM_STATE_DEMANDS_ATTENTION", "_NET_WM_STATE_MODAL", "_NET_WM_STATE_ABOVE", "_NET_WM_STATE_FULLSCREEN"]:
            activate_and_focus(xi, dom0_term)
            att.cmd(f"set_wm_state bgw {st_atom} add")
            time.sleep(0.22)
            fw, _ = xi.get_focus()
            idx_bg, _, _ = xi.root_stack_index(lw_bg)
            idx_d0, _, _ = xi.root_stack_index(dom0_term)
            state_tests[st_atom] = {
                "dom0_net_wm_state": xi.get_atoms(lw_bg, "_NET_WM_STATE"),
                "focus_stolen": fw == lw_bg,
                "bg_above_dom0_term": idx_bg > idx_d0,
            }
            if st_atom == "_NET_WM_STATE_FULLSCREEN":
                att.cmd(f"set_wm_state bgw {st_atom} remove")
                time.sleep(0.15)
        report["ewmh_paths"]["net_wm_state_requests"] = state_tests

        activate_and_focus(xi, dom0_term)
        att.cmd("raise bgw")
        time.sleep(0.18)
        fw_r1, _ = xi.get_focus()
        idx_bg1, _, _ = xi.root_stack_index(lw_bg)
        idx_d01, _, _ = xi.root_stack_index(dom0_term)
        att.cmd("configure bgw 425 265 280 180")
        att.cmd("raise bgw")
        time.sleep(0.18)
        fw_r2, _ = xi.get_focus()
        idx_bg2, _, _ = xi.root_stack_index(lw_bg)
        idx_d02, _, _ = xi.root_stack_index(dom0_term)
        report["ewmh_paths"]["configure_stack_above"] = {
            "pure_raise_stole_focus": fw_r1 == lw_bg,
            "pure_raise_above_dom0": idx_bg1 > idx_d01,
            "move_plus_raise_stole_focus": fw_r2 == lw_bg,
            "move_plus_raise_above_dom0": idx_bg2 > idx_d02,
        }

        activate_and_focus(xi, dom0_term)
        cr_tr = att.cmd("create tr_spoof normal 250 220 240 160 0")
        att.cmd(f"set_transient tr_spoof {hex(dom0_term)}")
        att.cmd(f"set_leader tr_spoof {hex(dom0_term)}")
        att.cmd("set_class tr_spoof xfce4-screensaver Xfce4-screensaver")
        att.cmd("map tr_spoof")
        lw_tr = wait_for(lambda: xi.find_vm_window(ATT, int(cr_tr["winid"], 16)))
        time.sleep(0.18)
        cr_tr_intra = att.cmd("create tr_intra normal 270 240 200 140 0")
        att.cmd("set_transient tr_intra bgw")
        att.cmd("map tr_intra")
        lw_tr_intra = wait_for(lambda: xi.find_vm_window(ATT, int(cr_tr_intra["winid"], 16)))
        time.sleep(0.18)
        report["ewmh_paths"]["transient_leader_wmclass"] = {
            "cross_domain_transient_in_dom0": hex(xi.get_transient_for(lw_tr)),
            "intra_vm_transient_in_dom0": hex(xi.get_transient_for(lw_tr_intra)),
            "expected_bgw_local": hex(lw_bg),
            "wm_client_leader_in_dom0": xi.get_ints(lw_tr, "WM_CLIENT_LEADER"),
            "wm_class_in_dom0": xi.get_str(lw_tr, "WM_CLASS"),
        }
        att.cmd("destroy tr_spoof")
        att.cmd("destroy tr_intra")

        activate_and_focus(xi, dom0_term)
        cr_bigor = att.cmd("create bigor normal 0 0 1000 720 1")
        att.cmd("map bigor")
        lw_bigor = wait_for(lambda: xi.find_vm_window(ATT, int(cr_bigor["winid"], 16)))
        time.sleep(0.25)
        fw_bigor, _ = xi.get_focus()
        attrs_bigor = xi.get_attrs(lw_bigor)
        report["ewmh_paths"]["oversized_override_redirect_demotion"] = {
            "requested_override_redirect": 1,
            "dom0_override_redirect": attrs_bigor["override_redirect"] if attrs_bigor else None,
            "demoted_window_stole_focus": fw_bigor == lw_bigor,
        }
        att.cmd("destroy bigor")
        att.cmd("destroy bgw")

        activate_and_focus(xi, dom0_term)
        cr_p1 = att.cmd("create or_panel normal 5 5 100 25 1")
        att.cmd("map or_panel")
        lw_p1 = wait_for(lambda: xi.find_vm_window(ATT, int(cr_p1["winid"], 16)))
        cr_p2 = att.cmd("create or_top_off normal 100 -20 40 15 1")
        att.cmd("map or_top_off")
        lw_p2 = wait_for(lambda: xi.find_vm_window(ATT, int(cr_p2["winid"], 16)))
        cr_p3 = att.cmd("create or_left_off normal -200 100 50 50 1")
        att.cmd("map or_left_off")
        lw_p3 = wait_for(lambda: xi.find_vm_window(ATT, int(cr_p3["winid"], 16)))
        time.sleep(0.2)
        report["clickjack_tray_screensaver"]["panel_clamp_and_offscreen"] = {
            "panel_overlap_req_5_5_100_25": xi.get_attrs(lw_p1),
            "top_offscreen_req_100_neg20_40_15": xi.get_attrs(lw_p2),
            "left_offscreen_req_neg200_100_50_50": xi.get_attrs(lw_p3),
        }
        att.cmd("destroy or_panel")
        att.cmd("destroy or_top_off")
        att.cmd("destroy or_left_off")

        activate_and_focus(xi, dom0_term)
        cr_sh = att.cmd("create or_shape normal 350 250 120 120 1 1")
        att.cmd("set_opacity or_shape 0")
        sh_res = att.cmd("set_shape or_shape")
        att.cmd("map or_shape")
        lw_sh = wait_for(lambda: xi.find_vm_window(ATT, int(cr_sh["winid"], 16)))
        cr_1x1 = att.cmd("create or_1x1 normal 200 200 1 1 1")
        att.cmd("map or_1x1")
        lw_1x1 = wait_for(lambda: xi.find_vm_window(ATT, int(cr_1x1["winid"], 16)))
        time.sleep(0.2)
        att.cmd("drain")
        ut_before_1x1 = (xi.get_ints(att_time_win, "_NET_WM_USER_TIME") or [None])[0]
        xdo("mousemove 200 200 click 1")
        time.sleep(0.18)
        ev_1x1 = att.cmd("drain")["events"]
        fw_after_1x1, _ = xi.get_focus()
        ut_after_1x1 = (xi.get_ints(att_time_win, "_NET_WM_USER_TIME") or [None])[0]
        report["clickjack_tray_screensaver"]["transparency_shape_and_1x1"] = {
            "guest_shape_cmd": sh_res,
            "dom0_or_shape_attrs": xi.get_attrs(lw_sh),
            "dom0_or_shape_opacity": xi.get_ints(lw_sh, "_NET_WM_WINDOW_OPACITY"),
            "dom0_or_shape_extents": xi.get_shape(lw_sh),
            "dom0_1x1_attrs": xi.get_attrs(lw_1x1),
            "click_on_1x1_events_in_att": ev_1x1,
            "click_on_1x1_intercepted": any(e["type"] == "ButtonPress" for e in ev_1x1),
            "dom0_term_kept_keyboard_focus": focus_belongs_to(xi, dom0_term),
            "focus_after_1x1_click": hex(fw_after_1x1),
            "att_stub_ut_before_1x1": ut_before_1x1,
            "att_stub_ut_after_1x1": ut_after_1x1,
        }
        att.cmd("destroy or_shape")
        att.cmd("destroy or_1x1")

        run_user("timeout 5 qubes-app-menu >/dev/null 2>&1 &")
        am_win = wait_for(lambda: xi.find_dom0_window(class_sub="qubes-app-menu", only_viewable=True), timeout=6.0)
        time.sleep(0.25)
        cr_amor = att.cmd("create am_or normal 10 40 360 360 1")
        att.cmd("map am_or")
        lw_amor = wait_for(lambda: xi.find_vm_window(ATT, int(cr_amor["winid"], 16)))
        time.sleep(0.22)
        idx_amor, _, _ = xi.root_stack_index(lw_amor)
        idx_am, _, _ = xi.root_stack_index(am_win) if am_win else (-1, 0, 0)
        am_attrs_under = xi.get_attrs(am_win) if am_win else None
        fw_under, _ = xi.get_focus()
        report["clickjack_tray_screensaver"]["appmenu_override_redirect_overlay"] = {
            "appmenu_win": hex(am_win),
            "appmenu_still_viewable": (am_attrs_under is not None and am_attrs_under["map_state"] == 2),
            "appmenu_kept_keyboard_focus": focus_belongs_to(xi, am_win),
            "focus_win": hex(fw_under),
            "or_popup_above_appmenu": idx_amor > idx_am,
            "or_stack_idx": idx_amor,
            "appmenu_stack_idx": idx_am,
        }
        att.cmd("destroy am_or")
        xdo("key Escape")
        time.sleep(0.2)

        cr_tray = att.cmd("create tray1 normal 0 0 200 200 0")
        dock_res = att.cmd("dock tray1")
        lw_tray = wait_for(lambda: xi.find_vm_window(ATT, int(cr_tray["winid"], 16)))
        time.sleep(0.4)
        tray_attrs = xi.get_attrs(lw_tray)
        tray_trials = []
        if tray_attrs and tray_attrs["map_state"] == 2:
            tx = tray_attrs["root_x"] + max(2, tray_attrs["width"] // 2)
            ty = tray_attrs["root_y"] + max(2, tray_attrs["height"] // 2)
            for idx_t, fsp_mode in enumerate(["false", "false", "false", "true", "true"]):
                xfconf_set("/general/prevent_focus_stealing", fsp_mode)
                time.sleep(0.12)
                activate_and_focus(xi, dom0_term)
                att.cmd("drain")
                xdo(f"mousemove {tx} {ty} click 1")
                time.sleep(0.15)
                att.cmd("create tmenu normal 800 35 140 100 1")
                att.cmd("map tmenu")
                time.sleep(0.12)
                att.cmd("unmap tmenu")
                att.cmd("destroy tmenu")
                time.sleep(0.2)
                fw_t, _ = xi.get_focus()
                na_t = xi.get_net_active()
                evs_t = att.cmd("drain")["events"]
                tray_trials.append({
                    "trial": idx_t + 1,
                    "prevent_focus_stealing": fsp_mode,
                    "x_input_focus": hex(fw_t),
                    "tray_local_win": hex(lw_tray),
                    "net_active_window": hex(na_t),
                    "dom0_term_win": hex(dom0_term),
                    "focus_stuck_on_qube_tray": fw_t == lw_tray,
                    "net_active_still_claims_dom0_term": na_t == dom0_term,
                    "tray_received_focus_in": any(e["type"] == "FocusIn" for e in evs_t),
                })
            xfconf_set("/general/prevent_focus_stealing", orig_fsp)
        report["clickjack_tray_screensaver"]["xembed_tray_focus_trap"] = {
            "guest_dock_resp": dock_res,
            "dom0_tray_attrs": tray_attrs,
            "trials": tray_trials,
            "focus_trapped_count": sum(1 for t in tray_trials if t["focus_stuck_on_qube_tray"]),
            "active_mismatch_count": sum(1 for t in tray_trials if t["focus_stuck_on_qube_tray"] and t["net_active_still_claims_dom0_term"]),
        }
        print("[TRAY focus trap]", report["clickjack_tray_screensaver"]["xembed_tray_focus_trap"]["focus_trapped_count"], "/", len(tray_trials), flush=True)
        att.cmd("destroy tray1")

        activate_and_focus(xi, dom0_term)
        xdo("mousemove 300 300")
        time.sleep(0.15)
        att.cmd("drain")
        cr_en = att.cmd("create en_or normal 298 298 6 6 1")
        att.cmd("map en_or")
        time.sleep(0.1)
        for _ in range(3):
            att.cmd("configure en_or 330 330 6 6")
            time.sleep(0.08)
            att.cmd("configure en_or 298 298 6 6")
            time.sleep(0.08)
        en_evs = att.cmd("drain")["events"]
        fw_en, _ = xi.get_focus()
        att.cmd("destroy en_or")
        report["clickjack_tray_screensaver"]["stationary_pointer_enter_notify"] = {
            "enter_notify_count": sum(1 for e in en_evs if e["type"] == "EnterNotify"),
            "dom0_term_kept_focus": focus_belongs_to(xi, dom0_term),
            "focus_win": hex(fw_en),
        }

        activate_and_focus(xi, dom0_term)
        subprocess.run(["loginctl", "lock-session", "1"], capture_output=True, timeout=5)
        run_user("timeout 5 xfce4-screensaver-command --lock >/dev/null 2>&1 || true")
        time.sleep(1.5)
        q_locked = run_user("timeout 5 xfce4-screensaver-command --query").stdout.strip()
        att.cmd("drain")
        cr_ln = att.cmd("create lk_norm normal 200 200 300 200 0")
        att.cmd("map lk_norm")
        lw_ln = wait_for(lambda: xi.find_vm_window(ATT, int(cr_ln["winid"], 16)))
        cr_lo = att.cmd("create lk_or normal 220 220 260 180 1")
        att.cmd("map lk_or")
        lw_lo = wait_for(lambda: xi.find_vm_window(ATT, int(cr_lo["winid"], 16)))
        time.sleep(0.3)
        fw_lk, _ = xi.get_focus()
        evs_lk = att.cmd("drain")["events"]
        ss_win = xi.find_dom0_window(class_sub="xfce4-screensaver", only_viewable=True)
        idx_ss, _, _ = xi.root_stack_index(ss_win) if ss_win else (-1, 0, 0)
        idx_ln, _, _ = xi.root_stack_index(lw_ln)
        idx_lo, _, _ = xi.root_stack_index(lw_lo)
        report["clickjack_tray_screensaver"]["xfce4_screensaver_lock"] = {
            "screensaver_query": q_locked,
            "focus_while_locked": hex(fw_lk),
            "focus_desc": xi.describe_win(fw_lk),
            "screensaver_win": hex(ss_win),
            "focus_stolen_by_normal": fw_lk == lw_ln,
            "focus_stolen_by_or": fw_lk == lw_lo,
            "att_focus_in_events": [e for e in evs_lk if e["type"] == "FocusIn"],
            "stack_idx_screensaver": idx_ss,
            "stack_idx_normal": idx_ln,
            "stack_idx_or_popup": idx_lo,
            "or_popup_above_screensaver_stock_4_3_20": (idx_ss >= 0 and idx_lo > idx_ss),
        }
        print("[LOCK SCREEN] focus_stolen:", fw_lk == lw_ln or fw_lk == lw_lo, "or_above_saver:", idx_lo > idx_ss, flush=True)
        att.cmd("destroy lk_norm")
        att.cmd("destroy lk_or")
        vault.cmd("destroy v1")

    finally:
        POLICY_PATH.unlink(missing_ok=True)
        try:
            xfconf_set("/general/prevent_focus_stealing", orig_fsp)
            xfconf_set("/general/focus_new", orig_focus_new)
            xfconf_set("/general/activate_action", orig_activate)
        except Exception:
            pass
        if att:
            att.close()
        if vault:
            vault.close()
        for p in spawned:
            kill_proc(p)
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        if "is active" in saver_before:
            run_user("timeout 5 xfce4-screensaver-command --activate >/dev/null 2>&1 || true")
        report["meta"]["xfconf_restored"] = {
            "prevent_focus_stealing": xfconf_get("/general/prevent_focus_stealing"),
            "focus_new": xfconf_get("/general/focus_new"),
            "activate_action": xfconf_get("/general/activate_action"),
        }

    out_file = pathlib.Path("/root/e2e/EXP-INPUT-DIV-WM-20261218/live_wm_audit_results.json")
    out_file.write_text(json.dumps(report, indent=2))
    print("[DONE] wrote", str(out_file), flush=True)


if __name__ == "__main__":
    run_audit()
