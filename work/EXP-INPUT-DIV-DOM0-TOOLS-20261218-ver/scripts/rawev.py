#!/usr/bin/env python3
import os, select, struct, sys, time
dev = sys.argv[1]
dur = float(sys.argv[2])
fd = os.open(dev, os.O_RDONLY | os.O_NONBLOCK)
end = time.time() + dur
fmt = "llHHi"
sz = struct.calcsize(fmt)
count = 0
while time.time() < end:
    r, _, _ = select.select([fd], [], [], 0.2)
    if not r:
        continue
    try:
        data = os.read(fd, sz * 64)
    except OSError as e:
        print(f"END_READ: {e}")
        break
    if not data:
        break
    for i in range(0, len(data) - (len(data) % sz), sz):
        sec, usec, typ, code, val = struct.unpack(fmt, data[i:i+sz])
        if typ != 0:
            count += 1
            print(f"{sec}.{usec:06d} type={typ} code={code} (0x{code:x}) val={val}", flush=True)
os.close(fd)
print(f"TOTAL_NON_SYN={count}", flush=True)
