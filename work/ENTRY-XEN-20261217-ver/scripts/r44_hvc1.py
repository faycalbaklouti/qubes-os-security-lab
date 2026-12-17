#!/usr/bin/env python3
"""Run a command in our throwaway R4.4 overlay VM dom0 over hvc1."""
import os
import re
import socket
import sys
import time
import uuid

SOCK = os.environ.get(
    "HVC1_SOCK",
    "/srv/qubes-lab/runs/completion-20261212/ENTRY-XEN-20261217-ver/r44-vm/hvc1.sock",
)


def run_hvc1(cmd: str, limit: float = 120.0) -> int:
    tag = uuid.uuid4().hex[:8]
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(2.0)
    s.connect(SOCK)

    def drain(t: float = 1.0) -> bytes:
        buf = b""
        end = time.time() + t
        while time.time() < end:
            try:
                c = s.recv(65536)
                if not c:
                    break
                buf += c
            except socket.timeout:
                pass
        return buf

    s.sendall(b"\n")
    b = drain(1.0)
    if b"login:" in b:
        s.sendall(b"root\n")
        drain(1.5)
        s.sendall(b"qubeslab\n")
        drain(3.0)
    wrapped = f"stty -echo cols 250; echo B_{tag}; ( {cmd} ) 2>&1; echo E_{tag}_$?\n"
    s.sendall(wrapped.encode())
    out = b""
    end = time.time() + limit
    pat = re.compile(rb"E_%s_(\d+)" % tag.encode())
    while time.time() < end:
        out += drain(1.0)
        if pat.search(out):
            break
    s.close()
    txt = out.decode(errors="replace").replace("\r", "")
    marker = f"B_{tag}\n"
    i = txt.rfind(marker)
    body = txt[i + len(marker) :] if i >= 0 else txt
    print(body.split(f"E_{tag}_")[0].rstrip())
    m = re.search(rf"E_{tag}_(\d+)", txt)
    return int(m.group(1)) if m else 124


if __name__ == "__main__":
    limit = float(sys.argv[1]) if len(sys.argv) > 1 else 120.0
    cmd = sys.stdin.read()
    sys.exit(run_hvc1(cmd, limit))
