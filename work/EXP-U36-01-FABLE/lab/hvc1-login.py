#!/usr/bin/env python3
# Log in as root on a lab dom0's hvc1 getty (password qubeslab) so dom0-exec.py can run commands there.
# Usage: hvc1-login.py <labname>; exits 0 once a root shell answers on hvc1.
import re
import socket
import sys
import time

sock_path = f"/srv/e2e/{sys.argv[1]}/vm/hvc1.sock"
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(0.5)
s.connect(sock_path)


def read_until(pattern, wait):
    buf = ""
    end = time.time() + wait
    while time.time() < end:
        try:
            chunk = s.recv(4096)
            if chunk:
                buf += chunk.decode(errors="replace")
                if re.search(pattern, buf):
                    return buf
        except socket.timeout:
            pass
    return buf


for attempt in range(5):
    s.sendall(b"\n")
    out = read_until(r"login:|Password:<redacted> ?$", 5)
    if "Password:" in out:
        s.sendall(b"\n")
        read_until(r"login:", 8)
        continue
    if "login:" in out:
        s.sendall(b"root\n")
        if "Password:" in read_until(r"Password:", 8):
            s.sendall(b"qubeslab\n")
            read_until(r"[#$] ?$", 10)
    s.sendall(b"echo __HVC1_ROOT_$((6*7))__\n")
    if "__HVC1_ROOT_42__" in read_until(r"__HVC1_ROOT_42__", 8):
        print("ROOT_SHELL_READY")
        sys.exit(0)
    print(f"attempt {attempt}: {out[-200:]!r}")
print("NO_ROOT_SHELL")
sys.exit(1)
