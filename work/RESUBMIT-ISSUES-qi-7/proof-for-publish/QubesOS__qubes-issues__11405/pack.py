#!/usr/bin/python3
# EXP-U11 test packer: speaks the qubes.Filecopy wire format with sender-chosen
# names. Run as: qrexec-client-vm <target> qubes.Filecopy /usr/bin/python3 pack.py SPEC...
# SPEC (\xNN escapes allowed in every field):
#   f:NAME:DATA   regular file      d:NAME   directory      l:NAME:TARGET   symlink
import struct, sys, zlib, codecs, os

out = os.fdopen(1, "wb", buffering=0)
inp = os.fdopen(0, "rb", buffering=0)
crc = 0


def w(b):
    global crc
    crc = zlib.crc32(b, crc)
    out.write(b)


def esc(s):
    return codecs.escape_decode(s.encode("utf-8", "surrogateescape"))[0]


def hdr(name, mode, flen):
    w(struct.pack("<IIQIIII", len(name), mode, flen, 0, 0, 0, 0))
    w(name)


for spec in sys.argv[1:]:
    kind, _, rest = spec.partition(":")
    if kind == "f":
        name, _, data = rest.partition(":")
        name, data = esc(name), esc(data)
        hdr(name, 0o100644, len(data))
        w(data)
    elif kind == "d":
        hdr(esc(rest), 0o040755, 0)
    elif kind == "l":
        name, _, target = rest.partition(":")
        name, target = esc(name), esc(target)
        hdr(name, 0o120777, len(target))
        w(target)
w(struct.pack("<IIQIIII", 0, 0, 0, 0, 0, 0, 0))
res = inp.read(16)
if len(res) < 16:
    sys.stderr.write("receiver: no result header (%d bytes)\n" % len(res))
    sys.exit(2)
code, _pad, rcrc = struct.unpack("<IIQ", res)
ext = inp.read(4)
last = b""
if len(ext) == 4:
    last = inp.read(struct.unpack("<I", ext)[0])
sys.stderr.write("receiver: error_code=%d crc_ok=%s last=%r\n" % (code, rcrc == crc, last))
sys.exit(0 if code == 0 else 1)
