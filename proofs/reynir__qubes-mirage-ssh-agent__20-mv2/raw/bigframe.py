#!/usr/bin/python3
# Writes one SSH-agent length header, then streams filler bytes to stdout.
# usage: bigframe.py <declared length> <bytes to stream> [seconds to keep stdout open]
import struct, sys, time
n, total = int(sys.argv[1]), int(sys.argv[2])
out = sys.stdout.buffer
try:
    out.write(struct.pack('!I', n)); out.flush()
    chunk = b'\x0b' * 65536
    while total > 0:
        out.write(chunk[:min(total, 65536)]); out.flush(); total -= 65536
    if len(sys.argv) > 3:
        time.sleep(float(sys.argv[3]))
except BrokenPipeError:
    pass
