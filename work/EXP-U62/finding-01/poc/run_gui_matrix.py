#!/usr/bin/python3
import json
import os
import shlex
import signal
import subprocess
import time

BASE = "/root/e2e/EXP-U62"
VTMP = "/var/tmp/exp-u62"
SHOT_DIR = os.path.join(BASE, "shots")
LOG_DIR = os.path.join(BASE, "logs")
os.makedirs(SHOT_DIR, exist_ok=True)
os.makedirs(LOG_DIR, exist_ok=True)

SA = "e2e-exp-u62-sa"
TMPL = "e2e-exp-u62-tmpl"


def set_mode(vm: str, mode: str) -> None:
    subprocess.run(
        ["qvm-run", "--pass-io", "-u", "root", vm, f"printf '%s\\n' {shlex.quote(mode)} > /root/standin_mode"],
        check=True,
    )


def get_user_display_env() -> dict:
    sp = subprocess.check_output(["pgrep", "-u", "user", "-x", "xfce4-session"], text=True).splitlines()[0].strip()
    raw = open(f"/proc/{sp}/environ", "rb").read().split(b"\x00")
    env = {}
    for entry in raw:
        if b"=" in entry:
            k, v = entry.decode("utf-8", "ignore").split("=", 1)
            if k in ("DISPLAY", "XAUTHORITY", "DBUS_SESSION_BUS_ADDRESS", "XDG_RUNTIME_DIR", "PATH", "HOME", "USER"):
                env[k] = v
    return env


def run_as_user(cmd: list[str], extra_env: dict | None = None, timeout: int = 20) -> subprocess.CompletedProcess:
    uenv = get_user_display_env()
    if extra_env:
        uenv.update(extra_env)
    env_args = [f"{k}={v}" for k, v in uenv.items()]
    return subprocess.run(
        ["runuser", "-u", "user", "--", "env", *env_args, *cmd],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        timeout=timeout,
    )


def wake_and_shot(out_png: str) -> dict:
    run_as_user(["timeout", "5", "xset", "s", "reset"])
    run_as_user(["timeout", "5", "xset", "dpms", "force", "on"])
    time.sleep(1.0)
    tmp_png = f"/tmp/exp_u62_shot_{os.getpid()}.png"
    run_as_user(["timeout", "20", "xfce4-screenshooter", "-f", "-s", tmp_png], timeout=25)
    subprocess.run(["cp", tmp_png, out_png], check=True)
    try:
        os.remove(tmp_png)
    except OSError:
        pass
    from PIL import Image
    im = Image.open(out_png).convert("RGB")
    px = list(im.getdata())
    black_pct = round(100.0 * sum(1 for p in px if sum(p) < 30) / len(px), 1)
    return {"path": out_png, "size": list(im.size), "unique_colors": len(set(px)), "black_pct": black_pct}


def focus_updater_window() -> str | None:
    for _ in range(15):
        p = run_as_user(["timeout", "5", "xdotool", "search", "--onlyvisible", "--name", "Qubes OS Update"])
        wids = [w.strip() for w in p.stdout.splitlines() if w.strip()]
        if wids:
            wid = wids[-1]
            run_as_user(["timeout", "5", "xdotool", "windowactivate", "--sync", wid])
            time.sleep(0.5)
            return wid
        time.sleep(0.5)
    return None


def click_row_in_updater(wid: str, row_idx: int) -> None:
    x = 100
    y = 195 + row_idx * 40
    run_as_user(["timeout", "5", "xdotool", "mousemove", str(x), str(y), "click", "1"])
    time.sleep(1.0)


def kill_gui() -> None:
    subprocess.run(["pkill", "-u", "user", "-f", "qubes-update-gui|qui\\.updater\\.updater"], check=False)
    subprocess.run(["pkill", "-u", "user", "-f", "qubes-vm-update|vmupdate\\.vmupdate"], check=False)
    time.sleep(1.0)


def run_gui_case(
    name: str,
    sa_mode: str,
    tmpl_mode: str,
    dlm_mode: str,
    vmupdate_mode: str,
    wait_s: int,
    shots: list[tuple[str, int | None]],
) -> dict:
    kill_gui()
    set_mode(SA, sa_mode)
    set_mode(TMPL, tmpl_mode)

    uenv = get_user_display_env()
    extra_env = {}
    if vmupdate_mode == "main":
        extra_env["PATH"] = f"{VTMP}/bin:" + uenv.get("PATH", "/usr/bin:/bin")
    if dlm_mode == "stock":
        cmd = ["qubes-update-gui", "--targets", f"{SA},{TMPL}", "--force-update"]
    elif dlm_mode == "main":
        extra_env["PYTHONPATH"] = f"{VTMP}/dlm-main:{VTMP}/admin-client-main"
        cmd = ["python3", "-m", "qui.updater.updater", "--targets", f"{SA},{TMPL}", "--force-update"]
    elif dlm_mode == "main_proto":
        extra_env["PYTHONPATH"] = f"{VTMP}/dlm-main-proto:{VTMP}/admin-client-main"
        cmd = ["python3", "-m", "qui.updater.updater", "--targets", f"{SA},{TMPL}", "--force-update"]
    else:
        raise ValueError(dlm_mode)

    uenv.update(extra_env)
    env_args = [f"{k}={v}" for k, v in uenv.items()]
    log_path = os.path.join(LOG_DIR, f"gui_{name}.log")
    with open(log_path, "wb") as lf:
        proc = subprocess.Popen(
            ["runuser", "-u", "user", "--", "env", *env_args, *cmd],
            stdout=lf,
            stderr=subprocess.STDOUT,
        )
        time.sleep(wait_s)
        wid = focus_updater_window()
        shot_infos = []
        for png_name, row_idx in shots:
            if wid and row_idx is not None:
                click_row_in_updater(wid, row_idx)
            shot_infos.append(wake_and_shot(os.path.join(SHOT_DIR, png_name)))
        still_running = proc.poll() is None
        child_check = subprocess.run(
            ["pgrep", "-af", "qubes-vm-update|vmupdate\\.vmupdate"],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        ).stdout.strip()
        try:
            proc.terminate()
            proc.wait(timeout=5)
        except Exception:
            proc.kill()
    kill_gui()
    gui_log = open(log_path, "rb").read().decode("utf-8", "replace")
    return {
        "name": name,
        "sa_mode": sa_mode,
        "tmpl_mode": tmpl_mode,
        "dlm_mode": dlm_mode,
        "vmupdate_mode": vmupdate_mode,
        "wid": wid,
        "still_running": still_running,
        "child_vmupdate_alive": child_check,
        "shots": shot_infos,
        "gui_log": gui_log,
    }


def main() -> None:
    results = []
    results.append(run_gui_case(
        "01_stock_escapes", "escapes", "benign_ok", "stock", "stock", 10,
        [("01-gui-stock-4.3.26-escapes-sa.png", 0), ("02-gui-stock-4.3.26-escapes-tmpl.png", 1)],
    ))
    results.append(run_gui_case(
        "02_main_escapes", "escapes", "benign_ok", "main", "main", 10,
        [("04-gui-main-escapes-sa.png", 0), ("04b-gui-main-escapes-tmpl.png", 1)],
    ))
    results.append(run_gui_case(
        "03_main_longline_64k_arm1_before", "longline_64k", "benign_ok", "main", "main", 12,
        [("05-gui-main-longline-64k-before.png", None)],
    ))
    results.append(run_gui_case(
        "04_main_longline_64k_arm2_proto_fixed", "longline_64k", "benign_ok", "main_proto", "main", 10,
        [("06-gui-main-longline-64k-proto-fixed.png", 0)],
    ))
    results.append(run_gui_case(
        "05_main_longline_100k_with_stock_vmupdate_proto_fixed", "longline_100k", "benign_ok", "main_proto", "stock", 10,
        [("07-gui-main-longline-100k-proto-fixed-tmpl.png", 1)],
    ))
    results.append(run_gui_case(
        "06_main_longline_64k_arm3_reverted", "longline_64k", "benign_ok", "main", "main", 12,
        [("08-gui-main-longline-64k-reverted.png", None)],
    ))

    out_path = os.path.join(BASE, "gui_matrix_results_v2.json")
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2)
    print(f"WROTE {out_path} ({len(results)} GUI runs)")
    for r in results:
        err_lines = [l for l in r["gui_log"].splitlines() if any(w in l for w in ("Error", "Exception", "Traceback", "limit", "Overflow", "ValueError"))]
        print(f"  {r['name']:52s} wid={r['wid']} alive={r['still_running']} child={bool(r['child_vmupdate_alive'])} shots={[s['size'] for s in r['shots']]} errs={err_lines[-3:]}")


if __name__ == "__main__":
    main()
