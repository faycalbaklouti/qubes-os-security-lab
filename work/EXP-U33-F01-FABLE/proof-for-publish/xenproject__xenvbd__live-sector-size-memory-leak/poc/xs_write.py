import os
import struct
import sys

XS_WRITE = 11
XS_READ = 2


def xs(op, payload):
    fd = os.open("/dev/xen/xenbus", os.O_RDWR)
    try:
        os.write(fd, struct.pack("<IIII", op, 1, 0, len(payload)) + payload)
        hdr = os.read(fd, 16)
        rtype, _, _, rlen = struct.unpack("<IIII", hdr)
        body = b""
        while len(body) < rlen:
            body += os.read(fd, rlen - len(body))
        return rtype, body
    finally:
        os.close(fd)


path = sys.argv[1].encode()
if len(sys.argv) > 2:
    rtype, body = xs(XS_WRITE, path + b"\0" + sys.argv[2].encode())
else:
    rtype, body = xs(XS_READ, path + b"\0")
print(f"type={rtype} reply={body!r}")
sys.exit(0 if rtype in (XS_WRITE, XS_READ) else 1)
