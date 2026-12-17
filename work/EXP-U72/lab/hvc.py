#!/usr/bin/env python3
import base64
import hashlib
import json
import os
import re
import secrets
import socket
import sys
import time

VM = "/srv/e2e/EXP-U72/vm"
CHUNK = 900


def connect():
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(0.5)
    s.connect(f"{VM}/hvc1.sock")
    return s


def drain(s, until=None, wait=5.0):
    buf = b""
    end = time.time() + wait
    while time.time() < end:
        try:
            chunk = s.recv(65536)
            if chunk:
                buf += chunk
                if until is not None and re.search(until, buf):
                    return buf
        except socket.timeout:
            pass
    return buf


def qmp_type(text):
    q = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    q.settimeout(10)
    q.connect(f"{VM}/qmp.sock")
    f = q.makefile("rwb")
    f.readline()
    for obj in [{"execute": "qmp_capabilities"}] + [
            {"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": "ret" if c == "\n" else c}]}}
            for c in text]:
        f.write(json.dumps(obj).encode() + b"\n")
        f.flush()
        while "event" in json.loads(f.readline()):
            pass
        time.sleep(0.05)
    q.close()


def shell_ready(s):
    nonce = secrets.token_hex(4)
    s.sendall(b"\n")
    out = drain(s, rb"login:|Password:<redacted> ?$", 3)
    if b"Password:" in out:
        s.sendall(b"qubeslab\n")
        drain(s, rb"[#$] ?$", 8)
    elif b"login:" in out:
        s.sendall(b"root\n")
        if b"Password:" in drain(s, rb"Password:", 8):
            s.sendall(b"qubeslab\n")
        drain(s, rb"[#$] ?$", 10)
    s.sendall(f"echo __READY_{nonce}_$((6*7))__\n".encode())
    return f"__READY_{nonce}_42__".encode() in drain(s, f"__READY_{nonce}_42__".encode(), 6)


def wait(limit):
    start = time.time()
    typed = 0
    log = f"{VM}/com1-boot.log"
    while time.time() - start < limit:
        txt = open(log, "rb").read().decode(errors="ignore") if os.path.exists(log) else ""
        switched = "Switch Root" in txt or "switching root" in txt.lower()
        if not switched and "cryptsetup" in txt.lower() and time.time() - start > 120 and typed < 10 \
                and time.time() - start > 120 + typed * 60:
            print(f"typing disk passphrase over QMP (try {typed + 1})", flush=True)
            qmp_type("qubeslab\n")
            typed += 1
        try:
            s = connect()
            try:
                if shell_ready(s):
                    print(f"DOM0_READY after {int(time.time() - start)}s", flush=True)
                    return 0
            finally:
                s.close()
        except OSError:
            pass
        time.sleep(10)
    print("DOM0_TIMEOUT", flush=True)
    return 1


def send_file_lines(s, data, remote):
    b64 = base64.b64encode(data).decode()
    s.sendall(f": > {remote}.b64\n".encode())
    for i in range(0, len(b64), CHUNK):
        s.sendall(f"echo {b64[i:i + CHUNK]} >> {remote}.b64\n".encode())
        if (i // CHUNK) % 50 == 49:
            drain(s, None, 0.3)
    s.sendall(f"base64 -d {remote}.b64 > {remote} && rm -f {remote}.b64\n".encode())


def run(limit, cmd):
    nonce = secrets.token_hex(6)
    s = connect()
    try:
        if not shell_ready(s):
            print("NO_SHELL", file=sys.stderr)
            return 255
        script = f"/root/.hvc-{nonce}.sh"
        send_file_lines(s, cmd.encode(), script)
        drain(s, None, 0.5)
        s.sendall((f"bash {script} < /dev/null > /root/.hvc-{nonce}.out 2>&1; rc=$?; echo; echo __B_{nonce}__; "
                   f"base64 -w0 /root/.hvc-{nonce}.out; echo; echo __E_{nonce}_${{rc}}__; "
                   f"rm -f {script} /root/.hvc-{nonce}.out\n").encode())
        buf = drain(s, rf"(?m)^__E_{nonce}_\d+__".encode(), limit)
    finally:
        s.close()
    m = re.search(rf"(?ms)^__B_{nonce}__\r?\n(.*?)\r?\n__E_{nonce}_(\d+)__".encode(), buf)
    if not m:
        print(f"TIMEOUT_OR_PARSE_FAILURE tail={buf[-400:]!r}", file=sys.stderr)
        return 254
    sys.stdout.write(base64.b64decode(m.group(1).strip()).decode(errors="replace"))
    return int(m.group(2))


def put(local, remote):
    s = connect()
    try:
        if not shell_ready(s):
            return 255
        data = open(local, "rb").read()
        send_file_lines(s, data, remote)
        nonce = secrets.token_hex(4)
        s.sendall(f"sha256sum {remote}; echo __P_{nonce}__\n".encode())
        out = drain(s, rf"(?m)^__P_{nonce}__".encode(), 120)
    finally:
        s.close()
    ok = hashlib.sha256(data).hexdigest().encode() in out
    print("PUT_OK" if ok else f"PUT_MISMATCH {out[-300:]!r}")
    return 0 if ok else 1


if __name__ == "__main__":
    action = sys.argv[1]
    if action == "wait":
        sys.exit(wait(float(sys.argv[2]) if len(sys.argv) > 2 else 2400))
    elif action == "run":
        sys.exit(run(float(sys.argv[2]), sys.argv[3]))
    elif action == "put":
        sys.exit(put(sys.argv[2], sys.argv[3]))
    sys.exit(f"unknown action {action}")
