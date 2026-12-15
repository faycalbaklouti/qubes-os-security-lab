#!/usr/bin/env python3
# Send Ctrl-C to a lab's hvc1 root shell and print what the console shows: hvc1-intr.py <lab>
import socket
import sys
import time

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(2.0)
s.connect(f"/srv/e2e/{sys.argv[1]}/vm/hvc1.sock")
for _ in range(3):
    s.sendall(b"\x03")
    time.sleep(1.0)
s.sendall(b"\necho __INTR_OK__\n")
time.sleep(2.0)
buf = b""
try:
    while True:
        chunk = s.recv(65536)
        if not chunk:
            break
        buf += chunk
except socket.timeout:
    pass
print(buf.decode(errors="replace")[-3000:])
