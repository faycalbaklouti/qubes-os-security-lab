#!/usr/bin/env python3
"""Wait for a root shell on a lab's hvc1 console after a dom0 (re)boot; log in if a login prompt shows.
usage: hvc1-wait.py LAB TIMEOUT   (same steps as the end of /srv/e2e/scripts/boot-lab.sh)"""
import re, socket, sys, time
lab, limit = sys.argv[1], float(sys.argv[2])
path = "/srv/e2e/%s/vm/hvc1.sock" % lab
start = time.time()
while time.time() - start < limit:
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(3); s.connect(path)
        s.sendall(b"\necho __QUBES_DOM0_UP__\n"); time.sleep(1.5)
        buf = b""
        while True:
            try:
                chunk = s.recv(4096)
                if not chunk:
                    break
                buf += chunk
            except socket.timeout:
                break
        s.close()
        if re.search(rb"(?<!echo )__QUBES_DOM0_UP__", buf):
            print("DOM0_SHELL after %ds" % (time.time() - start)); sys.exit(0)
        if b"login:" in buf:
            s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(3); s.connect(path)
            s.sendall(b"root\n"); time.sleep(1); s.sendall(b"qubeslab\n"); time.sleep(1); s.close()
    except OSError:
        pass
    time.sleep(5)
print("TIMEOUT"); sys.exit(1)
