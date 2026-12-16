#!/usr/bin/env python3
"""gui-fuzz finding 01 reproducer: an application maps a window and destroys it at once."""
import struct, sys
def rec(t, p=b""): return struct.pack("<BH", t, len(p)) + p
minor = int(sys.argv[2])
hello = struct.pack("<I", 1 << 16 | minor) + struct.pack("<IIII", 1920, 1080, 24, 8101)
d = rec(0, hello) + rec(1) + rec(2, bytes([0])) + rec(11, bytes([0])) + rec(1)   # handshake, PUMP, APP_MAP(0), APP_DESTROY(0), PUMP
open(sys.argv[1], "wb").write(d)
