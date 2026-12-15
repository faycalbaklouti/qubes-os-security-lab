#!/usr/bin/env python3
# Run a bash script as root in a lab's dom0 over its hvc1 console, or fetch a dom0 file.
#   d0.py <lab> <timeout> <script-file|->      prints the output, exits with the script's status
#   d0.py <lab> <timeout> --get <dom0-path> <local-path>
# The script is uploaded in base64 chunks because a tty line holds at most 4095 characters.
import base64
import fcntl
import os
import re
import socket
import sys
import time
import uuid

lab, timeout = sys.argv[1], float(sys.argv[2])
sock_path = f"/srv/e2e/{lab}/vm/hvc1.sock"
lock = open(f"/srv/e2e/{lab}/vm/hvc1.lock", "w")
fcntl.flock(lock, fcntl.LOCK_EX)


def run(cmd, tmo, stream=False):
    tag = uuid.uuid4().hex[:10]
    begin_mark, end_mark = f"__BEGIN_{tag}__", f"__END_{tag}__"
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(2.0)
    s.connect(sock_path)
    s.sendall(b"\n")
    time.sleep(0.3)
    try:
        while s.recv(65536):
            pass
    except socket.timeout:
        pass
    payload = f"printf '__BEGIN_%s__\\n' '{tag}'; (\n{cmd}\n); rc=$?; printf '\\n%s:%d\\n' '{end_mark}' \"$rc\"\n"
    s.sendall(payload.encode())
    buf = ""
    shown = 0
    deadline = time.time() + tmo
    end_re = re.compile(rf"{re.escape(end_mark)}:(\d+)")
    while time.time() < deadline:
        try:
            chunk = s.recv(65536)
        except socket.timeout:
            continue
        if not chunk:
            time.sleep(0.1)
            continue
        buf += chunk.decode(errors="replace")
        if begin_mark in buf:
            after = buf.split(begin_mark, 1)[1]
            m = end_re.search(after)
            body = after[:m.start()] if m else after[:max(shown, len(after) - len(end_mark) - 8)]
            if stream and len(body) > shown:
                sys.stdout.write(body[shown:].replace("\r", ""))
                sys.stdout.flush()
                shown = len(body)
            if m:
                s.close()
                return int(m.group(1)), ("" if stream else body.lstrip("\r\n").replace("\r", ""))
    s.close()
    sys.stderr.write(buf[-4000:] + f"\nTIMEOUT waiting for {end_mark}\n")
    return 124, ""


def login():
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(2.0)
    s.connect(sock_path)
    s.sendall(b"\n")
    time.sleep(1.0)
    buf = b""
    try:
        while True:
            chunk = s.recv(65536)
            if not chunk:
                break
            buf += chunk
    except socket.timeout:
        pass
    if buf.rstrip().endswith(b"login:"):
        s.sendall(b"root\n")
        time.sleep(1.5)
        s.sendall(b"qubeslab\n")
        time.sleep(2.5)
    s.close()


login()
if sys.argv[3] == "--get":
    rc, out = run(f"base64 -w 0 {sys.argv[4]}", timeout)
    if rc:
        sys.exit(rc)
    with open(sys.argv[5], "wb") as f:
        f.write(base64.b64decode("".join(out.split())))
    sys.exit(0)

src = sys.argv[3]
data = sys.stdin.buffer.read() if src == "-" else open(src, "rb").read()
data = b"export PAGER=cat SYSTEMD_PAGER=cat SYSTEMD_COLORS=0 TERM=dumb LC_ALL=C\n" + data
tag = uuid.uuid4().hex[:8]
b64 = base64.b64encode(data).decode()
rc, _ = run(f"stty -echo 2>/dev/null; mkdir -p /root/u25v/tmp && : > /root/u25v/tmp/{tag}.b64", 60)
if rc:
    sys.exit(rc)
for i in range(0, len(b64), 3000):
    rc, _ = run(f"printf %s '{b64[i:i + 3000]}' >> /root/u25v/tmp/{tag}.b64", 60)
    if rc:
        sys.exit(rc)
rc, out = run(f"base64 -d /root/u25v/tmp/{tag}.b64 > /root/u25v/tmp/{tag}.sh && bash /root/u25v/tmp/{tag}.sh < /dev/null 2>&1", timeout, stream=True)
sys.stdout.write(out)
sys.exit(rc)
