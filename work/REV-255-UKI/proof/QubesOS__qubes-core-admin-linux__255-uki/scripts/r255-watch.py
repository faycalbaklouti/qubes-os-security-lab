#!/usr/bin/env python3
"""REV-255-UKI boot watcher: type the LUKS passphrase when the initrd asks for it,
then report which root came up. usage: r255-watch.py <vmdir> [timeout_s]
Prints one RESULT line: DOM0_UP (real dom0 reached a root shell on hvc1),
TEST_ROOT_INIT (the /sbin/init on the test disk's root LV ran), QEMU_EXITED, or TIMEOUT."""
import json, os, re, socket, sys, time
from pathlib import Path

vm = Path(sys.argv[1])
limit = float(sys.argv[2]) if len(sys.argv) > 2 else 900
log = vm / "com1-boot.log"
start = time.time()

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

def alive():
    try:
        os.kill(int((vm / "qemu.pid").read_text().strip()), 0)
        return True
    except Exception:
        return False

def hvc1_up():
    try:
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
        hs.close()
        if re.search(rb"(?<!echo )__QUBES_DOM0_UP__", buf):
            return True
        if b"login:" in buf:
            hs2 = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            hs2.settimeout(3)
            hs2.connect(str(vm / "hvc1.sock"))
            hs2.sendall(b"root\n")
            time.sleep(1)
            hs2.sendall(b"LAB-PASSPHRASE\n")
            time.sleep(1)
            hs2.close()
    except Exception:
        pass
    return False

def t():
    return "+%ds" % (time.time() - start)

sends = 0
last_send = 0.0
seen_crypt = None
while time.time() - start < limit:
    txt = log.read_text(errors="ignore") if log.exists() else ""
    if "R255-TEST-ROOT-INIT" in txt:
        print("RESULT TEST_ROOT_INIT", t(), flush=True)
        for _ in range(60):
            if not alive():
                break
            time.sleep(2)
        print("QEMU_ALIVE_AFTER", alive(), flush=True)
        raise SystemExit(0)
    if not alive():
        print("RESULT QEMU_EXITED", t(), flush=True)
        raise SystemExit(0)
    switched = "Switch Root" in txt or "switching root" in txt.lower()
    if seen_crypt is None and ("systemd-cryptsetup" in txt or "passphrase" in txt.lower()):
        seen_crypt = time.time()
        print("CRYPTSETUP_SEEN", t(), flush=True)
    if not switched and seen_crypt is not None and time.time() - seen_crypt > 15 \
            and time.time() - last_send > 40 and sends < 6:
        print("SENDING_LUKS_PASSPHRASE_VIA_QMP try=%d %s" % (sends + 1, t()), flush=True)
        qmp_send_text("LAB-PASSPHRASE\n")
        sends += 1
        last_send = time.time()
        time.sleep(5)
        continue
    if switched and hvc1_up():
        print("RESULT DOM0_UP", t(), flush=True)
        raise SystemExit(0)
    time.sleep(5)
print("RESULT TIMEOUT", t(), flush=True)
raise SystemExit(1)
