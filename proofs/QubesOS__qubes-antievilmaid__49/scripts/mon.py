"""Send one HMP command to the QEMU monitor socket and print the reply.

usage: python3 mon.py <socket> <command...>
"""
import re
import socket
import sys
import time

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect(sys.argv[1])
s.settimeout(2)


def drain():
    buf = b""
    try:
        while True:
            chunk = s.recv(65536)
            if not chunk:
                break
            buf += chunk
    except socket.timeout:
        pass
    return buf.decode(errors="replace")


drain()
s.sendall((" ".join(sys.argv[2:]) + "\n").encode())
time.sleep(1)
out = drain()
out = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", out).replace("(qemu)", "")
print(out.strip().splitlines()[-1] if out.strip() else "")
