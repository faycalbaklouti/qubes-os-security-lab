#!/usr/bin/python3
"""usage: titles_kde.py ascii|utf8"""
import json
import subprocess
import sys
import time

ATT = "untrusted"
U = ["runuser", "-u", "user", "--", "env", "DISPLAY=:0", "XAUTHORITY=/run/lightdm/user/xauthority",
     "XDG_RUNTIME_DIR=/run/user/1000", "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"]
ASCII = [("long", "L" * 40 + " long title " + "x" * 200), ("fakeprefix", "[vault] Online banking")]
UTF8 = [("rlo", "\u202e]tluav[ secret.pdf"), ("rtl-hebrew", "\u05e9\u05dc\u05d5\u05dd \u05e2\u05d5\u05dc\u05dd notes"),
        ("isolate", "\u2067[vault]\u2069 report")]


def sh(args, timeout=60):
    return subprocess.run(args, capture_output=True, text=True, timeout=timeout, cwd="/tmp")


def window(tag, title, x, y):
    cmd = ("DISPLAY=:0 /home/user/u50/u50att --no-call --timeout 120 --log /home/user/u50/t-%s.log "
           "--geometry 460x200+%d+%d --title-hex %s" % (tag, x, y, title.encode("utf-8").hex()))
    return subprocess.Popen(["qvm-run", "-q", "-u", "user", ATT, cmd])


def props():
    r = sh(U + ["python3", "/var/tmp/u65/qubewins.py"])
    return [l for l in r.stdout.splitlines() if "vm=%s " % ATT in l and "u50att" in l]


def main():
    phase = sys.argv[1]
    sets = ASCII if phase == "ascii" else UTF8
    print("host %s boot_id %s phase %s" % (sh(["hostname"]).stdout.strip(),
          open("/proc/sys/kernel/random/boot_id").read().strip(), phase), flush=True)
    print("feature gui-allow-utf8-titles: %s" % (sh(["qvm-features", ATT, "gui-allow-utf8-titles"]).stdout.strip() or "unset"), flush=True)
    procs = [window(tag, t, 20 + 500 * (i % 2), 60 + 260 * (i // 2)) for i, (tag, t) in enumerate(sets)]
    time.sleep(6)
    for l in props():
        print("PROP", l, flush=True)
    print("MARK %s-1-title-bars" % phase, flush=True)
    time.sleep(4)
    sh(U + ["xdotool", "mousemove", "237", "778"])
    time.sleep(3)
    print("MARK %s-2-task-tooltip" % phase, flush=True)
    time.sleep(4)
    sh(U + ["xdotool", "mousemove", "640", "400"])
    print("ALTTAB %s-3-alt-tab" % phase, flush=True)
    time.sleep(12)
    sh(["qvm-run", "-q", "-u", "user", ATT, "pkill -x u50att; true"])
    for p in procs:
        p.wait(timeout=30)
    print("TITLES_DONE %s" % phase, flush=True)


if __name__ == "__main__":
    main()
