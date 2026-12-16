#!/usr/bin/env python3
"""gui-fuzz: extra seeds using honest-agent mode (AGENT record, payload 02)."""
import os, struct, sys
def rec(t, p=b""): return struct.pack("<BH", t, len(p)) + p
def msg(t, win, body=b""): return struct.pack("<III", t, win, len(body)) + body
def v(*parts): return rec(0, b"".join(parts))
P = rec(1)
CREATE, DESTROY, MAP, UNMAP, CONFIGURE, SHMIMAGE, DOCK, FLAGS, DUMP = 130, 131, 132, 133, 134, 136, 143, 145, 147
ver = struct.pack("<I", 0x10009)
def create(w, x, y, ww, hh, ovr=0): return msg(CREATE, w, struct.pack("<iiIIII", x, y, ww, hh, 0, ovr))
def mapw(w, t=0, ovr=0): return msg(MAP, w, struct.pack("<II", t, ovr))
def conf(w, x, y, ww, hh): return msg(CONFIGURE, w, struct.pack("<iiIII", x, y, ww, hh, 0))
def shm(w, x, y, ww, hh): return msg(SHMIMAGE, w, struct.pack("<iiII", x, y, ww, hh))
def dump(w, ww, hh): return msg(DUMP, w, struct.pack("<IIII", 0, ww, hh, 24) + b"".join(struct.pack("<I", 8 + i) for i in range((ww * hh * 4 + 4095) // 4096)))
ACK = rec(20, bytes([2]))
seeds = {
  "ack-basic": ACK + v(ver, create(1, 100, 100, 200, 150), mapw(1)) + P + P + v(conf(1, 300, 200, 260, 180)) + P + P + v(dump(1, 260, 180), shm(1, 0, 0, 260, 180)) + P
               + v(msg(FLAGS, 1, struct.pack("<II", 1, 0))) + P + P + v(msg(FLAGS, 1, struct.pack("<II", 0, 1))) + P + P + v(msg(UNMAP, 1)) + P + v(mapw(1, 0, 1), conf(1, 20, 20, 80, 60)) + P + P,
  "ack-two": ACK + v(ver, create(1, 10, 10, 120, 90), create(2, 50, 50, 60, 40), mapw(1), mapw(2, 1)) + P + P + v(conf(2, 500, 400, 61, 41), conf(1, 5, 5, 121, 91)) + P + P
             + rec(8, bytes([0]) + struct.pack("<hhHH", 700, 300, 400, 300)) + P + P + rec(13, bytes([0, 0])) + P + rec(13, bytes([0, 1])) + P + rec(10, bytes([0, 0])) + P + P
             + v(msg(DESTROY, 1)) + P + P,
  "ack-tray": ACK + v(ver, create(3, 0, 0, 22, 22), msg(DOCK, 3)) + P + P + v(dump(3, 24, 24), shm(3, 0, 0, 24, 24), conf(3, 9, 9, 40, 40)) + P + P + rec(17, bytes([2, 30])) + P + P,
}
os.makedirs(sys.argv[1], exist_ok=True)
for k, d in seeds.items():
    open(os.path.join(sys.argv[1], "seed-" + k), "wb").write(d)
print(len(seeds), "seeds added")
