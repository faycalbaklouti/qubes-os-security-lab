#!/usr/bin/python3
"""tarhash.py < tar stream: sha256 of everything after the member's ustar header (sparse map + data + EOF blocks).
The header holds the PID-based name GNUSparseFile.<pid>, so the whole-stream hash differs on every run."""
import hashlib
import io
import sys
import tarfile

inp = sys.stdin.buffer
head = inp.read(1 << 26)  # 64 MiB: the GNU sparse map of a 20 GiB image can be several MiB
t = tarfile.open(fileobj=io.BytesIO(head), mode="r:")
m = t.next()
# start right after the file's own ustar header (the last ustar block before the data), so the GNU sparse 1.0
# map is hashed too but the PAX/ustar names with the PID are not
hdr = [o for o in range(m.offset, m.offset_data, tarfile.BLOCKSIZE) if head[o + 257:o + 262] == b"ustar"]
off = hdr[-1] + tarfile.BLOCKSIZE
h = hashlib.sha256(head[off:])
total = len(head)
while True:
    b = inp.read(1 << 22)
    if not b:
        break
    h.update(b)
    total += len(b)
print("header %d bytes (name %s, realsize %s); after-header sha256 %s; stream %d bytes" % (
    off, m.name, m.pax_headers.get("GNU.sparse.realsize"), h.hexdigest(), total))
