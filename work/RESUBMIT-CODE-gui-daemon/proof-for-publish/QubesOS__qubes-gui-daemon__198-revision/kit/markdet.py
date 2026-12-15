#!/usr/bin/python3
"""markdet.py: read raw s16le audio from stdin and print the time at which each marker byte value first fills a chunk."""
import os
import sys
import time

seen = set()
total = 0
print("START %.3f" % time.time(), flush=True)
while True:
    d = os.read(0, 4096)
    if not d:
        break
    now = time.time()
    total += len(d)
    for name, value in (("0x11", 0x11), ("0x5a", 0x5A)):
        if name not in seen and d.count(bytes([value])) >= len(d) // 4:
            seen.add(name)
            print("MARK %s %.3f total=%d" % (name, now, total), flush=True)
print("END %.3f total=%d" % (time.time(), total), flush=True)
