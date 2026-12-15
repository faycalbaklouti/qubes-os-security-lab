#!/usr/bin/python3
"""Undo the bit flip that an interrupted trial left in a test backup.

A trial flips bit (i % 8) at random.Random(seedbase + i).randrange(96, size - 32) of the
member's data and flips it back at its end (scripts/flip.py, scripts/lib.sh). Stopping the
pass between the two leaves the flip in the file. This recomputes that offset, flips the bit
back with flip.py's own code path and prints the file's sha256 before and after.
"""
import hashlib
import random
import subprocess
import sys
import tarfile

path, member, seed, bit, want = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]

def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''):
            h.update(block)
    return h.hexdigest()

with tarfile.open(path, ignore_zeros=True) as tar:
    info = next(m for m in tar if m.name == member)
off = random.Random(seed).randrange(96, info.size - 32)
before = sha(path)
print('%s: sha256 before %s' % (path, before))
if before == want:
    print('already at its original bytes, nothing to do')
    sys.exit(0)
print('flipping back bit %d at offset %d of %s (seed %d)' % (bit, off, member, seed))
print(subprocess.run([sys.executable, sys.argv[6], path, member, str(off), str(bit)], capture_output=True, text=True).stdout.strip())
after = sha(path)
print('%s: sha256 after  %s  %s' % (path, after, 'ORIGINAL BYTES RESTORED' if after == want else 'STILL DIFFERENT'))
if after != want:
    subprocess.run([sys.executable, sys.argv[6], path, member, str(off), str(bit)], capture_output=True)
    print('undone again; sha256 %s' % sha(path))
    sys.exit(1)
