#!/usr/bin/python3
"""usage: clip_kde.py  (driven: KEYS lines become QMP key chords, MARK lines become framebuffer captures)"""
import os
import subprocess
import time

U = ["runuser", "-u", "user", "--", "env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
     "XDG_RUNTIME_DIR=/run/user/1000", "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"]
POL = "/etc/qubes/policy.d/29-exp-u65.policy"
B = "/root/completion-20261212/EXP-U65/prompt"


def sh(args, timeout=60, stdin=None):
    return subprocess.run(args, capture_output=True, text=True, timeout=timeout, cwd="/tmp", stdin=stdin)


def say(line):
    print(line, flush=True)


def qube_window(vm):
    r = sh(U + ["python3", "/var/tmp/u65/qubewins.py"])
    for l in r.stdout.splitlines():
        if "vm=%s " % vm in l and "u50att" in l:
            return l.split()[0]
    return None


def activate(vm):
    wid = qube_window(vm)
    sh(U + ["xdotool", "windowactivate", "--sync", str(int(wid, 16))])
    time.sleep(1.0)
    act = sh(U + ["xdotool", "getactivewindow"]).stdout.strip()
    say("activated %s window %s (active window now %s)" % (vm, wid, hex(int(act)) if act else act))


def clipfiles(tag):
    r = sh(["bash", "-c", "ls -la --time-style=+%T /var/run/qubes/qubes-clipboard.bin* 2>&1; echo source=[$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null)] data=[$(cat /var/run/qubes/qubes-clipboard.bin 2>/dev/null)]"])
    say("CLIPFILES %s\n%s" % (tag, r.stdout.strip()))


def qube_clipboard(vm):
    r = sh(["qvm-run", "-p", "-u", "user", vm, "DISPLAY=:0 python3 /home/user/u50/clipread.py"])
    say("QUBE_CLIPBOARD %s: %s" % (vm, (r.stdout + r.stderr).strip()))


def dom0_clipboard():
    r = sh(U + ["python3", "/var/tmp/u65/clipread.py"])
    say("DOM0_X_CLIPBOARD: %s" % (r.stdout + r.stderr).strip())
    r = sh(U + ["busctl", "--user", "call", "org.kde.klipper", "/klipper", "org.kde.klipper.klipper", "getClipboardHistoryMenu"])
    say("PLASMA_CLIPBOARD_HISTORY: %s" % (r.stdout + r.stderr).strip()[:400])


def copy_paste(secret, tag):
    owner = subprocess.Popen(["qvm-run", "-p", "-u", "user", "vault",
                              "DISPLAY=:0 timeout 25 python3 /home/user/u50/clipown.py %s 25" % secret],
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    time.sleep(4)
    activate("vault")
    say("KEYS ctrl,shift,c")
    time.sleep(3)
    clipfiles("%s-after-copy" % tag)
    say("MARK clip-%s-1-after-copy" % tag)
    time.sleep(2)
    activate("untrusted")
    say("KEYS ctrl,shift,v")
    time.sleep(3)
    clipfiles("%s-after-paste" % tag)
    say("MARK clip-%s-2-after-paste" % tag)
    time.sleep(2)
    qube_clipboard("untrusted")
    owner.wait(timeout=40)
    say("vault clipboard owner log: %s" % owner.stdout.read().strip().replace("\n", " | "))


def main():
    say("host %s boot_id %s %s" % (os.uname().nodename, open("/proc/sys/kernel/random/boot_id").read().strip(),
                                    time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())))
    say(sh(["rpm", "-q", "qubes-gui-daemon", "qubes-desktop-linux-manager", "plasma-workspace"]).stdout.strip())
    for vm, f in (("vault", "clipown.py"), ("untrusted", "clipread.py")):
        with open(os.path.join(B, f)) as src:
            sh(["qvm-run", "-p", "-u", "user", vm, "cat > /home/user/u50/%s" % f], stdin=src)
    procs = [subprocess.Popen(["qvm-run", "-q", "-u", "user", vm,
                               "DISPLAY=:0 /home/user/u50/u50att --no-call --geometry 420x260+%d+120 --timeout 150 --log /home/user/u50/clip-%s.log" % (x, vm)])
             for vm, x in (("vault", 60), ("untrusted", 640))]
    time.sleep(6)
    if os.path.exists(POL):
        os.unlink(POL)
    say("== 1. default policy: copy in the black qube, paste in the red qube")
    copy_paste("vault-secret-one", "a")
    dom0_clipboard()
    say("== 2. deny rule for black -> red")
    with open(POL, "w") as f:
        f.write("qubes.ClipboardPaste * vault untrusted deny\n")
    copy_paste("vault-secret-two", "b")
    os.unlink(POL)
    dom0_clipboard()
    r = sh(["journalctl", "--since", "-4min", "--no-pager", "-o", "short-iso", "-g", "ClipboardPaste|ClipboardCopy|clipboard"])
    say("JOURNAL\n" + r.stdout.strip()[-2500:])
    sh(["qvm-run", "-q", "-u", "user", "vault", "pkill -x u50att; true"])
    sh(["qvm-run", "-q", "-u", "user", "untrusted", "pkill -x u50att; true"])
    for p in procs:
        p.wait(timeout=30)
    say("CLIP_DONE")


if __name__ == "__main__":
    main()
