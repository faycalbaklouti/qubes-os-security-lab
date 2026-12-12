#!/usr/bin/env python3
"""login.py <tag>: log in as root on the hvc1 console of an i3 VM (if not already logged in)."""
import socket, sys, time

sock = f"/srv/e2e/runs/i3/vm/{sys.argv[1]}/hvc1.sock"


def talk(data, wait=2.0):
    s = socket.socket(socket.AF_UNIX)
    s.settimeout(1)
    s.connect(sock)
    s.sendall(data)
    end = time.time() + wait
    buf = b""
    while time.time() < end:
        try:
            c = s.recv(4096)
            if c:
                buf += c
        except socket.timeout:
            pass
    s.close()
    return buf


out = talk(b"\n")
print(repr(out[-200:]))
if b"login:" in out:
    talk(b"root\n", 2)
    out = talk(b"qubeslab\n", 4)
    print(repr(out[-300:]))
out = talk(b"echo I3_''SHELL_OK\n", 2)
print("SHELL_OK" if b"I3_SHELL_OK" in out else "NO_SHELL", repr(out[-200:]))
