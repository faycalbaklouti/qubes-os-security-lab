#!/usr/bin/env python3
import json
import pathlib
import subprocess
import sys
import time

sys.path.insert(0, "/root/e2e/EXP-INPUT-DIV-WM-20261218")
from wm_focus_diag import XInspector, GuestProbe, run_user, kill_proc, wait_for, focus_belongs_to

ATT = "e2e-wmdiv-att"


def main():
    xi = XInspector()
    saver_before = run_user("timeout 5 xfce4-screensaver-command --query").stdout.strip()
    am_script = pathlib.Path("/var/tmp/wmdiv_appmenu_real.py")
    am_script.write_text(
        "\n".join([
            "import sys, qubesadmin.app",
            "qubesadmin.app.QubesBase.local_name = property(lambda self: 'dom0')",
            "from gi.repository import Gio",
            "from qubes_menu import appmenu",
            "orig_cls = appmenu.AppMenu",
            "class DiagAppMenu(orig_cls):",
            "    def __init__(self, qapp, disp):",
            "        super().__init__(qapp, disp)",
            "        self.set_application_id('org.qubesos.appmenu.diag99')",
            "        self.set_flags(Gio.ApplicationFlags.NON_UNIQUE | Gio.ApplicationFlags.HANDLES_COMMAND_LINE)",
            "appmenu.AppMenu = DiagAppMenu",
            "sys.exit(appmenu.main())",
        ]) + "\n"
    )
    am_script.chmod(0o644)

    def find_real_appmenu():
        xi.sync()
        for w in xi.all_windows_dfs(max_depth=3):
            if xi.get_str(w, "_QUBES_VMNAME") is not None:
                continue
            cls = str(xi.get_str(w, "WM_CLASS") or "")
            if "wmdiv_appmenu_real" in cls:
                a = xi.get_attrs(w)
                if a and a["map_state"] == 2 and a["width"] >= 200 and a["height"] >= 200:
                    return w
        return 0

    att = None
    res = {"trials": [], "or_overlay": {}}
    try:
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        run_user("timeout 5 xfce4-screensaver-command --deactivate; timeout 5 xset dpms force on; timeout 5 xset s reset")
        time.sleep(0.4)
        att = GuestProbe(ATT)
        for i in range(1, 4):
            err_path = pathlib.Path(f"/var/tmp/wmdiv_am_real_{i}.log")
            errf = open(err_path, "w")
            p = subprocess.Popen(
                ["runuser", "-u", "user", "--", "env",
                 "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
                 "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus",
                 "XDG_RUNTIME_DIR=/run/user/1000",
                 "python3", str(am_script)],
                stdout=errf, stderr=errf, start_new_session=True,
            )
            am_w = wait_for(find_real_appmenu, timeout=12.0)
            if am_w:
                time.sleep(0.35)
                desc = xi.describe_win(am_w)
                if i == 1:
                    cr_o = att.cmd("create amr_or normal 10 40 360 360 1")
                    att.cmd("map amr_or")
                    lw_o = wait_for(lambda: xi.find_vm_window(ATT, int(cr_o["winid"], 16)))
                    time.sleep(0.22)
                    idx_o, _, _ = xi.root_stack_index(lw_o)
                    idx_m, _, _ = xi.root_stack_index(am_w)
                    res["or_overlay"] = {
                        "appmenu_desc": desc,
                        "or_above_appmenu": idx_o > idx_m,
                        "or_stack_idx": idx_o,
                        "appmenu_stack_idx": idx_m,
                        "appmenu_kept_focus": focus_belongs_to(xi, am_w),
                        "appmenu_still_viewable": (xi.get_attrs(am_w) or {}).get("map_state") == 2,
                    }
                    att.cmd("destroy amr_or")
                    time.sleep(0.15)
                fw_pre, _ = xi.get_focus()
                cr_n = att.cmd(f"create amr_n{i} normal 300 220 280 180 0")
                att.cmd(f"map amr_n{i}")
                lw_n = wait_for(lambda: xi.find_vm_window(ATT, int(cr_n["winid"], 16)))
                time.sleep(0.28)
                fw_post, _ = xi.get_focus()
                am_after = xi.get_attrs(am_w)
                res["trials"].append({
                    "trial": i,
                    "appmenu_win": hex(am_w),
                    "appmenu_class": desc["class"],
                    "appmenu_state": desc["state"],
                    "pre_focus": hex(fw_pre),
                    "att_win": hex(lw_n),
                    "post_focus": hex(fw_post),
                    "focus_stolen": fw_post == lw_n,
                    "appmenu_auto_hid": (am_after is not None and am_after["map_state"] == 0),
                })
                att.cmd(f"destroy amr_n{i}")
            else:
                errf.flush()
                res["trials"].append({"trial": i, "error": err_path.read_text()[:500]})
            kill_proc(p)
            errf.close()
            err_path.unlink(missing_ok=True)
    finally:
        am_script.unlink(missing_ok=True)
        if att:
            att.close()
        subprocess.run(["loginctl", "unlock-session", "1"], capture_output=True, timeout=5)
        if "is active" in saver_before:
            run_user("timeout 5 xfce4-screensaver-command --activate >/dev/null 2>&1 || true")

    pathlib.Path("/root/e2e/EXP-INPUT-DIV-WM-20261218/live_wm_audit_appmenu.json").write_text(json.dumps(res, indent=2))
    print(json.dumps(res, indent=2), flush=True)


if __name__ == "__main__":
    main()
