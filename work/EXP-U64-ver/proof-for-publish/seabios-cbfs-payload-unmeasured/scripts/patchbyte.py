#!/usr/bin/env python3
"""Copy a ROM and change one byte inside a console message that occurs exactly
once, for measurement-coverage tests (does a PCR change when this region
changes?). Prints the offset that was changed."""
import sys

src, dst, needle, idx, new = sys.argv[1], sys.argv[2], sys.argv[3].encode(), int(sys.argv[4]), sys.argv[5].encode()
data = bytearray(open(src, "rb").read())
hits, start = [], 0
while (pos := data.find(needle, start)) >= 0:
    hits.append(pos)
    start = pos + 1
if len(hits) != 1:
    sys.exit(f"{src}: expected one {needle!r}, found {len(hits)} at {[hex(h) for h in hits]}")
off = hits[0] + idx
print(f"{dst}: offset {off:#x}: {bytes(data[off:off + 1])!r} -> {new!r}")
data[off:off + 1] = new
open(dst, "wb").write(data)
