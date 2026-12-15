#!/usr/bin/python3
"""EXP-U50 other desktops on a real X session (bare-metal dom0, run as root under LOCK and LOCK.display).

Installs i3, i3-settings-qubes and awesome from the Qubes R4.3 dom0 repository (new packages only),
replaces xfwm4 in the running :0 session with each of them in turn, runs the checks, then puts xfwm4
back and removes exactly the installed packages.
usage: desk.py [i3] [awesome]
"""
import json
import os
import shutil
import subprocess
import sys
import time

sys.path.insert(0, "/root/e2e/EXP-U50/prompt")
import u50run  # noqa: E402  pylint: disable=wrong-import-position

B = "/root/e2e/EXP-U50/desk"
UB = "/var/tmp/e2e-exp-u50/desk"
ATT = "e2e-exp-u50-att"
VAULT = "e2e-exp-u50-vault"
UENV = u50run.UENV
STAMP = time.strftime("%Y%m%dT%H%M%SZ", time.gmtime())
OUT = os.path.join(UB, STAMP)
LOG = None
POLDEF = ["qubes.Filecopy * e2e-exp-u50-att @default ask default_target=e2e-exp-u50-vault"]


def log(msg):
    line = "== %s %s" % (time.strftime("%H:%M:%S", time.gmtime()), msg)
    print(line, flush=True)
    LOG.write(line + "\n")
    LOG.flush()


def sh(args, timeout=120, **kw):
    r = subprocess.run(args, capture_output=True, text=True, timeout=timeout, **kw)
    return r


def ush(args, timeout=60):
    return sh(UENV + args, timeout=timeout)


def shot(name):
    p = os.path.join(OUT, "shots", name + ".png")
    r = ush(["timeout", "20", "python3", UB + "/shot.py", p])
    log("shot %s %s" % (name, (r.stdout + r.stderr).strip()[-200:]))


def snapshot_tree(name):
    r = ush(["timeout", "10", "python3", "-c", STACK_PY])
    with open(os.path.join(OUT, name + ".stack.json"), "w", encoding="utf-8") as f:
        f.write(r.stdout)


STACK_PY = r"""
import json
from Xlib import X, display
d = display.Display(); root = d.screen().root
a_vm = d.intern_atom('_QUBES_VMNAME'); a_nm = d.intern_atom('_NET_WM_NAME')
out = []
def info(w):
    try:
        nm = w.get_full_property(a_nm, X.AnyPropertyType)
        vm = w.get_full_property(a_vm, X.AnyPropertyType)
        return (nm.value.decode('utf-8', 'replace') if nm else w.get_wm_name()), (vm.value.decode() if vm else None)
    except Exception:
        return None, None
for w in root.query_tree().children:
    try:
        at = w.get_attributes(); g = w.get_geometry()
    except Exception:
        continue
    if at.map_state != X.IsViewable:
        continue
    kids = []
    try:
        for c in w.query_tree().children:
            n, v = info(c)
            if n or v:
                kids.append({'name': n, 'vm': v})
    except Exception:
        pass
    n, v = info(w)
    out.append({'id': w.id, 'or': at.override_redirect, 'geom': [g.x, g.y, g.width, g.height], 'name': n, 'vm': v, 'children': kids})
print(json.dumps(out))
"""


def wm_env():
    pid = sh(["pgrep", "-u", "user", "-x", "xfwm4"]).stdout.split()
    src = pid[0] if pid else sh(["pgrep", "-u", "user", "-x", "xfce4-session"]).stdout.split()[0]
    env = {}
    with open("/proc/%s/environ" % src, "rb") as f:
        for kv in f.read().split(b"\0"):
            if b"=" in kv:
                k, v = kv.decode(errors="replace").split("=", 1)
                env[k] = v
    keep = ["DISPLAY", "XAUTHORITY", "DBUS_SESSION_BUS_ADDRESS", "SESSION_MANAGER", "XDG_RUNTIME_DIR",
            "XDG_CONFIG_DIRS", "XDG_DATA_DIRS", "XDG_SESSION_ID", "XDG_SEAT", "XDG_VTNR", "LANG",
            "HOME", "USER", "PATH", "GTK_MODULES"]
    return {k: env[k] for k in keep if k in env}


def start_as_user(cmd, env, logname):
    full = ["runuser", "-u", "user", "--", "env", "-i"] + ["%s=%s" % kv for kv in env.items()] + cmd
    lf = open(os.path.join(OUT, logname), "a")
    return subprocess.Popen(full, stdout=lf, stderr=subprocess.STDOUT, start_new_session=True,
                            cwd="/home/user")


def wm_name():
    r = ush(["timeout", "5", "python3", "-c",
             "from Xlib import display, X\nd=display.Display();r=d.screen().root\n"
             "a=d.intern_atom('_NET_SUPPORTING_WM_CHECK');p=r.get_full_property(a,X.AnyPropertyType)\n"
             "w=d.create_resource_object('window',p.value[0]) if p else None\n"
             "n=w.get_full_property(d.intern_atom('_NET_WM_NAME'),X.AnyPropertyType) if w else None\n"
             "print(n.value.decode() if n else None)"])
    return r.stdout.strip()


def procs():
    return sh(["pgrep", "-a", "-u", "user", "-x", "xfwm4|i3|awesome"]).stdout.strip().replace("\n", "; ")


def att_window(vm, args, tag):
    cmd = "DISPLAY=:0 /home/user/u50/u50att --no-call --timeout 600 --log /home/user/u50/%s.log %s" % (tag, args)
    return subprocess.Popen(["qvm-run", "-q", "-u", "user", vm, cmd])


def kill_att(vm):
    sh(["qvm-run", "-q", "-u", "user", vm, "pkill -x u50att; true"])


def hexs(s):
    return s.encode("utf-8").hex()


def restart_guid(vm):
    xid = sh(["qvm-prefs", vm, "xid"]).stdout.strip()
    sh(["pkill", "-f", "qubes-guid -N %s " % vm])
    time.sleep(1.5)
    ush(["/usr/bin/qvm-start-daemon", vm], timeout=60)
    time.sleep(2)
    conf = "/var/run/qubes/guid-conf.%s" % xid
    try:
        return open(conf, encoding="utf-8").read()
    except OSError:
        return ""


def check_windows(wm):
    log("[%s] windows of a red qube, a black qube and dom0" % wm)
    a = att_window(ATT, "--geometry 420x260+40+80", "w-red")
    v = att_window(VAULT, "--geometry 420x260+540+80", "w-black")
    d0 = start_as_user(["xfce4-terminal", "--disable-server", "--title", "dom0 terminal",
                        "--geometry", "50x10+300+420", "-x", "sleep", "60"], wm_env_saved, "dom0-term.log")
    time.sleep(4)
    snapshot_tree("%s-windows" % wm)
    shot("%s-01-red-black-dom0" % wm)
    kill_att(ATT)
    kill_att(VAULT)
    d0.terminate()
    time.sleep(1)


TITLES = [
    ("long", "L" * 40 + " long title " + "x" * 200),
    ("fakeprefix", "[e2e-exp-u50-vault] Online banking"),
]
UTF8_TITLES = [
    ("rlo", "\u202e]tluav-05u-pxe-e2e[ secret.pdf"),
    ("rtl-hebrew", "\u05e9\u05dc\u05d5\u05dd \u05e2\u05d5\u05dc\u05dd notes"),
    ("isolate", "\u2067[e2e-exp-u50-vault]\u2069 report"),
]


def check_titles(wm):
    log("[%s] titles, default gui-allow-utf8-titles" % wm)
    ps = []
    for i, (tag, t) in enumerate(TITLES):
        ps.append(att_window(ATT, "--geometry 460x200+%d+%d --title-hex %s" % (20 + 480 * (i % 2), 60 + 240 * (i // 2), hexs(t)), "t-" + tag))
    time.sleep(4)
    snapshot_tree("%s-titles-ascii" % wm)
    shot("%s-02-titles-ascii" % wm)
    if wm == "i3":
        for lay in ("tabbed", "stacking"):
            ush(["timeout", "5", "i3-msg", "layout", lay])
            time.sleep(1.5)
            shot("%s-02-titles-ascii-%s" % (wm, lay))
        ush(["timeout", "5", "i3-msg", "layout", "splith"])
    kill_att(ATT)
    time.sleep(1)
    log("[%s] titles with gui-allow-utf8-titles=1 (opt-in feature)" % wm)
    sh(["qvm-features", ATT, "gui-allow-utf8-titles", "1"])
    conf = restart_guid(ATT)
    log("guid-conf after enabling utf8 titles: %s" % " ".join(l.strip() for l in conf.splitlines() if "utf8" in l))
    for i, (tag, t) in enumerate(UTF8_TITLES):
        ps.append(att_window(ATT, "--geometry 460x200+%d+%d --title-hex %s" % (20 + 480 * (i % 2), 60 + 240 * (i // 2), hexs(t)), "u-" + tag))
    time.sleep(4)
    snapshot_tree("%s-titles-utf8" % wm)
    shot("%s-03-titles-utf8" % wm)
    if wm == "i3":
        ush(["timeout", "5", "i3-msg", "layout", "tabbed"])
        time.sleep(1.5)
        shot("%s-03-titles-utf8-tabbed" % wm)
        ush(["timeout", "5", "i3-msg", "layout", "splith"])
    if wm == "awesome":
        r = ush(["timeout", "5", "xdotool", "search", "--name", "notes"])
        for w in r.stdout.split()[:1]:
            ush(["timeout", "5", "xdotool", "windowminimize", w])
        time.sleep(1.5)
        shot("%s-03-titles-utf8-minimized" % wm)
    kill_att(ATT)
    sh(["qvm-features", "-D", ATT, "gui-allow-utf8-titles"])
    restart_guid(ATT)
    time.sleep(1)


def prompt_trials(wm):
    log("[%s] prompt trials" % wm)
    cov = " --cover-size 900x690"
    base = "--call-after-ms 1500 --timeout 28"
    trials = [
        {"name": "%s-p01-cover-or-enter" % wm, "policy": POLDEF, "att": base + " --cover or" + cov,
         "plan": {"duration": 16, "after_prompt_focus": [{"at_ms": 2500, "key": "Return"}, {"at_ms": 5000, "key": "Escape"}]}},
        {"name": "%s-p02-cover-or-enter" % wm, "policy": POLDEF, "att": base + " --cover or" + cov,
         "plan": {"duration": 16, "after_prompt_focus": [{"at_ms": 2500, "key": "Return"}, {"at_ms": 5000, "key": "Escape"}]}},
        {"name": "%s-p03-cover-or-enter" % wm, "policy": POLDEF, "att": base + " --cover or" + cov,
         "plan": {"duration": 16, "after_prompt_focus": [{"at_ms": 2500, "key": "Return"}, {"at_ms": 5000, "key": "Escape"}]}},
        {"name": "%s-p04-guard-enter-0300ms" % wm, "policy": POLDEF, "att": base + " --cover none",
         "plan": {"duration": 16, "after_prompt_focus": [{"at_ms": 300, "key": "Return"}, {"at_ms": 3000, "key": "Escape"}]}},
        {"name": "%s-p05-guard-enter-1500ms" % wm, "policy": POLDEF, "att": base + " --cover none",
         "plan": {"duration": 16, "after_prompt_focus": [{"at_ms": 1500, "key": "Return"}, {"at_ms": 3000, "key": "Escape"}]}},
        {"name": "%s-p06-cover-normal" % wm, "policy": POLDEF, "att": base + " --cover normal" + cov,
         "plan": {"duration": 16, "after_prompt_focus": [{"at_ms": 2500, "key": "Return"}, {"at_ms": 5000, "key": "Escape"}]}},
    ]
    outroot = os.path.join(OUT, "prompt")
    os.makedirs(outroot, exist_ok=True)
    shutil.chown(outroot, "user", "user")
    for tr in trials:
        u50run.run_trial(tr, outroot)
    u50run.set_policy(None)
    u50run.close_leftover_prompts()


def t42_sequence(wm):
    log("[%s] qubes-gui-daemon#193 sequence (t42 harness, lab-assisted: root in the test qube)" % wm)
    xid = sh(["qvm-prefs", ATT, "xid"]).stdout.strip()
    r = sh(["bash", "-c", "qvm-run -p -u root --no-gui %s 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm && "
            "systemctl stop qubes-gui-agent.service && printf \"#!/bin/sh\\nexit 0\\n\" > /tmp/stub && chmod +x /tmp/stub && "
            "mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout && echo guest-ready' < %s/t42_guest_icccm" % (ATT, B)],
           timeout=120)
    log("guest prep: %s" % (r.stdout + r.stderr).strip()[-300:])
    shots = os.path.join(OUT, "t42")
    os.makedirs(shots, exist_ok=True)
    shutil.chown(shots, "user", "user")
    r = sh(["python3", B + "/t42_dom0_measure.py", ATT, xid, "QVM_START_DAEMON", "193-" + wm, shots, "5"], timeout=900)
    with open(os.path.join(OUT, "t42-%s.log" % wm), "w", encoding="utf-8") as f:
        f.write(r.stdout + r.stderr)
    for line in (r.stdout + r.stderr).splitlines():
        if "SUMMARY" in line or "C-600x450" in line or "after_unmap" in line:
            log("  " + line.strip()[:400])
    r = sh(["qvm-run", "-p", "-u", "root", "--no-gui", ATT,
            "umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; systemctl is-active qubes-gui-agent"])
    log("guest restore: %s" % (r.stdout + r.stderr).strip())
    sh(["pkill", "-f", "qubes-guid -N %s " % ATT])
    time.sleep(1)
    ush(["/usr/bin/qvm-start-daemon", ATT], timeout=120)
    log("guid back: %s" % sh(["pgrep", "-af", "qubes-guid -N %s " % ATT]).stdout.strip()[:160])


def run_wm(wm):
    if wm == "i3":
        sh(["bash", "-c", "sed -e '/^exec /d' -e '/^exec_always /d' -e '/^bar {/,/^}/d' /etc/i3/config > %s/i3.config && "
            "echo 'for_window [class=\"Xfdesktop\"] move scratchpad' >> %s/i3.config && chown user:user %s/i3.config" % (UB, UB, UB)])
        cmd = ["i3", "--replace", "-c", UB + "/i3.config"]
    else:
        sh(["bash", "-c", "sed -e '/dex-autostart/d' /etc/xdg/awesome/rc.lua > %s/rc.lua && chown user:user %s/rc.lua" % (UB, UB)])
        cmd = ["awesome", "--replace", "-c", UB + "/rc.lua"]
    p = start_as_user(cmd, wm_env_saved, "%s.log" % wm)
    time.sleep(4)
    running = wm_name()
    if wm.lower() not in running.lower() and "i3" in running.lower():
        log("[%s] --replace did not take over from %s; ending i3 and starting %s without --replace"
            % (wm, running, wm))
        p.terminate()
        ush(["timeout", "5", "i3-msg", "exit"])
        time.sleep(2)
        p = start_as_user([c for c in cmd if c != "--replace"], wm_env_saved, "%s.log" % wm)
        time.sleep(4)
        running = wm_name()
    log("[%s] started: wm=%s procs=[%s]" % (wm, running, procs()))
    if wm.lower() not in running.lower():
        log("[%s] did not take over the display; skipping its checks" % wm)
        p.terminate()
        return
    shot("%s-00-started" % wm)
    try:
        check_windows(wm)
        check_titles(wm)
        prompt_trials(wm)
        t42_sequence(wm)
    finally:
        log("[%s] checks done: procs=[%s]" % (wm, procs()))


def restore_xfwm4():
    for attempt in range(2):
        if "xfwm4" in wm_name().lower():
            break
        if attempt:
            sh(["pkill", "-u", "user", "-x", "awesome"])
            ush(["timeout", "5", "i3-msg", "exit"])
            time.sleep(2)
        start_as_user(["xfwm4", "--replace"], wm_env_saved, "xfwm4-restore.log")
        time.sleep(5)
    sh(["pkill", "-u", "user", "-x", "awesome"])
    sh(["pkill", "-u", "user", "-x", "i3"])
    time.sleep(1)
    r = sh(["runuser", "-u", "user", "--", "env", "-i"] + ["%s=%s" % kv for kv in wm_env_saved.items()]
           + ["timeout", "20", "xfce4-panel", "--restart"], cwd="/home/user")
    time.sleep(6)
    log("xfce4-panel --restart rc=%d (takes the notification area back)" % r.returncode)
    log("restored: wm=%s procs=[%s]" % (wm_name(), procs()))
    shot("zz-restored-xfwm4")


def main():
    global LOG, wm_env_saved
    os.makedirs(os.path.join(OUT, "shots"), exist_ok=True)
    for root, dirs, files in os.walk(UB):
        for n in dirs + files:
            shutil.chown(os.path.join(root, n), "user", "user")
    LOG = open(os.path.join(OUT, "desk.log"), "a")
    wanted = sys.argv[1:] or ["i3", "awesome"]
    log("host %s boot_id %s ksm %s" % (os.uname().nodename, open("/proc/sys/kernel/random/boot_id").read().strip(),
                                        open("/sys/kernel/mm/ksm/run").read().strip()))
    wm_env_saved = wm_env()
    log("session wm=%s procs=[%s]" % (wm_name(), procs()))
    before = sh(["rpm", "-qa"]).stdout.split()
    dirs_before = [p for p in ("/etc/i3", "/etc/xdg/awesome") if os.path.isdir(p)]
    with open(os.path.join(OUT, "rpmqa-before.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(sorted(before)) + "\n")
    rpms = sorted(os.path.join(B, "rpms", n) for n in os.listdir(os.path.join(B, "rpms")) if n.endswith(".rpm"))
    with open("/root/e2e/SWAP.log", "a", encoding="utf-8") as f:
        f.write("%s EXP-U50 SWAP START install %d new packages (i3-4.25.1-1.fc41, i3-settings-qubes-1.17-1.fc41, awesome-4.3-15.fc41 + deps), no existing package replaced; WM switched on :0 under LOCK.display (correction to the 14:04 note: /etc/i3/config.rpmsave was removed as well)\n"
                % (time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), len(rpms)))
    r = sh(["rpm", "-K"] + rpms)
    bad = [l for l in r.stdout.splitlines() if not l.endswith("digests signatures OK")]
    log("rpm -K: %d packages, %d not OK %s" % (len(rpms), len(bad), bad[:3]))
    if bad:
        raise SystemExit("signature check failed")
    r = sh(["rpm", "-ivh"] + rpms, timeout=600)
    log("install rc=%d %s" % (r.returncode, (r.stdout + r.stderr).strip()[-400:]))
    installed = sorted(set(sh(["rpm", "-qa"]).stdout.split()) - set(before))
    log("installed: %s" % " ".join(installed))
    try:
        for wm in wanted:
            try:
                run_wm(wm)
            except Exception as ex:
                log("[%s] ERROR %r" % (wm, ex))
    finally:
        restore_xfwm4()
        if installed:
            r = sh(["rpm", "-e"] + installed, timeout=600)
            log("remove rc=%d %s" % (r.returncode, (r.stdout + r.stderr).strip()[-400:]))
        for cdir in ("/etc/i3", "/etc/xdg/awesome"):
            if not os.path.isdir(cdir) or cdir in dirs_before:
                continue
            for n in os.listdir(cdir):
                p = os.path.join(cdir, n)
                if n.endswith(".rpmsave") and sh(["rpm", "-qf", p]).returncode != 0:
                    os.unlink(p)
                    log("removed leftover %s" % p)
            if not os.listdir(cdir):
                os.rmdir(cdir)
                log("removed empty %s" % cdir)
        after = sh(["rpm", "-qa"]).stdout.split()
        with open(os.path.join(OUT, "rpmqa-after.txt"), "w", encoding="utf-8") as f:
            f.write("\n".join(sorted(after)) + "\n")
        diff = sorted(set(after) ^ set(before))
        log("rpm -qa diff before/after: %s" % (diff or "none"))
        with open("/root/e2e/SWAP.log", "a", encoding="utf-8") as f:
            f.write("%s EXP-U50 SWAP END removed %d packages; rpm -qa identical to before: %s; wm=%s\n"
                    % (time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), len(installed), not diff, wm_name()))
        shutil.copytree(OUT, os.path.join(B, "runs", STAMP), dirs_exist_ok=True)


wm_env_saved = {}
if __name__ == "__main__":
    main()
