#!/usr/bin/python3
"""Save what a VNC viewer receives from the GUI domain's x11vnc (full framebuffer, Raw encoding).

usage: rfbshot.py OUT.png [PORT]
"""
import socket
import struct
import sys

from PIL import Image

out = sys.argv[1]
port = int(sys.argv[2]) if len(sys.argv) > 2 else 5900
s = socket.create_connection(("127.0.0.1", port), timeout=15)


def rx(n):
    b = b""
    while len(b) < n:
        c = s.recv(n - len(b))
        if not c:
            raise EOFError("server closed")
        b += c
    return b


rx(12)
s.sendall(b"RFB 003.008\n")
ntypes = rx(1)[0]
if ntypes == 0:
    raise SystemExit("refused: " + rx(struct.unpack(">I", rx(4))[0]).decode())
if 1 not in rx(ntypes):
    raise SystemExit("server wants authentication")
s.sendall(b"\x01")
if struct.unpack(">I", rx(4))[0] != 0:
    raise SystemExit("security handshake failed")
s.sendall(b"\x01")
w, h = struct.unpack(">HH", rx(4))
rx(16)
rx(struct.unpack(">I", rx(4))[0])
s.sendall(struct.pack(">BxxxBBBBHHHBBBxxx", 0, 32, 24, 0, 1, 255, 255, 255, 16, 8, 0))
s.sendall(struct.pack(">BxHi", 2, 1, 0))
s.sendall(struct.pack(">BBHHHH", 3, 0, 0, 0, w, h))
img = Image.new("RGB", (w, h))
covered = 0
while covered < w * h:
    mtype = rx(1)[0]
    if mtype == 0:
        rx(1)
        for _ in range(struct.unpack(">H", rx(2))[0]):
            x, y, rw, rh, enc = struct.unpack(">HHHHi", rx(12))
            if enc != 0:
                raise SystemExit("unexpected encoding %d" % enc)
            img.paste(Image.frombytes("RGB", (rw, rh), rx(rw * rh * 4), "raw", "BGRX"), (x, y))
            covered += rw * rh
    elif mtype == 2:
        continue
    elif mtype == 3:
        rx(3)
        rx(struct.unpack(">I", rx(4))[0])
    else:
        raise SystemExit("unexpected message %d" % mtype)
img.save(out)
print(out, w, h)
