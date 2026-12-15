#!/usr/bin/python3
"""Run EXP-U50 prompt trials on a Qubes OS dom0 (as root, under LOCK.display).

usage: u50run.py TRIALS.json [trial-name ...]
"""
import json
import os
import shutil
import subprocess
import sys
import time

BASE = "/root/completion-20261212/EXP-U65/prompt"
UBASE = "/var/tmp/u65"
ATT = "untrusted"
VAULT = "vault"
POL = "/etc/qubes/policy.d/29-exp-u65.policy"
UENV = ["runuser", "-u", "user", "--", "env", "DISPLAY=:0",
        "XAUTHORITY=/run/lightdm/user/xauthority", "XDG_RUNTIME_DIR=/run/user/1000",
        "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"]


def sh(args, timeout=60, **kw):
    return subprocess.run(args, capture_output=True, text=True, timeout=timeout, **kw)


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
        found = sh(UENV + ["timeout", "5", "xdotool", "search", "--name",
                           "^Operation execution$"]).stdout.split()
        if not found:
            break
        sh(UENV + ["timeout", "5", "xdotool", "windowactivate", "--sync", found[0]])
        time.sleep(1.5)
        sh(UENV + ["timeout", "5", "xdotool", "key", "Escape"])
        time.sleep(0.8)
        closed.append(found[0])
    return closed


def run_trial(tr, outroot):
    name = tr["name"]
    d = os.path.join(outroot, name)
    os.makedirs(d, exist_ok=True)
    hooks = []
    for cmd in tr.get("pre", []):
        r = sh(["bash", "-c", cmd], timeout=300)
        hooks.append({"pre": cmd, "rc": r.returncode, "out": (r.stdout + r.stderr)[-2000:]})
    set_policy(tr.get("policy"))
    sh(["qvm-run", "-q", "-u", "root", VAULT, "rm -rf /home/user/QubesIncoming"])
    sh(["qvm-run", "-q", "-u", "user", ATT,
        "pkill -x u50att; pkill -x u65att; pkill -f qfile-agent; mkdir -p /home/user/u50; rm -f /home/user/u50/payload2.txt; "
        "rm -f /home/user/u50/att.log; echo marker-%s > /home/user/u50/payload.txt" % name])
    plan = dict(tr.get("plan", {}))
    plan.setdefault("duration", 25)
    with open(os.path.join(d, "plan.json"), "w", encoding="utf-8") as f:
        json.dump(plan, f)
    with open(os.path.join(d, "trial.json"), "w", encoding="utf-8") as f:
        json.dump(tr, f, indent=1)
    t_start = time.time()
    shutil.chown(d, "user", "user")
    atspi = subprocess.Popen(UENV + ["python3", UBASE + "/u65atspi.py",
                                     d + "/atspi.jsonl", str(plan["duration"] + 8)])
    time.sleep(1.0)
    mon = subprocess.Popen(UENV + ["python3", UBASE + "/u65mon.py", d, d + "/plan.json"])
    time.sleep(1.0)
    att_cmd = "DISPLAY=:0 /home/user/u50/%s %s --log /home/user/u50/att.log" % (tr.get("bin", "u50att"), tr["att"])
    att = subprocess.Popen(["qvm-run", "-q", "-u", "user", ATT, att_cmd])
    mon.wait(timeout=plan["duration"] + 30)
    try:
        att.wait(timeout=40)
    except subprocess.TimeoutExpired:
        att.kill()
    leftovers = close_leftover_prompts()
    time.sleep(2)
    atspi.terminate()
    for cmd in tr.get("post", []):
        r = sh(["bash", "-c", cmd], timeout=300)
        hooks.append({"post": cmd, "rc": r.returncode, "out": (r.stdout + r.stderr)[-2000:]})
    res = {"name": name, "t_start": t_start, "leftover_prompts_closed": leftovers, "hooks": hooks}
    res["att_log"] = sh(["qvm-run", "-p", "-u", "user", ATT, "cat /home/user/u50/att.log"]).stdout
    res["vault_files"] = sh(["qvm-run", "-p", "-u", "user", VAULT,
                             "find /home/user/QubesIncoming -type f -exec sh -c 'echo \"$1: $(cat $1)\"' _ {} \\; 2>/dev/null"]).stdout
    res["journal"] = sh(["journalctl", "--since", "@%d" % int(t_start), "--no-pager",
                         "-o", "short-iso-precise", "-g", "qrexec|policy|Filecopy"]).stdout
    with open(os.path.join(d, "att.log"), "w", encoding="utf-8") as f:
        f.write(res["att_log"])
    with open(os.path.join(d, "vault.txt"), "w", encoding="utf-8") as f:
        f.write(res["vault_files"])
    with open(os.path.join(d, "journal.txt"), "w", encoding="utf-8") as f:
        f.write(res["journal"])
    with open(os.path.join(d, "result.json"), "w", encoding="utf-8") as f:
        json.dump(res, f, indent=1)
    print("%s: vault=[%s] leftovers=%s" % (name, res["vault_files"].strip(), leftovers), flush=True)


def main():
    trials = json.load(open(sys.argv[1]))
    only = set(sys.argv[2:])
    stamp = time.strftime("%Y%m%dT%H%M%SZ", time.gmtime())
    outroot = os.path.join(UBASE, "runs", stamp)
    os.makedirs(outroot, exist_ok=True)
    for f in ("u65mon.py", "u65atspi.py"):
        shutil.copy(os.path.join(BASE, f), UBASE)
    for root, dirs, files in os.walk(UBASE):
        for n in dirs + files:
            shutil.chown(os.path.join(root, n), "user", "user")
    shutil.chown(UBASE, "user", "user")
    print("outroot", outroot, "boot_id", open("/proc/sys/kernel/random/boot_id").read().strip(),
          flush=True)
    try:
        for tr in trials:
            if only and tr["name"] not in only:
                continue
            run_trial(tr, outroot)
    finally:
        set_policy(None)
        close_leftover_prompts()
        shutil.copytree(outroot, os.path.join(BASE, "runs", stamp), dirs_exist_ok=True)


if __name__ == "__main__":
    main()
