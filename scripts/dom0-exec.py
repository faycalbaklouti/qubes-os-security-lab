#!/usr/bin/env python3
import socket, sys, time, uuid, re

if len(sys.argv) < 2:
    print("Usage: dom0-exec.py '<command>' [timeout_sec]", file=sys.stderr)
    sys.exit(2)

cmd = sys.argv[1]
timeout = float(sys.argv[2]) if len(sys.argv) > 2 else 120.0
tag = uuid.uuid4().hex[:10]
begin_mark = f"__BEGIN_{tag}__"
end_mark = f"__END_{tag}__"

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(2.0)
s.connect("/srv/qubes-lab/vm/hvc1.sock")

# Drain any pending bytes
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
rc = None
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
                out = after[:m.start()]
                rc = int(m.group(1))
                # Strip echoed command line if tty echo is enabled
                print(out.lstrip("\r\n"), end="")
                s.close()
                sys.exit(rc)
    except socket.timeout:
        continue

s.close()
print(buf, file=sys.stderr)
print(f"TIMEOUT waiting for {end_mark}", file=sys.stderr)
sys.exit(124)
