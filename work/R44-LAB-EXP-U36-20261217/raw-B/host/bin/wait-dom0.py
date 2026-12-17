#!/usr/bin/env python3
# Wait for a root shell on the lab dom0's hvc1 console, logging in as root when a login prompt shows (lab password).
# wait-dom0.py <lab> [timeout_s]; prints DOM0_READY or DOM0_TIMEOUT.
import re
import socket
import sys
import time

lab = sys.argv[1]
limit = float(sys.argv[2]) if len(sys.argv) > 2 else 1800
path = f"/srv/e2e/{lab}/vm/hvc1.sock"
start = time.time()


def read_until(s, pattern, wait):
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


while time.time() - start < limit:
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(0.5)
        s.connect(path)
        s.sendall(b"\n")
        out = read_until(s, r"login:|Password:<redacted> ?$", 5)
        if "Password:" in out:
            s.sendall(b"\n")
            out = read_until(s, r"login:", 8)
        if "login:" in out:
            s.sendall(b"root\n")
            if "Password:" in read_until(s, r"Password:", 8):
                s.sendall(b"qubeslab\n")
                read_until(s, r"[#$] ?$", 10)
        s.sendall(b"echo __DOM0_$((6*7))_UP__\n")
        if "__DOM0_42_UP__" in read_until(s, r"__DOM0_42_UP__", 8):
            print(f"DOM0_READY after {int(time.time() - start)}s", flush=True)
            sys.exit(0)
        s.close()
    except OSError:
        pass
    time.sleep(10)
print("DOM0_TIMEOUT", flush=True)
sys.exit(1)
