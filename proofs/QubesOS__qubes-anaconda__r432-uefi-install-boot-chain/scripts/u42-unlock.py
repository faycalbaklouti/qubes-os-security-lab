#!/usr/bin/env python3
import json, os, re, socket, sys, time
from pathlib import Path

vm = Path(sys.argv[1])
limit = float(sys.argv[2]) if len(sys.argv) > 2 else 900.0
offset = int(sys.argv[3]) if len(sys.argv) > 3 else 0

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
        hs.sendall(b"<lab-passphrase>\n")
        time.sleep(1)
    hs.close()
    return False

log_path = vm / "com1.log"
pid_path = vm / "qemu.pid"
sends = 0
last_send = 0.0
seen_crypt = None
start = time.time()
while time.time() - start < limit:
    txt = log_path.read_bytes()[offset:].decode(errors="ignore") if log_path.exists() else ""
    if "U42-L01-PLANTED-ROOT" in txt:
        print("RESULT PLANTED_ROOT after %ds" % (time.time() - start), flush=True)
        sys.exit(0)
    if "Hardware Dom0 halted" in txt or "conflicts with E820 map" in txt:
        print("RESULT DOM0_HALTED_E820 after %ds" % (time.time() - start), flush=True)
        sys.exit(2)
    if "Couldn't obtain the File System Protocol Interface" in txt:
        print("RESULT XEN_EFI_NO_FS after %ds" % (time.time() - start), flush=True)
        sys.exit(3)
    switched = "Switch Root" in txt or "switching root" in txt.lower()
    if seen_crypt is None and ("systemd-cryptsetup" in txt or "Cryptography Setup" in txt or "passphrase" in txt.lower() or "Enter passphrase" in txt):
        seen_crypt = time.time()
    if not switched and seen_crypt is not None and time.time() - seen_crypt > 15 and time.time() - last_send > 40 and sends < 6:
        print("SENDING_LUKS_PASSPHRASE_VIA_QMP (try %d) at %ds" % (sends + 1, time.time() - start), flush=True)
        qmp_send_text("<lab-passphrase>\n")
        sends += 1
        last_send = time.time()
        time.sleep(5)
        continue
    try:
        if switched and hvc1_probe():
            print("RESULT DOM0_UP after %ds" % (time.time() - start), flush=True)
            sys.exit(0)
    except Exception:
        pass
    if pid_path.exists():
        try:
            os.kill(int(pid_path.read_text().strip()), 0)
        except OSError:
            print("RESULT QEMU_EXITED after %ds" % (time.time() - start), flush=True)
            sys.exit(4)
    time.sleep(5)
print("RESULT TIMEOUT after %ds" % (time.time() - start), flush=True)
sys.exit(1)
