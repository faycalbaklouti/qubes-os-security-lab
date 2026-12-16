#!/usr/bin/python3
# Runs in the guest: grants COUNT writable pages to dom0 with /dev/xen/gntalloc, writes a marker,
# prints "READY <first-gref> <count> <contiguous>" and answers "<offset> <length>" read requests
# from /tmp/gq with hex on /tmp/gr, so dom0 can check what landed in guest memory.
import fcntl, mmap, os, struct, sys

COUNT = int(sys.argv[1]) if len(sys.argv) > 1 else 16
IOCTL_GNTALLOC_ALLOC_GREF = (24 << 16) | (ord("G") << 8) | 5

fd = os.open("/dev/xen/gntalloc", os.O_RDWR)
buf = bytearray(struct.pack("<HHIQ", 0, 1, COUNT, 0) + bytes(4 * COUNT))
fcntl.ioctl(fd, IOCTL_GNTALLOC_ALLOC_GREF, buf, True)
index = struct.unpack_from("<Q", buf, 8)[0]
grefs = struct.unpack_from("<%dI" % COUNT, buf, 16)
mem = mmap.mmap(fd, COUNT * 4096, mmap.MAP_SHARED, mmap.PROT_READ | mmap.PROT_WRITE, offset=index)
MAGIC = b"GUEST_GRANT_MAGIC_FROM_TEST_QUBE".ljust(32, b"\0")

def reset():
    mem[:] = bytes(COUNT * 4096)
    mem[0:32] = MAGIC

reset()
contiguous = list(grefs) == list(range(grefs[0], grefs[0] + COUNT))
for p in ("/tmp/gq", "/tmp/gr"):
    if not os.path.exists(p):
        os.mkfifo(p)
print("READY", grefs[0], COUNT, int(contiguous), flush=True)

while True:
    with open("/tmp/gq") as q:
        req = q.read().split()
    with open("/tmp/gr", "w") as r:
        if req[0] == "reset":
            reset()
            r.write("reset\n")
        else:
            off, length = int(req[0], 0), int(req[1], 0)
            r.write(mem[off:off + length].hex() + "\n")
