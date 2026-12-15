import struct
import sys

src, kind, dst = sys.argv[1], sys.argv[2], sys.argv[3]
b = bytearray(open(src, "rb").read())
pe = struct.unpack_from("<I", b, 0x3C)[0]
nsec = struct.unpack_from("<H", b, pe + 6)[0]
optsz = struct.unpack_from("<H", b, pe + 20)[0]
opt = pe + 24
sec = opt + optsz
names = [bytes(b[sec + 40 * i:sec + 40 * i + 8]).rstrip(b"\0").decode() for i in range(nsec)]
print("sections:", names)

if kind == "sizeofimage0":
    struct.pack_into("<I", b, opt + 56, 0)
elif kind == "overlap":
    s0, s1 = sec, sec + 40
    va0 = struct.unpack_from("<I", b, s0 + 12)[0]
    struct.pack_into("<I", b, s1 + 12, va0)
    ch = struct.unpack_from("<I", b, s1 + 36)[0]
    struct.pack_into("<I", b, s1 + 36, ch & ~0xE0)
    print(f"{names[1]} VirtualAddress -> 0x{va0:x} (same as {names[0]}), CNT_* bits cleared")
else:
    sys.exit("unknown mutation")
open(dst, "wb").write(b)
