#!/usr/bin/python3
import os
import subprocess
import sys
import time
from pathlib import Path

LOG_DIR = Path("/root/exp-u58/logs")
LOG_DIR.mkdir(parents=True, exist_ok=True)


def run(cmd, *, timeout=120, env=None):
    p = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, timeout=timeout, env=env)
    return p.returncode, p.stdout.decode("utf-8", "replace"), p.stderr.decode("utf-8", "replace")


def header(title):
    _, bid, _ = run(["cat", "/proc/sys/kernel/random/boot_id"], timeout=10)
    _, hname, _ = run(["hostname"], timeout=10)
    _, ksm, _ = run(["cat", "/sys/kernel/mm/ksm/run"], timeout=10)
    ts = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    return (
        f"\n==================== {title} ====================\n"
        f"timestamp={ts} host={hname.strip()} boot_id={bid.strip()} dom0_ksm={ksm.strip()} l0_ksm=on\n"
    )


def find_user_xenv():
    env = {}
    _, ps_out, _ = run(["ps", "-u", "user", "-eo", "pid,comm"], timeout=15)
    for line in ps_out.splitlines():
        parts = line.split()
        if len(parts) < 2:
            continue
        pid, comm = parts[0], parts[1]
        if comm in ("xfce4-session", "xfwm4", "xfdesktop", "Xorg", "qubes-guid"):
            try:
                raw = Path(f"/proc/{pid}/environ").read_bytes().split(b"\x00")
                for kv in raw:
                    if b"=" in kv:
                        k, v = kv.decode("utf-8", "replace").split("=", 1)
                        if k in ("DISPLAY", "XAUTHORITY", "DBUS_SESSION_BUS_ADDRESS", "XDG_RUNTIME_DIR"):
                            env[k] = v
            except Exception:
                pass
    env.setdefault("DISPLAY", ":0")
    env.setdefault("XDG_RUNTIME_DIR", "/run/user/1000")
    env.setdefault("DBUS_SESSION_BUS_ADDRESS", "unix:path=/run/user/1000/bus")
    if "XAUTHORITY" not in env:
        for cand in ("/home/user/.Xauthority", "/run/lightdm/user/xauthority"):
            if os.path.exists(cand):
                env["XAUTHORITY"] = cand
                break
    return env


def run_as_user(cmd_str, xenv, timeout=60):
    exports = " ".join(f"{k}={subprocess.list2cmdline([v])}" for k, v in xenv.items())
    return run(["su", "-", "user", "-c", f"export {exports}; {cmd_str}"], timeout=timeout)


def main():
    buf = [header("ITEM 7: SDW-UPDATER GUI RUN ON DOM0 :0")]
    xenv = find_user_xenv()
    buf.append(f"Detected user X env: {xenv}\n")

    rc_x, out_x, err_x = run_as_user("timeout 10 xdpyinfo | head -n 15; ps -u user -o pid,comm", xenv, timeout=30)
    buf.append(f"X display check (rc={rc_x}):\n{out_x}{err_x}\n")

    rc_nc, out_nc, err_nc = run(["qvm-run", "-p", "sys-net", "nmcli networking connectivity check"], timeout=30)
    buf.append(f"sys-net nmcli connectivity check (rc={rc_nc}): out={out_nc!r} err={err_nc!r}\n")

    flag_dir = Path("/home/user/.securedrop_updater")
    bak_flag = Path("/root/exp-u58/bak-updater-flags")
    if flag_dir.exists():
        run(["rm", "-rf", str(bak_flag)])
        run(["cp", "-a", str(flag_dir), str(bak_flag)])

    mode = sys.argv[1] if len(sys.argv) > 1 else "all"

    try:
        if mode in ("all", "launch_initial"):
            run(["rm", "-f", "/home/user/.securedrop_updater/sdw-update-status", "/home/user/.securedrop_updater/sdw-updater.lock"])
            exports = " ".join(f"{k}={subprocess.list2cmdline([v])}" for k, v in xenv.items())
            p = subprocess.Popen(
                ["su", "-", "user", "-c", f"export {exports}; /usr/bin/sdw-updater --skip-delta 0"],
                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
            )
            time.sleep(6)
            rc_w, out_w, err_w = run_as_user(
                "timeout 10 xwininfo -root -tree | grep -iE 'updater|securedrop|python|dialog' || true; "
                "pgrep -af sdw-updater || true",
                xenv,
                timeout=30,
            )
            buf.append(f"\n=== 1. Initial sdw-updater GUI window ===\npoll={p.poll()}\nwindows:\n{out_w}{err_w}\n")
            Path("/root/exp-u58/updater_ready.flag").write_text("INITIAL_SHOWN\n")
            time.sleep(5)
            p.terminate()
            try:
                so, se = p.communicate(timeout=10)
            except subprocess.TimeoutExpired:
                p.kill()
                so, se = p.communicate(timeout=5)
            buf.append(f"Initial exit rc={p.returncode}\nSTDOUT:\n{so}\nSTDERR:\n{se}\n")

        if mode in ("all", "gui_click_flow"):
            run(["rm", "-f", "/home/user/.securedrop_updater/sdw-update-status", "/home/user/.securedrop_updater/sdw-updater.lock"])
            gui_driver = r"""
import sys
from PyQt6.QtCore import QTimer
from PyQt6.QtWidgets import QApplication
from sdw_updater import Updater, UpdaterApp

app = QApplication(sys.argv)
dlg = UpdaterApp.UpdaterApp(should_skip_netcheck=False, launch_target=UpdaterApp.default_launch_target())
dlg.show()
app.processEvents()
print("INITIAL_VISIBLE=", dlg.isVisible(), "TITLE=", repr(dlg.windowTitle()), "HEADLINE=", repr(dlg.headline.text()), "BTN_START=", dlg.applyUpdatesButton.isVisible(), "BTN_CANCEL=", dlg.cancelButton.isVisible(), flush=True)

orig_nc = UpdaterApp._is_netcheck_successful
UpdaterApp._is_netcheck_successful = lambda: False
dlg.applyUpdatesButton.click()
app.processEvents()
print("AFTER_NETFAIL_HEADLINE=", repr(dlg.headline.text()), "START_VISIBLE=", dlg.applyUpdatesButton.isVisible(), "CANCEL_ENABLED=", dlg.cancelButton.isEnabled(), flush=True)
UpdaterApp._is_netcheck_successful = orig_nc

dlg2 = UpdaterApp.UpdaterApp(should_skip_netcheck=False, launch_target=UpdaterApp.default_launch_target())
dlg2.show()
app.processEvents()
real_nc = UpdaterApp._is_netcheck_successful()
print("REAL_SYSNET_NETCHECK=", real_nc, flush=True)

orig_dom0 = Updater.apply_updates_dom0
orig_en = Updater.enable_dom0_state
orig_st = Updater.apply_dom0_state
orig_mig = Updater.migration_is_required
orig_tpl = Updater.apply_updates_templates

def fake_tpl(cb):
    for pct in (0, 25, 50, 75, 100):
        cb(pct)
    return Updater.UpdateStatus.UPDATES_OK

Updater.apply_updates_dom0 = lambda: Updater.UpdateStatus.UPDATES_OK
Updater.enable_dom0_state = lambda: Updater.UpdateStatus.UPDATES_OK
Updater.apply_dom0_state = lambda: Updater.UpdateStatus.UPDATES_OK
Updater.migration_is_required = lambda: False
Updater.apply_updates_templates = fake_tpl

results = []
def on_done(res):
    results.append(res)
    QTimer.singleShot(500, app.quit)

dlg2.applyUpdatesButton.click()
app.processEvents()
if hasattr(dlg2, "upgrade_thread"):
    dlg2.upgrade_thread.upgrade_signal.connect(on_done)
QTimer.singleShot(15000, app.quit)
app.exec()
print("AFTER_UPDATES_OK_HEADLINE=", repr(dlg2.headline.text()), "PROGRESS=", dlg2.progressBar.value(), "INBOX_BTN_VISIBLE=", dlg2.inboxOpenButton.isVisible(), "RESULTS=", results, flush=True)
"""
            rc_g, out_g, err_g = run_as_user(f"python3 -c {subprocess.list2cmdline([gui_driver])}", xenv, timeout=90)
            buf.append(f"\n=== 2. PyQt6 GUI click flow (real Xorg :0, real sys-net netcheck, UpgradeThread) rc={rc_g} ===\n{out_g}{err_g}\n")

        if mode in ("all", "gui_f05_netcheck_crash"):
            crash_driver = r"""
import sys, unittest.mock as mock
from PyQt6.QtCore import QTimer
from PyQt6.QtWidgets import QApplication
from sdw_updater import UpdaterApp

app = QApplication(sys.argv)
dlg = UpdaterApp.UpdaterApp(should_skip_netcheck=False, launch_target=UpdaterApp.default_launch_target())
dlg.show()
app.processEvents()
with mock.patch("subprocess.check_output", return_value=b"\xff\xfe\n"):
    QTimer.singleShot(100, dlg.applyUpdatesButton.click)
    QTimer.singleShot(3000, app.quit)
    app.exec()
print("SURVIVED_NONUTF8_NETCHECK")
"""
            rc_c, out_c, err_c = run_as_user(f"python3 -c {subprocess.list2cmdline([crash_driver])}", xenv, timeout=60)
            buf.append(f"\n=== 3. Finding 05 GUI behavior on non-UTF-8 sys-net netcheck rc={rc_c} ===\nSTDOUT:\n{out_c}\nSTDERR:\n{err_c}\n")

        _, log_tail, _ = run(["tail", "-n", "40", "/home/user/.securedrop_updater/updater.log"], timeout=20)
        buf.append(f"\n=== updater.log tail ===\n{log_tail}\n")
    finally:
        if bak_flag.exists():
            run(["rm", "-rf", str(flag_dir)])
            run(["cp", "-a", str(bak_flag), str(flag_dir)])
            run(["chown", "-R", "user:user", str(flag_dir)])
        (LOG_DIR / "07-sdw-updater-gui.log").write_text("".join(buf))
    print("DONE: 07-sdw-updater-gui.log", flush=True)


if __name__ == "__main__":
    main()
