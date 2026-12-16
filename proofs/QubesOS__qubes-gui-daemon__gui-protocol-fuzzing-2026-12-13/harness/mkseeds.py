#!/usr/bin/env python3
"""gui-fuzz: seed corpus for the qubes-guid fuzz target (record format: see guid_drv.c)."""
import os, struct, sys

M = dict(KEYPRESS=124, BUTTON=125, MOTION=126, CROSSING=127, FOCUS=128, RESIZE=129, CREATE=130,
         DESTROY=131, MAP=132, UNMAP=133, CONFIGURE=134, MFNDUMP=135, SHMIMAGE=136, CLOSE=137,
         EXECUTE=138, CLIPBOARD_REQ=139, CLIPBOARD_DATA=140, WMNAME=141, KEYMAP_NOTIFY=142,
         DOCK=143, WINDOW_HINTS=144, WINDOW_FLAGS=145, WMCLASS=146, WINDOW_DUMP=147, CURSOR=148,
         WINDOW_DUMP_ACK=149, CLIPBOARD_DATA_IMAGE=150)
R = dict(VCHAN=0, PUMP=1, MOTION=2, MOTION_WIN=3, BUTTON=4, KEY=5, COPY=6, PASTE=7, ENV_CONFIGURE=8,
         ENV_SYNTH_CONFIGURE=9, ENV_REPARENT=10, ENV_WM_STATE=11, ENV_CLOSE=12, ENV_MAPSTATE=13,
         ENV_FOCUS=14, ENV_WORKAREA=15, ENV_SCREENSAVER=16, TRAY=17, CLIP_SEED=18, TIME=19, AGENT=20,
         RELOAD=21, ENV_STACK=22, ENV_PING=23)

def rec(t, payload=b""):
    return struct.pack("<BH", R[t], len(payload)) + payload

def msg(t, win, body=b""):
    return struct.pack("<III", M[t], win, len(body)) + body

def ver(minor=9, major=1):
    return struct.pack("<I", major << 16 | minor)

def v(*parts):
    return rec("VCHAN", b"".join(parts))

def create(win, x, y, w, h, ovr=0, parent=0):
    return msg("CREATE", win, struct.pack("<iiIIII", x, y, w, h, parent, ovr))

def mapw(win, trans=0, ovr=0):
    return msg("MAP", win, struct.pack("<II", trans, ovr))

def configure(win, x, y, w, h, ovr=0):
    return msg("CONFIGURE", win, struct.pack("<iiIII", x, y, w, h, ovr))

def dump(win, w, h, extra=0):
    n = (w * h * 4 + 4095) // 4096 + extra
    return msg("WINDOW_DUMP", win, struct.pack("<IIII", 0, w, h, 24) + b"".join(struct.pack("<I", 8 + i) for i in range(n)))

def mfndump(win, w, h, off=0):
    n = (w * h * 4 + off + 4095) // 4096
    return msg("MFNDUMP", win, struct.pack("<IIIIIII", 1, w, h, 24, off, n, 7) + b"".join(struct.pack("<I", 0x1000 + i) for i in range(n)))

def shm(win, x, y, w, h):
    return msg("SHMIMAGE", win, struct.pack("<iiII", x, y, w, h))

def name(win, s):
    return msg("WMNAME", win, s.ljust(128, b"\0")[:128])

def wclass(win, c, n):
    return msg("WMCLASS", win, c.ljust(64, b"\0")[:64] + n.ljust(64, b"\0")[:64])

def hints(win, flags, *vals):
    vals = list(vals) + [0] * (8 - len(vals))
    return msg("WINDOW_HINTS", win, struct.pack("<9I", flags, *vals))

def flags(win, s, u):
    return msg("WINDOW_FLAGS", win, struct.pack("<II", s, u))

def cursor(win, c):
    return msg("CURSOR", win, struct.pack("<I", c))

def clipimg(w, h):
    return msg("CLIPBOARD_DATA_IMAGE", 0, struct.pack("<II", w, h) + bytes(range(256)) * (w * h * 4 // 256) + bytes(w * h * 4 % 256))

P = rec("PUMP")
def mwin(idx=0, dx=5, dy=5): return rec("MOTION_WIN", bytes([idx, dx, dy]))
def button(b, press): return rec("BUTTON", bytes([b - 1, press]))
def key(k, press): return rec("KEY", bytes([k, press]))

seeds = {}
seeds["basic"] = (v(ver(), create(1, 100, 100, 200, 150), name(1, b"xterm"), wclass(1, b"XTerm", b"xterm"),
                    hints(1, 0x10 | 0x20, 10, 10, 1000, 800), mapw(1)) + P + v(dump(1, 200, 150), shm(1, 0, 0, 200, 150)) + P
                  + v(configure(1, 120, 110, 300, 200)) + P + mwin() + button(1, 1) + button(1, 0) + P + key(6, 1) + key(6, 0) + P
                  + v(msg("UNMAP", 1), msg("DESTROY", 1)) + P)
seeds["menu"] = (v(ver(), create(1, 50, 50, 400, 300), mapw(1)) + P + v(create(2, 60, 80, 120, 200, 1), mapw(2, 1, 1), dump(2, 120, 200), shm(2, 0, 0, 120, 200)) + P
                 + v(configure(2, -50, -50, 120, 200, 1)) + P + v(configure(2, 1900, 1070, 120, 200, 1), shm(2, 0, 0, 5, 5)) + P + v(msg("DESTROY", 1)) + P)
seeds["tray"] = (v(ver(), create(3, 0, 0, 22, 22), msg("DOCK", 3)) + P + v(dump(3, 22, 22), shm(3, 0, 0, 22, 22)) + P + mwin() + button(1, 1) + button(1, 0) + P
                 + rec("TRAY", bytes([2, 20])) + P + v(shm(3, 0, 0, 64, 64), configure(3, 5, 5, 64, 64)) + P + rec("TRAY", bytes([0, 0])) + P + rec("TRAY", bytes([1, 0])) + P
                 + v(dump(3, 48, 48), shm(3, 1, 1, 30, 30)) + P)
seeds["copy"] = (v(ver(), create(1, 100, 100, 200, 150), mapw(1)) + P + mwin() + P + rec("COPY") + P + v(msg("CLIPBOARD_DATA", 1, b"hello from fuzzvm")) + P)
seeds["paste"] = (rec("CLIP_SEED", bytes([0, 100, 0])) + v(ver(), create(1, 100, 100, 200, 150), mapw(1)) + P + mwin() + P + rec("PASTE") + P)
seeds["stale"] = (v(ver(), create(1, 100, 100, 200, 150), mapw(1)) + P + mwin() + P + rec("COPY") + P + rec("TIME", bytes([50, 0])) + rec("CLIP_SEED", bytes([0, 40, 0]))
                  + v(msg("CLIPBOARD_DATA", 1, b"late data")) + P)
seeds["imgcopy"] = (v(ver(), create(1, 100, 100, 200, 150), mapw(1)) + P + mwin() + P + rec("COPY") + P + v(clipimg(2, 2)) + P)
seeds["imgpaste"] = (rec("CLIP_SEED", bytes([1, 3, 2])) + v(ver(), create(1, 100, 100, 200, 150), mapw(1)) + P + mwin() + P + rec("PASTE") + P)
seeds["flags"] = (v(ver(), create(1, 10, 10, 300, 200), flags(1, 1, 0), mapw(1)) + P + v(flags(1, 2, 1), flags(1, 4, 0)) + P + rec("ENV_WM_STATE", bytes([0, 0x19])) + P
                  + rec("ENV_WM_STATE", bytes([0, 0x80])) + P + v(flags(1, 1, 0)) + P)
seeds["cursor"] = (v(ver(), create(1, 10, 10, 300, 200), mapw(1), cursor(1, 0), cursor(1, 0x100 + 68), cursor(1, 0x199)) + P + mwin() + P)
seeds["mfn"] = (v(ver(), create(1, 10, 10, 64, 64), mapw(1), mfndump(1, 64, 64, 16), shm(1, 0, 0, 64, 64)) + P)
seeds["wm"] = (v(ver(), create(1, 100, 100, 200, 150), mapw(1), dump(1, 200, 150)) + P + rec("ENV_REPARENT", bytes([0, 0])) + P
               + rec("ENV_CONFIGURE", bytes([0]) + struct.pack("<hhHH", 300, 200, 500, 400)) + P + rec("ENV_SYNTH_CONFIGURE", bytes([0]) + struct.pack("<hh", 310, 220)) + P
               + rec("ENV_CLOSE", bytes([0])) + rec("ENV_PING", bytes([0])) + P + rec("ENV_WORKAREA", bytes([2])) + P + rec("RELOAD") + P
               + rec("ENV_MAPSTATE", bytes([0, 0])) + P + rec("ENV_MAPSTATE", bytes([0, 1])) + P + rec("ENV_FOCUS", bytes([0])) + P + rec("ENV_STACK", bytes([0, 0])) + P
               + v(shm(1, 0, 0, 500, 400)) + P)
seeds["screen"] = (v(ver(), create(0, 0, 0, 800, 600), mapw(0), dump(0, 800, 600), create(5, 10, 10, 100, 100), mapw(5), shm(5, 0, 0, 100, 100),
                     create(6, -20, -20, 100, 100, 1), mapw(6, 0, 1), shm(6, 0, 0, 100, 100)) + P + v(msg("UNMAP", 0), shm(5, 0, 0, 10, 10), msg("DESTROY", 0), shm(5, 0, 0, 10, 10)) + P)
seeds["old"] = (v(ver(4), create(1, 1, 1, 30, 30), struct.pack("<III", M["MAP"], 1, 3) + struct.pack("<II", 0, 0), msg("MFNDUMP", 1, b"")) + P)
seeds["multi"] = (v(ver(8), create(1, 0, 0, 100, 100), create(2, 10, 10, 50, 50), create(3, 20, 20, 30, 30, 1), mapw(1), mapw(2, 1), mapw(3, 2, 1)) + P
                  + v(msg("DESTROY", 1), mapw(2, 1), msg("UNMAP", 2), mapw(2, 3), msg("DESTROY", 3), msg("DESTROY", 2)) + P)
seeds["saver"] = (rec("ENV_SCREENSAVER", bytes([1])) + v(ver(), create(1, 5, 5, 100, 100, 1), mapw(1, 0, 1)) + P + rec("ENV_SCREENSAVER", bytes([0])) + P)
seeds["stall"] = (v(ver(), create(1, 100, 100, 200, 150), mapw(1)) + P + rec("AGENT", bytes([1])) + mwin() + mwin(0, 9, 9) + button(1, 1) + button(1, 0) + P + rec("AGENT", bytes([0])) + P)
seeds["ver3"] = v(ver(3), create(1, 1, 1, 30, 30), mapw(1)) + P
seeds["badver"] = v(ver(0, 2))
seeds["dockovr"] = (v(ver(), create(4, 0, 0, 16, 16, 1), msg("DOCK", 4), mapw(4, 0, 1), msg("UNMAP", 4)) + P + v(dump(4, 16, 16), shm(4, 0, 0, 16, 16), msg("DESTROY", 4)) + P)

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
for k, d in seeds.items():
    with open(os.path.join(out, "seed-" + k), "wb") as f:
        f.write(d)
print(len(seeds), "seeds written to", out)
