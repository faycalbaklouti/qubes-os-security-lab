"""Watch the serial console of the AEM test VM during one boot.

Answers the AEM "press ENTER" prompt on the serial console (after taking a
screendump) and unplugs the AEM stick (QEMU device_del) once sealing has
synced to it, as a user would.

usage: python3 bootdrive.py <console.log> <serial.sock> <monitor.sock> <outdir> <tag> <seconds>
"""
import os
import re
import socket
import sys
import time

log, ser, mon, out, tag, secs = sys.argv[1:7]
start = os.path.getsize(log) if os.path.exists(log) else 0
deadline = time.time() + int(secs)
state = {"enter": False, "unplug": False}
events = []


def note(msg):
    line = f"[{time.strftime('%H:%M:%S')}] {msg}"
    events.append(line)
    print(line, flush=True)


def hmp(cmd):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.connect(mon)
    s.settimeout(2)
    try:
        s.recv(65536)
    except socket.timeout:
        pass
    s.sendall((cmd + "\n").encode())
    time.sleep(1)
    try:
        r = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", s.recv(65536).decode(errors="replace")).replace("(qemu)", "").strip()
        return r.splitlines()[-1] if r else ""
    except socket.timeout:
        return ""
    finally:
        s.close()


def act(text):
    if not state["enter"] and "Press <ENTER> to continue" in text:
        hmp(f"screendump {out}/{tag}-screen.png -f png")
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.connect(ser)
        s.sendall(b"\r")
        s.close()
        state["enter"] = True
        note("AEM prompt seen on the serial console; screendump taken; ENTER sent")
    if not state["unplug"] and "to be removed..." in text:
        note("seal asks to remove the AEM stick; unplugging it: " + hmp("device_del s1dev").strip())
        state["unplug"] = True


while time.time() < deadline:
    try:
        with open(log, "rb") as f:
            f.seek(start)
            text = f.read().decode(errors="replace")
    except FileNotFoundError:
        text = ""
    try:
        act(text)
    except OSError as exc:
        note(f"retry later: {exc}")
    if "login:" in text[-4000:]:
        note("login prompt reached")
        break
    time.sleep(2)
else:
    note("gave up waiting")
with open(f"{out}/{tag}-bootdrive.log", "w") as f:
    f.write("\n".join(events) + "\n")
