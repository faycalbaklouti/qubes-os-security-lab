#!/usr/bin/python3
"""recmark.py: read raw audio from stdin and report, for each marker byte value, how many
bytes carried it and when it was first and last seen."""
import os
import time

MARKS = (("0x11", 0x11), ("0x5a", 0x5A))
count = {name: 0 for name, _ in MARKS}
first = {}
last = {}
total = 0
tick = time.time()
print("START %.3f" % tick, flush=True)
while True:
    data = os.read(0, 4096)
    if not data:
        break
    now = time.time()
    total += len(data)
    for name, value in MARKS:
        n = data.count(bytes([value]))
        if n >= len(data) // 4:
            count[name] += n
            first.setdefault(name, now)
            last[name] = now
    if now - tick >= 1:
        tick = now
        print("T %.3f total=%d x11=%d x5a=%d" % (now, total, count["0x11"], count["0x5a"]), flush=True)
for name, _ in MARKS:
    if name in first:
        print("COUNT %s n=%d first=%.3f last=%.3f" % (name, count[name], first[name], last[name]), flush=True)
    else:
        print("COUNT %s n=0" % name, flush=True)
print("END %.3f total=%d" % (time.time(), total), flush=True)
