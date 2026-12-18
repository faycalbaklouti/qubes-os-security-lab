#!/usr/bin/python3
"""Launch Tor Browser from a disposable template the way the app menu does
(qvm-run --service --dispvm=DVM -- qubes.StartApp+janondisttorbrowser),
classify each start with tbf_detect.py inside the disposable, log JSON lines.

--mode preload waits until a preloaded disposable is paused, keeps it paused
for --pause seconds, then launches; --mode normal sets preload-dispvm-max to 0
so every launch boots a new disposable.
"""
import argparse
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
APP = "qubes.StartApp+janondisttorbrowser"


def run(cmd, timeout=120, stdin=None):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, input=stdin)
    except subprocess.TimeoutExpired as e:
        return subprocess.CompletedProcess(cmd, 124, e.stdout or "", e.stderr or "")


def feature(vm, name):
    r = run(["qvm-features", vm, name])
    return r.stdout.strip() if r.returncode == 0 else ""


def state(vm):
    return run(["qvm-ls", "--raw-data", "--fields", "state", vm]).stdout.strip()


def disposables(dvm):
    out = run(["qvm-ls", "--raw-data", "--fields", "name,class,template"]).stdout
    return {l.split("|")[0] for l in out.splitlines()
            if l.split("|")[1:3] == ["DispVM", dvm]}


def wait_paused_preload(dvm, timeout):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        for name in feature(dvm, "preload-dispvm").split():
            if feature(name, "preload-dispvm-completed") and state(name) == "Paused":
                return name
        time.sleep(1)
    return None


def paused_at(name):
    out = run(["journalctl", "-u", "qubesd", "--since", "-6h", "-o", "short-unix", "--no-pager",
               "--grep", "vm.%s: Paused preloaded qube" % name]).stdout.strip().splitlines()
    try:
        return float(out[-1].split()[0])
    except (IndexError, ValueError):
        return None


def wait_gone(vm, timeout=180):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if run(["qvm-check", vm]).returncode != 0:
            return True
        time.sleep(1)
    return False


def wait_running(vm, timeout=180):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if run(["qvm-check", "--quiet", "--running", vm]).returncode == 0:
            return True
        time.sleep(0.5)
    return False


def remove(vm):
    for _ in range(10):
        run(["qvm-kill", vm])
        if wait_gone(vm, 30):
            return True
    return False


def one_run(args, i, log):
    rec = {"run": i, "mode": args.mode, "dvm": args.dvm, "pause_target_s": args.pause,
           "label": args.label, "dom0_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}
    before = disposables(args.dvm)
    if args.mode == "preload":
        name = wait_paused_preload(args.dvm, 900)
        if not name:
            rec["verdict"] = "no-preload"
            return rec, None
        rec["preload"] = name
        t_paused = paused_at(name) or time.time()
        time.sleep(max(0, args.pause - (time.time() - t_paused)))
        rec["paused_for_s"] = round(time.time() - t_paused, 1)
        if args.cpu_cap:
            rec["cpu_cap"] = {"pct": args.cpu_cap,
                               "rc": run(["xl", "sched-credit2", "-d", name, "-c", str(args.cpu_cap)]).returncode}
        if state(name) != "Paused":
            rec["verdict"] = "preload-not-paused"
            rec["state_before_launch"] = state(name)
    t_launch = time.monotonic()
    if args.hold:
        first = ["qvm-run", "-q", "--no-gui", "--dispvm=" + args.dvm, "--", "sleep 86400"]
    else:
        first = ["qvm-run", "-q", "-a", "--service", "--dispvm=" + args.dvm, "--", args.app]
    proc = subprocess.Popen(first, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                            stderr=subprocess.DEVNULL, start_new_session=True)
    disp = None
    end = time.monotonic() + 300
    while time.monotonic() < end and disp is None:
        if args.mode == "preload":
            if rec["preload"] not in feature(args.dvm, "preload-dispvm").split():
                disp = rec["preload"]
        else:
            new = disposables(args.dvm) - before
            if new:
                disp = sorted(new)[0]
        time.sleep(0.5)
    rec["disp"] = disp
    rec["t_identify_s"] = round(time.monotonic() - t_launch, 1)
    if disp and args.layout_mm:
        subprocess.Popen(["bash", "-c", "sleep %s; printf '%%s\\n' '%s' | qvm-run -q -p --service "
                                "--no-autostart %s qubes.SetMonitorLayout" % (args.layout_mm_delay,
                                                                              args.layout_mm, disp)],
                               start_new_session=True)
        rec["layout_mm"] = {"layout": args.layout_mm, "delay_s": args.layout_mm_delay}
    if disp is None:
        rec["verdict"] = "no-disposable"
        return rec, proc
    if not wait_running(disp):
        rec["verdict"] = "not-running"
        return rec, proc
    rec["t_running_s"] = round(time.monotonic() - t_launch, 1)
    if args.hold:
        run(["qvm-run", "-u", "root", "--pass-io", "--no-gui", "--no-autostart", disp, "true"],
            timeout=180)
        rec["t_qrexec_ready_s"] = round(time.monotonic() - t_launch, 1)
        time.sleep(args.delay)
        if args.hook:
            h = run(["qvm-run", "-u", "root", "--pass-io", "--no-gui", "--no-autostart", disp,
                     args.hook], timeout=120)
            rec["hook"] = {"cmd": args.hook, "rc": h.returncode, "out": h.stdout[-400:]}
        if args.guid_late is not None:
            rec["guid_kill_rc"] = run(["pkill", "-f", "--", "qubes-guid -N %s " % disp]).returncode
            time.sleep(1)
        rec["t_tb_launch_s"] = round(time.monotonic() - t_launch, 1)
        subprocess.Popen(["qvm-run", "-q", "--service", "--no-autostart", disp, "--", args.app],
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)
        if args.hook_after:
            time.sleep(args.hook_after_delay)
            h = run(["qvm-run", "-u", "root", "--pass-io", "--no-gui", "--no-autostart", disp,
                     args.hook_after], timeout=120)
            rec["hook_after"] = {"cmd": args.hook_after, "rc": h.returncode, "out": h.stdout[-400:],
                                  "t_s": round(time.monotonic() - t_launch, 1)}
        if args.guid_late is not None:
            time.sleep(args.guid_late)
            g = run(["sudo", "-u", "user", "env", "DISPLAY=:0", "XAUTHORITY=/home/user/.Xauthority",
                     "qvm-start-daemon", disp], timeout=60)
            rec["guid_restart"] = {"rc": g.returncode, "err": g.stderr[-200:],
                                   "t_s": round(time.monotonic() - t_launch, 1)}
    det = open(os.path.join(HERE, "tbf_detect.py")).read()
    env = "SETTLE=%d WAIT_WINDOW=%d BROWSER_BIN=%s WAIT_SDWDATE=%d" % (
        args.settle, args.wait_window, args.browser_bin, args.wait_sdwdate)
    pre_verdict = rec.get("verdict")
    for attempt in range(5):
        r = run(["qvm-run", "-u", "root", "--pass-io", "--no-gui", "--no-autostart", disp,
                 env + " python3 -"], timeout=args.wait_window + args.settle + args.wait_sdwdate + 120,
                stdin=det)
        try:
            rec["detect"] = json.loads(r.stdout.strip().splitlines()[-1])
            rec["verdict"] = pre_verdict or rec["detect"].get("verdict")
            rec.pop("detect_rc", None)
            rec.pop("detect_err", None)
            break
        except (ValueError, IndexError):
            rec["verdict"] = "detect-failed"
            rec["detect_rc"] = r.returncode
            rec["detect_err"] = (r.stderr or "")[-500:]
            time.sleep(3)
    rec["detect_attempts"] = attempt + 1
    rec["t_detect_done_s"] = round(time.monotonic() - t_launch, 1)
    return rec, proc


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dvm", required=True)
    ap.add_argument("--mode", choices=["preload", "normal"], required=True)
    ap.add_argument("--runs", type=int, default=10)
    ap.add_argument("--pause", type=float, default=60)
    ap.add_argument("--settle", type=int, default=20)
    ap.add_argument("--wait-window", type=int, default=90)
    ap.add_argument("--label", default="")
    ap.add_argument("--keep-frozen", action="store_true")
    ap.add_argument("--hold", action="store_true")
    ap.add_argument("--delay", type=float, default=0)
    ap.add_argument("--hook", default="")
    ap.add_argument("--guid-late", type=float, default=None)
    ap.add_argument("--hook-after", default="")
    ap.add_argument("--app", default=APP)
    ap.add_argument("--preload-max", type=int, default=1)
    ap.add_argument("--wait-sdwdate", type=int, default=0)
    ap.add_argument("--layout-mm", default="")
    ap.add_argument("--layout-mm-delay", type=float, default=1.5)
    ap.add_argument("--browser-bin", default="firefox.real")
    ap.add_argument("--hook-after-delay", type=float, default=5)
    ap.add_argument("--log", required=True)
    ap.add_argument("--clock-step", type=int, default=None)
    ap.add_argument("--cpu-cap", type=int, default=0)
    args = ap.parse_args()
    if args.clock_step is not None:
        args.hook_after = "date -u -s @$(( $(date +%%s) + %d )) && date -u" % args.clock_step
    run(["qvm-features", args.dvm, "preload-dispvm-max",
         str(args.preload_max) if args.mode == "preload" else "0"])
    with open(args.log, "a") as log:
        for i in range(1, args.runs + 1):
            rec, proc = one_run(args, i, log)
            log.write(json.dumps(rec) + "\n")
            log.flush()
            print(json.dumps({k: rec.get(k) for k in ("run", "disp", "verdict", "paused_for_s")}), flush=True)
            disp = rec.get("disp")
            if disp and rec.get("verdict") == "frozen" and args.keep_frozen:
                print("KEEPING_FROZEN " + disp, flush=True)
                return
            if disp and args.cpu_cap:
                run(["xl", "sched-credit2", "-d", disp, "-c", "0"])
            if disp:
                rec_gone = remove(disp)
                if not rec_gone:
                    print("COULD_NOT_REMOVE " + disp, flush=True)
            if proc and proc.poll() is None:
                proc.send_signal(2)
                try:
                    proc.wait(30)
                except subprocess.TimeoutExpired:
                    proc.kill()
    run(["qvm-features", args.dvm, "preload-dispvm-max", "0"])


if __name__ == "__main__":
    main()
