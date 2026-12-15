#!/usr/bin/python3
# Minimal qfile sender (wire format of qubes-linux-utils libqubes-rpc-filecopy.h, struct file_header).
# Sends one regular file "<name>" of <mib> MiB, then keeps the connection open for <hold> seconds
# without sending the end-of-transfer marker (as a VM that simply never finishes).
import struct, sys, time, os
name, mib, hold = sys.argv[1].encode() + b'\0', int(sys.argv[2]), float(sys.argv[3])
out = sys.stdout.buffer
out.write(struct.pack('<IIQIIII', len(name), 0o100644, mib << 20, 0, 0, 0, 0) + name)
chunk = b'\0' * (1 << 20)
try:
    for _ in range(mib):
        out.write(chunk)
    out.flush()
    time.sleep(hold)
except BrokenPipeError:
    sys.stderr.write(f"[sender {sys.argv[1]}] receiver closed the connection early\n")
