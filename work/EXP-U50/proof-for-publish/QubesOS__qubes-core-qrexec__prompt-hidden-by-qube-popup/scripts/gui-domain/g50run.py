#!/usr/bin/python3
"""Run EXP-U50 prompt trials with the prompt shown by a GUI domain (dom0 side, as root).

usage: g50run.py TRIALS.json [trial-name ...]

Same trials as u50run.py, but the monitor (u50mon.py: frames, stacking, focus,
simulated user input through XTEST) runs in the GUI domain's own X session,
where the qrexec policy agent draws the prompt and qubes-guid draws the
test qube's windows.
"""
import json
import os
import subprocess
import sys
import time

BASE = "/root/e2e/EXP-U50/gui"
GUI = "e2e-exp-u50-gui"
ATT = "e2e-exp-u50-att"
VAULT = "e2e-exp-u50-vault"
POL = "/etc/qubes/policy.d/29-e2e-exp-u50.policy"
GBASE = "/home/user/u50"
UENV = ("runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority "
        "XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus")


def sh(args, timeout=60, **kw):
    return subprocess.run(args, capture_output=True, text=True, timeout=timeout, **kw)


def gui(cmd, timeout=60, stdin_text=None):
    return sh(["qvm-run", "-p", "-u", "root", "--no-gui", GUI, cmd], timeout=timeout,
              input=stdin_text)


def clocks():
    return {"dom0": time.time(),
            "gui": float(gui("date +%s.%N").stdout.strip() or 0),
            "att": float(sh(["qvm-run", "-p", "--no-gui", ATT, "date +%s.%N"]).stdout.strip() or 0)}


def set_policy(lines):
    if lines:
        with open(POL + ".tmp", "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
        os.chmod(POL + ".tmp", 0o664)
        os.rename(POL + ".tmp", POL)
    elif os.path.exists(POL):
        os.unlink(POL)


def close_leftover_prompts():
    closed = []
    for _ in range(5):
        found = gui(UENV + " timeout 5 xdotool search --name '^Operation execution$'").stdout.split()
        if not found:
            break
        gui(UENV + " timeout 5 xdotool windowactivate --sync " + found[0])
        time.sleep(1.5)
        gui(UENV + " timeout 5 xdotool key Escape")
        time.sleep(0.8)
        closed.append(found[0])
    return closed


def run_trial(tr, stamp, outroot):
    name = tr["name"]
    d = os.path.join(outroot, name)
    os.makedirs(d, exist_ok=True)
    gd = "%s/runs/%s/%s" % (GBASE, stamp, name)
    hooks = []
    for cmd in tr.get("pre", []):
        r = sh(["bash", "-c", cmd], timeout=300)
        hooks.append({"pre": cmd, "rc": r.returncode, "out": (r.stdout + r.stderr)[-2000:]})
    set_policy(tr.get("policy"))
    sh(["qvm-run", "-q", "-u", "root", VAULT, "rm -rf /home/user/QubesIncoming"])
    sh(["qvm-run", "-q", "-u", "user", ATT,
        "pkill -x u50att; pkill -f qfile-agent; mkdir -p /home/user/u50; "
        "rm -f /home/user/u50/att.log; echo marker-%s > /home/user/u50/payload.txt" % name])
    plan = dict(tr.get("plan", {}))
    plan.setdefault("duration", 25)
    gui("%s mkdir -p %s" % (UENV, gd))
    gui("%s tee %s/plan.json >/dev/null" % (UENV, gd), stdin_text=json.dumps(plan))
    with open(os.path.join(d, "trial.json"), "w", encoding="utf-8") as f:
        json.dump(tr, f, indent=1)
    clk = clocks()
    t_start = time.time()
    mon = subprocess.Popen(["qvm-run", "-p", "-u", "root", "--no-gui", GUI,
                            "%s python3 %s/u50mon.py %s %s/plan.json" % (UENV, GBASE, gd, gd)],
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    time.sleep(1.5)
    att_cmd = "DISPLAY=:0 /home/user/u50/u50att %s --log /home/user/u50/att.log" % tr["att"]
    att = subprocess.Popen(["qvm-run", "-q", "-u", "user", ATT, att_cmd])
    mon_out, _ = mon.communicate(timeout=plan["duration"] + 40)
    try:
        att.wait(timeout=40)
    except subprocess.TimeoutExpired:
        att.kill()
    leftovers = close_leftover_prompts()
    time.sleep(2)
    for cmd in tr.get("post", []):
        r = sh(["bash", "-c", cmd], timeout=300)
        hooks.append({"post": cmd, "rc": r.returncode, "out": (r.stdout + r.stderr)[-2000:]})
    tar = subprocess.run(["qvm-run", "-p", "-u", "root", "--no-gui", GUI,
                          "tar -C %s/runs/%s -cf - %s" % (GBASE, stamp, name)],
                         capture_output=True, timeout=600)
    subprocess.run(["tar", "-C", outroot, "-xf", "-"], input=tar.stdout, check=True)
    gui("rm -rf %s" % gd)
    res = {"name": name, "t_start": t_start, "clocks": clk, "leftover_prompts_closed": leftovers,
           "hooks": hooks, "monitor_output": mon_out[-3000:]}
    res["att_log"] = sh(["qvm-run", "-p", "-u", "user", ATT, "cat /home/user/u50/att.log"]).stdout
    res["vault_files"] = sh(["qvm-run", "-p", "-u", "user", VAULT,
                             "find /home/user/QubesIncoming -type f -exec sh -c 'echo \"$1: $(cat $1)\"' _ {} \\; 2>/dev/null"]).stdout
    res["journal"] = sh(["journalctl", "--since", "@%d" % int(t_start), "--no-pager",
                         "-o", "short-iso-precise", "-g", "qrexec|policy|Filecopy"]).stdout
    for fn, key in (("att.log", "att_log"), ("vault.txt", "vault_files"), ("journal.txt", "journal")):
        with open(os.path.join(d, fn), "w", encoding="utf-8") as f:
            f.write(res[key])
    with open(os.path.join(d, "result.json"), "w", encoding="utf-8") as f:
        json.dump(res, f, indent=1)
    print("%s: vault=[%s] leftovers=%s" % (name, res["vault_files"].strip(), leftovers), flush=True)


def main():
    trials = json.load(open(sys.argv[1]))
    only = set(sys.argv[2:])
    stamp = time.strftime("%Y%m%dT%H%M%SZ", time.gmtime())
    outroot = os.path.join(BASE, "runs", stamp)
    os.makedirs(outroot, exist_ok=True)
    gui("cat > %s/u50mon.py && chown user:user %s/u50mon.py" % (GBASE, GBASE),
        stdin_text=open(os.path.join(BASE, "u50mon.py")).read())
    print("outroot", outroot, "boot_id", open("/proc/sys/kernel/random/boot_id").read().strip(),
          "gui_boot_id", gui("cat /proc/sys/kernel/random/boot_id").stdout.strip(), flush=True)
    try:
        for tr in trials:
            if only and tr["name"] not in only:
                continue
            run_trial(tr, stamp, outroot)
    finally:
        set_policy(None)
        close_leftover_prompts()


if __name__ == "__main__":
    main()
