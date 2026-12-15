#!/usr/bin/env python3
# Copied from EXP-U25 raw/bin/unlock-wait.py for boot-lab-r44dev.sh. Types the LUKS passphrase (QMP send-key) once com1 shows the dom0 initrd's cryptsetup, then waits for a
# root shell on hvc1 (logs in as root if a login prompt is there). Env: VMDIR, BOOT_TIMEOUT, LOG_OFFSET.
import json
import os
import re
import socket
import time
from pathlib import Path

vm = Path(os.environ["VMDIR"])
limit = float(os.environ.get("BOOT_TIMEOUT", "1500"))
offset = int(os.environ.get("LOG_OFFSET", "0"))


def qmp_send_text(text):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5)
    s.connect(str(vm / "qmp.sock"))
    s.recv(4096)
    s.sendall(json.dumps({"execute": "qmp_capabilities"}).encode() + b"\n")
    s.recv(4096)
    for ch in text:
        qcode = "ret" if ch == "\n" else ch
        s.sendall(json.dumps({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": qcode}]}}).encode() + b"\n")
        time.sleep(0.06)
        s.recv(4096)
    s.close()


def hvc1_probe():
    hs = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    hs.settimeout(3)
    hs.connect(str(vm / "hvc1.sock"))
    hs.sendall(b"\necho __QUBES_DOM0_UP__\n")
    time.sleep(1.5)
    buf = b""
    while True:
        try:
            chunk = hs.recv(4096)
            if not chunk:
                break
            buf += chunk
        except socket.timeout:
            break
    if re.search(rb"(?<!echo )__QUBES_DOM0_UP__", buf):
        hs.close()
        return True
    if b"login:" in buf:
        hs.sendall(b"root\n")
        time.sleep(1)
        hs.sendall(b"qubeslab\n")
        time.sleep(1)
    hs.close()
    return False


log_path = vm / "com1-boot.log"
sends = 0
last_send = 0.0
seen_crypt = None
start = time.time()
while time.time() - start < limit:
    txt = log_path.read_bytes()[offset:].decode(errors="ignore") if log_path.exists() else ""
    switched = "Switch Root" in txt or "switching root" in txt.lower() or "cryptsetup.target" in txt
    if seen_crypt is None and ("systemd-cryptsetup" in txt or "Cryptography Setup" in txt or "passphrase" in txt.lower()):
        seen_crypt = time.time()
    if not switched and seen_crypt is not None and time.time() - seen_crypt > 15 \
            and time.time() - last_send > 30 and sends < 40:
        print("SENDING_LUKS_PASSPHRASE_VIA_QMP (try %d) at %ds" % (sends + 1, time.time() - start), flush=True)
        qmp_send_text("qubeslab\n")
        sends += 1
        last_send = time.time()
        time.sleep(5)
        continue
    try:
        if (switched or sends > 0) and hvc1_probe():
            print("DOM0_READY after %ds" % (time.time() - start), flush=True)
            raise SystemExit(0)
    except SystemExit:
        raise
    except Exception:
        pass
    time.sleep(5)
print("DOM0_BOOT_TIMEOUT (see %s)" % log_path, flush=True)
raise SystemExit(1)
