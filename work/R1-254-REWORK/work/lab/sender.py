#!/usr/bin/python3
import struct, sys, time

name = sys.argv[1].encode() + b"\0"
mib = int(sys.argv[2])
hold = float(sys.argv[3])
delay = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
if delay > 0:
    time.sleep(delay)
out = sys.stdout.buffer
out.write(struct.pack("<IIQIIII", len(name), 0o100644, mib << 20, 0, 0, 0, 0) + name)
chunk = b"\0" * (1 << 20)
try:
    for _ in range(mib):
        out.write(chunk)
    out.flush()
    time.sleep(hold)
except BrokenPipeError:
    sys.stderr.write(f"[sender {sys.argv[1]}] receiver closed connection early\n")
