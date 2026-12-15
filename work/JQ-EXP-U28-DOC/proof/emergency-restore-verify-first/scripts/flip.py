#!/usr/bin/python3
"""Flip one bit of one member's data inside a Qubes backup file, in place.

Uses only what anyone holding the backup file can read: the outer tar is plain, so member
names, offsets and sizes are visible. No passphrase is used anywhere in this tool.

usage: flip.py BACKUPFILE MEMBER OFFSET|random BIT [SEED]
  OFFSET is relative to the member's data; "random" picks one uniformly, leaving out
  scrypt's 96-byte header and its 32-byte trailer (both have a fixed, public position).
Prints the absolute offset, so the same call with the same offset flips the bit back.
"""
import random
import sys
import tarfile

path, member, off, bit = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
with tarfile.open(path, ignore_zeros=True) as tar:
    info = next(m for m in tar if m.name == member)
start, size = info.offset_data, info.size
if off == 'random':
    rng = random.Random(int(sys.argv[5]) if len(sys.argv) > 5 else None)
    off = rng.randrange(96, size - 32)
else:
    off = int(off)
assert 0 <= off < size
with open(path, 'r+b') as f:
    f.seek(start + off)
    byte = f.read(1)[0]
    f.seek(start + off)
    f.write(bytes([byte ^ (1 << bit)]))
print('member=%s data_start=%d size=%d offset_in_member=%d bit=%d absolute=%d' % (member, start, size, off, bit, start + off))
