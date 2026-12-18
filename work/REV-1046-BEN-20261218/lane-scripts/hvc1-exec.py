#!/usr/bin/env python3
# REV-1046-BEN-20261218 copy of PERF-855-BEN hvc1-exec.py: run one shell command in a lab dom0 over hvc1.
# usage: hvc1-exec.py <lab> '<command>' [timeout]
import re, socket, sys, time, uuid
lab = sys.argv[1]
cmd = sys.argv[2]
limit = float(sys.argv[3]) if len(sys.argv) > 3 else 60
tag = uuid.uuid4().hex[:8]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(2)
s.connect("/srv/e2e/REV-1046-BEN-20261218/%s/vm/hvc1.sock" % lab)
def drain(t=1.5):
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
b = drain()
if b"login:" in b:
    s.sendall(b"root\n"); drain(1.5)
    s.sendall(b"qubeslab\n"); drain(3)
s.sendall(("stty -echo cols 250; echo B_%s; ( %s ) 2>&1; echo E_%s_$?\n" % (tag, cmd, tag)).encode())
out = b""
end = time.time() + limit
while time.time() < end:
    out += drain(1)
    m = re.search(rb"E_%s_(\d+)" % tag.encode(), out)
    if m:
        break
txt = out.decode(errors="replace").replace("\r", "")
i = txt.rfind("B_%s\n" % tag)
body = txt[i + len("B_%s\n" % tag):] if i >= 0 else txt
print(body.split("E_%s_" % tag)[0].rstrip())
m = re.search(r"E_%s_(\d+)" % tag, txt)
sys.exit(int(m.group(1)) if m else 124)
