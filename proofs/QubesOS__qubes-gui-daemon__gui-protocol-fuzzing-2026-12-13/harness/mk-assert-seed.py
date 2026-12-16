#!/usr/bin/env python3
"""gui-fuzz reproducer candidate: stale _NET_FRAME_EXTENTS + off-screen override-redirect move."""
import struct, sys
def rec(t, p=b""): return struct.pack("<BH", t, len(p)) + p
def msg(t, win, body=b""): return struct.pack("<III", t, win, len(body)) + body
def v(*parts): return rec(0, b"".join(parts))
P = rec(1)
CREATE, DESTROY, MAP, UNMAP, CONFIGURE, SHMIMAGE = 130, 131, 132, 133, 134, 136
ver = struct.pack("<I", 0x10009)
x, y = int(sys.argv[2]), int(sys.argv[3])
d = (v(ver, msg(CREATE, 1, struct.pack("<iiIIII", 100, 100, 50, 40, 0, 0)), msg(MAP, 1, struct.pack("<II", 0, 0))) + P      # normal window: the WM frames it
     + v(msg(CONFIGURE, 1, struct.pack("<iiIII", 42, 62, 50, 40, 0))) + P                                                # agent acknowledges the position the WM chose
     + v(msg(UNMAP, 1)) + P                                                                                              # withdrawn: WM unframes, extents stay
     + v(msg(MAP, 1, struct.pack("<II", 0, 1))) + P                                                                      # mapped again as override-redirect
     + v(msg(CONFIGURE, 1, struct.pack("<iiIII", x, y, 50, 40, 1))) + P                                                  # move far off-screen
     + v(msg(SHMIMAGE, 1, struct.pack("<iiII", 0, 0, 10, 10))) + P)
open(sys.argv[1], "wb").write(d)
