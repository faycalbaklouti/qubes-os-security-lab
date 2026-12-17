#!/usr/bin/python3
# Runs as root in the peer qube. Maps the victim's grants with gntdev when
# told to, and unmaps them a given delay after the victim starts freeing them.
import fcntl
import mmap
import os
import struct
import sys
import time

PAGE = 4096
MAP = (24 << 16) | (ord("G") << 8) | 0
UNMAP = (16 << 16) | (ord("G") << 8) | 1
MAGIC = 0x4E54474E54474E54
CMD_MAP, CMD_UNMAP, CMD_QUIT = 1, 2, 3
SEQ, CMD, COUNT, DELAY_US, ACK, HELLO = range(6)
CHUNK = 1024


def gmap(fd, domid, refs, writable):
    buf = bytearray(16 + 8 * len(refs))
    struct.pack_into("<IIQ", buf, 0, len(refs), 0, 0)
    for i, ref in enumerate(refs):
        struct.pack_into("<II", buf, 16 + 8 * i, domid, ref)
    fcntl.ioctl(fd, MAP, buf)
    index = struct.unpack_from("<Q", buf, 8)[0]
    prot = mmap.PROT_READ | (mmap.PROT_WRITE if writable else 0)
    return index, mmap.mmap(fd, len(refs) * PAGE, mmap.MAP_SHARED, prot, offset=index)


def gunmap(fd, index, count, area):
    area.close()
    fcntl.ioctl(fd, UNMAP, struct.pack("<QI4x", index, count))


def main():
    domid = int(sys.argv[1])
    crefs = [int(r) for r in sys.argv[2].split(",")]
    fd = os.open("/dev/xen/gntdev", os.O_RDWR)
    _, ctrl = gmap(fd, domid, crefs, True)

    def get(slot):
        return struct.unpack_from("<Q", ctrl, 8 * slot)[0]

    def put(slot, value):
        struct.pack_into("<Q", ctrl, 8 * slot, value)

    put(HELLO, MAGIC)
    seen = get(SEQ)
    maps = []
    mapped = unmapped = 0
    while True:
        seq = get(SEQ)
        if seq == seen:
            continue
        seen = seq
        cmd, count, delay_us = get(CMD), get(COUNT), get(DELAY_US)
        if cmd == CMD_MAP:
            refs = struct.unpack_from("<%dI" % count, ctrl, PAGE)
            for i in range(0, count, CHUNK):
                chunk = refs[i:i + CHUNK]
                index, area = gmap(fd, domid, chunk, False)
                maps.append((index, len(chunk), area))
            mapped += count
        elif cmd == CMD_UNMAP:
            start = time.monotonic_ns() + delay_us * 1000
            while time.monotonic_ns() < start:
                pass
            for index, n, area in maps:
                gunmap(fd, index, n, area)
                unmapped += n
            maps = []
        elif cmd == CMD_QUIT:
            put(ACK, seq)
            break
        put(ACK, seq)
    print("peer mapped=%d unmapped=%d" % (mapped, unmapped), flush=True)


if __name__ == "__main__":
    main()
