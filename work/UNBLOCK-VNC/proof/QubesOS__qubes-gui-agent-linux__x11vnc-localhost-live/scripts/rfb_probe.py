#!/usr/bin/python3
# Minimal RFB 3.8 client used for the x11vnc -localhost test.
# Connects, prints each handshake step (ProtocolVersion, offered security
# types, SecurityResult, ServerInit) and, when OUT.png is given, asks for one
# full-screen raw FramebufferUpdate and writes it out as a PNG.
# Usage: rfb_probe.py HOST PORT [OUT.png]
import socket
import struct
import sys
import time
import zlib

host, port = sys.argv[1], int(sys.argv[2])
out = sys.argv[3] if len(sys.argv) > 3 else None
t0 = time.time()


def log(msg):
    print("[rfb %6.3fs] %s" % (time.time() - t0, msg), flush=True)


def rx(s, n):
    buf = bytearray(n)
    view = memoryview(buf)
    got = 0
    while got < n:
        k = s.recv_into(view[got:], n - got)
        if not k:
            raise EOFError("server closed after %d/%d bytes" % (got, n))
        got += k
    return bytes(buf)


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))


try:
    s = socket.create_connection((host, port), timeout=8)
except OSError as e:
    log("connect %s:%d FAILED: %s" % (host, port, e))
    sys.exit(2)
s.settimeout(30)
log("TCP connected %s:%d (local %s:%d)" % ((host, port) + s.getsockname()[:2]))
ver = rx(s, 12)
log("server ProtocolVersion %r" % ver)
s.sendall(b"RFB 003.008\n")
n = rx(s, 1)[0]
if n == 0:
    (ln,) = struct.unpack(">I", rx(s, 4))
    log("server refused: %r" % rx(s, ln))
    sys.exit(3)
types = list(rx(s, n))
log("security types offered %s (1=None, 2=VNCAuth)" % types)
if 1 not in types:
    log("no None security type; stopping")
    sys.exit(4)
s.sendall(b"\x01")
(res,) = struct.unpack(">I", rx(s, 4))
log("SecurityResult %d (%s)" % (res, "OK" if res == 0 else "FAILED"))
if res:
    sys.exit(5)
s.sendall(b"\x01")  # ClientInit, shared session
w, h = struct.unpack(">HH", rx(s, 4))
pf = rx(s, 16)
(ln,) = struct.unpack(">I", rx(s, 4))
name = rx(s, ln).decode(errors="replace")
log("ServerInit %dx%d bpp=%d depth=%d name=%r" % (w, h, pf[0], pf[1], name))
if not out:
    s.close()
    log("handshake complete")
    sys.exit(0)

# 32 bpp little-endian true colour (red shift 16, green 8, blue 0), raw encoding only,
# then one non-incremental update request for the whole screen.
s.sendall(struct.pack(">B3xBBBBHHHBBB3x", 0, 32, 24, 0, 1, 255, 255, 255, 16, 8, 0))
s.sendall(struct.pack(">BxHi", 2, 1, 0))
s.sendall(struct.pack(">BBHHHH", 3, 0, 0, 0, w, h))
fb = bytearray(w * h * 4)
got = 0
while got < w * h:
    mt = rx(s, 1)[0]
    if mt == 0:  # FramebufferUpdate
        (nr,) = struct.unpack(">xH", rx(s, 3))
        for _ in range(nr):
            x, y, rw, rh, enc = struct.unpack(">HHHHi", rx(s, 12))
            if enc != 0:
                log("unexpected encoding %d" % enc)
                sys.exit(6)
            data = rx(s, rw * rh * 4)
            for row in range(rh):
                o = ((y + row) * w + x) * 4
                fb[o:o + rw * 4] = data[row * rw * 4:(row + 1) * rw * 4]
            got += rw * rh
    elif mt == 1:  # SetColourMapEntries
        _, nc = struct.unpack(">xHH", rx(s, 5))
        rx(s, nc * 6)
    elif mt == 2:  # Bell
        pass
    elif mt == 3:  # ServerCutText
        (ln,) = struct.unpack(">3xI", rx(s, 7))
        rx(s, ln)
    else:
        log("unknown server message type %d" % mt)
        sys.exit(7)
s.close()
log("FramebufferUpdate received: %d of %d pixels" % (got, w * h))

rgb = bytearray(w * h * 3)
rgb[0::3] = fb[2::4]
rgb[1::3] = fb[1::4]
rgb[2::3] = fb[0::4]
raw = b"".join(b"\x00" + bytes(rgb[y * w * 3:(y + 1) * w * 3]) for y in range(h))
png = (b"\x89PNG\r\n\x1a\n"
       + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
       + chunk(b"IDAT", zlib.compress(raw, 6))
       + chunk(b"IEND", b""))
with open(out, "wb") as f:
    f.write(png)
log("saved %s (%dx%d PNG, %d bytes)" % (out, w, h, len(png)))
