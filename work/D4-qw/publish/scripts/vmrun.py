#!/usr/bin/python3
"""Host side: vmrun.py <vm> <timeout> <script-file|-> : run a bash script in a lane D4 KVM VM.

Talks to the guest runner over the VM's virtio-serial unix socket (<vm>.sock in this directory).
Prints the script's output and exits with its return code.
"""
import base64
import os
import socket
import sys
import time
import uuid

here = os.path.dirname(os.path.abspath(__file__))
vm, timeout, src = sys.argv[1], float(sys.argv[2]), sys.argv[3]
script = sys.stdin.read() if src == "-" else open(src).read()
cid = uuid.uuid4().hex[:12].encode()
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect(os.path.join(here, vm + ".sock"))
s.sendall(cid + b" " + base64.b64encode(script.encode()) + b"\n")
s.settimeout(5)
buf = b""
end = time.time() + timeout
while time.time() < end:
    try:
        d = s.recv(1 << 20)
    except socket.timeout:
        continue
    if not d:
        time.sleep(0.5)
        continue
    buf += d
    while b"\n" in buf:
        line, buf = buf.split(b"\n", 1)
        parts = line.split(b" ", 2)
        if len(parts) == 3 and parts[0] == cid:
            sys.stdout.write(base64.b64decode(parts[2]).decode(errors="replace"))
            sys.exit(int(parts[1]))
print("[vmrun: no answer from %s within %ss]" % (vm, timeout))
sys.exit(124)
