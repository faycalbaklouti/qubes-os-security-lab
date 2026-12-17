#!/usr/bin/env python3
# Run one command in a lab dom0 over its hvc1 root shell (from /srv/qubes-lab/scripts/dom0-exec.py, socket per lab).
# dom0-exec.py <lab> '<command>' [timeout_sec]; exit status is the command's, 124 on timeout.
import re
import socket
import sys
import time
import uuid

lab, cmd = sys.argv[1], sys.argv[2]
timeout = float(sys.argv[3]) if len(sys.argv) > 3 else 120.0
tag = uuid.uuid4().hex[:10]
begin_mark = f"__BEGIN_{tag}__"
end_mark = f"__END_{tag}__"
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(2.0)
s.connect(f"/srv/e2e/{lab}/vm/hvc1.sock")
s.sendall(b"\n")
time.sleep(0.3)
try:
    while s.recv(4096):
        pass
except socket.timeout:
    pass
payload = f"printf '__BEGIN_%s__\\n' '{tag}'; (\n{cmd}\n); rc=$?; printf '\\n%s:%d\\n' '{end_mark}' \"$rc\"\n"
s.sendall(payload.encode())
buf = ""
deadline = time.time() + timeout
end_re = re.compile(rf"{re.escape(end_mark)}:(\d+)")
while time.time() < deadline:
    try:
        chunk = s.recv(8192)
        if not chunk:
            time.sleep(0.1)
            continue
        buf += chunk.decode(errors="replace")
        if begin_mark in buf:
            after = buf.split(begin_mark, 1)[1]
            m = end_re.search(after)
            if m:
                print(after[:m.start()].lstrip("\r\n"), end="")
                s.close()
                sys.exit(int(m.group(1)))
    except socket.timeout:
        continue
s.close()
print(buf, file=sys.stderr)
print(f"TIMEOUT waiting for {end_mark}", file=sys.stderr)
sys.exit(124)
