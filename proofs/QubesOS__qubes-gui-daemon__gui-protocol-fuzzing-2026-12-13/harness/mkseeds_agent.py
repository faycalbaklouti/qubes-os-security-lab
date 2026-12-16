#!/usr/bin/env python3
"""gui-fuzz: seed corpus for the gui-agent fuzz target (record format: see agent_drv.c)."""
import os, struct, sys, random

M = dict(KEYPRESS=124, BUTTON=125, MOTION=126, CROSSING=127, FOCUS=128, CREATE=130, DESTROY=131,
         MAP=132, CONFIGURE=134, CLOSE=137, EXECUTE=138, CLIPBOARD_REQ=139, CLIPBOARD_DATA=140,
         KEYMAP_NOTIFY=142, WINDOW_FLAGS=145, WINDOW_DUMP_ACK=149, CLIPBOARD_DATA_IMAGE=150)
A = dict(VCHAN=0, PUMP=1, MAP=2, UNMAP=3, CONFIGURE=4, STATE=5, DOCK=6, DRAW=7, OWN=8, REQ=9, PROPDEL=10,
         DESTROY=11, NAME=12, STATE_MSG=13, TRANSIENT=14)
W = [0x400001 + i for i in range(6)]
STUB = 0x200002

def rec(t, payload=b""):
    out = b""
    if t == "VCHAN":
        for i in range(0, max(len(payload), 1), 60000):
            c = payload[i:i + 60000]
            out += struct.pack("<BH", 0, len(c)) + c
        return out
    return struct.pack("<BH", A[t], len(payload)) + payload

def msg(t, win, body=b""):
    return struct.pack("<III", M[t], win, len(body)) + body

DEFAULT_MINOR = int(sys.argv[3]) if len(sys.argv) > 3 else 9

def hello(minor=None):
    if minor is None:
        minor = DEFAULT_MINOR
    return struct.pack("<I", 1 << 16 | minor) + struct.pack("<IIII", 1920, 1080, 24, 8101)

def v(*parts): return rec("VCHAN", b"".join(parts))
P = rec("PUMP")
def a(t, *b): return rec(t, bytes(b))
def key(win, press, code, state=0): return msg("KEYPRESS", win, struct.pack("<IiiII", 2 if press else 3, 5, 5, state, code))
def button(win, press, b=1): return msg("BUTTON", win, struct.pack("<IiiII", 4 if press else 5, 5, 5, 0, b))
def motion(win, x, y): return msg("MOTION", win, struct.pack("<iiII", x, y, 0, 0))
def crossing(win, enter, mode=0): return msg("CROSSING", win, struct.pack("<IiiIIII", 7 if enter else 8, 3, 3, 0, mode, 0, 1))
def focus(win, into, mode=0): return msg("FOCUS", win, struct.pack("<III", 9 if into else 10, mode, 3))
def configure(win, x, y, w, h): return msg("CONFIGURE", win, struct.pack("<iiIII", x, y, w, h, 0))
def mapw(win, ovr=0): return msg("MAP", win, struct.pack("<II", 0, ovr))
def flags(win, s, u): return msg("WINDOW_FLAGS", win, struct.pack("<II", s, u))
def clip(text): return msg("CLIPBOARD_DATA", STUB, text)
def clipimg(w, h, seed=1):
    r = random.Random(seed)
    return msg("CLIPBOARD_DATA_IMAGE", STUB, struct.pack("<II", w, h) + bytes(r.getrandbits(8) for _ in range(w * h * 4)))

seeds = {}
seeds["input"] = (v(hello()) + P + a("MAP", 0) + P + v(configure(W[0], 30, 40, 300, 200), mapw(W[0]), focus(W[0], 1), msg("KEYMAP_NOTIFY", 0, bytes(32)),
                    key(W[0], 1, 38), key(W[0], 0, 38), key(W[0], 1, 50, 1), key(W[0], 0, 50, 0), motion(W[0], 10, 12), button(W[0], 1), button(W[0], 0),
                    crossing(W[0], 1), crossing(W[0], 0), focus(W[0], 0), flags(W[0], 1, 0), flags(W[0], 0, 1), msg("CLOSE", W[0]), msg("CLOSE", W[1])) + P)
seeds["clip-text"] = (v(hello(), clip(b"hello from another qube")) + P + a("REQ", 1, 0, 0) + P + a("REQ", 1, 1, 0) + P + a("REQ", 1, 2, 0) + P + a("REQ", 1, 3, 1) + P + a("REQ", 1, 5, 0) + P)
seeds["clip-badutf8"] = (v(hello(), clip(b"bad \xff\xfe\xc0\xaf utf8")) + P + a("REQ", 1, 1, 0) + P + a("REQ", 1, 2, 0) + P)
seeds["clip-image"] = (v(hello(), clipimg(2, 2)) + P + a("REQ", 1, 0, 0) + P + a("REQ", 1, 4, 0) + P + a("PROPDEL", 1) + P + a("REQ", 1, 1, 0) + P
                       + v(clip(b"text again"), clipimg(3, 1, 2)) + P + a("REQ", 2, 4, 1) + P)
for k in range(5):
    seeds["own-%d" % k] = (v(hello()) + P + a("OWN", k) + P + v(msg("CLIPBOARD_REQ", W[0])) + P + P + P + P)
seeds["own-old"] = (v(hello(7)) + P + a("OWN", 2) + P + v(msg("CLIPBOARD_REQ", W[0])) + P + P)
seeds["tray"] = (v(hello()) + P + a("DOCK", 5) + P + v(configure(W[5], 1600, 1040, 24, 24), motion(W[5], 3, 3), button(W[5], 1), button(W[5], 0), crossing(W[5], 1),
                   crossing(W[5], 0), focus(W[5], 1)) + P + a("DRAW", 5, 1, 1, 5, 5) + P + a("DESTROY", 5) + P + v(configure(W[5], 0, 0, 10, 10)) + P)
seeds["flags"] = (v(hello()) + P + a("MAP", 0) + a("STATE", 0, 0x0b, 3) + P + v(flags(W[0], 7, 0), flags(W[0], 0, 3), flags(W[1], 2, 0), flags(0x12345, 1, 0)) + P
                  + a("STATE_MSG", 0, 1, 0, 1, 3) + a("STATE_MSG", 0, 0, 1, 0, 0) + a("STATE_MSG", 0, 2, 2, 0, 0) + P + a("UNMAP", 0) + P)
seeds["windows"] = (v(hello()) + P + a("MAP", 0) + a("MAP", 4) + a("TRANSIENT", 1, 0) + a("MAP", 1) + a("CONFIGURE", 1) + a("NAME", 2, 1) + a("MAP", 2) + a("DRAW", 0, 1, 1, 20, 20) + P
                    + v(msg("WINDOW_DUMP_ACK", W[0]), configure(W[4], -50, -50, 5000, 4000), mapw(W[3], 1), msg("DESTROY", W[0]), msg("EXECUTE", 0, b"x" * 255), msg("CREATE", 0, bytes(24))) + P
                    + a("DESTROY", 0) + P + v(configure(W[0], 1, 1, 1, 1), focus(W[0], 1), msg("CLOSE", W[0])) + P)
seeds["old-daemon"] = v(hello(3))
seeds["new-daemon"] = v(struct.pack("<I", 0x2000a) + bytes(16))
seeds["v4"] = v(hello(4), msg("WINDOW_DUMP_ACK", W[0]), clip(b"x" * 300)) + P

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
for k, d in seeds.items():
    with open(os.path.join(out, "seed-" + k), "wb") as f:
        f.write(d)
big = sys.argv[2] if len(sys.argv) > 2 else None
if big and big != "-":
    os.makedirs(big, exist_ok=True)
    d = (v(hello(), clipimg(320, 320, 7)) + P + a("REQ", 1, 4, 0) + P + a("PROPDEL", 1) + P + a("PROPDEL", 1) + P + a("PROPDEL", 1) + P + a("REQ", 2, 4, 0) + P + a("DESTROY", 2) + P
         + a("PROPDEL", 1) + P)
    with open(os.path.join(big, "seed-incr-image"), "wb") as f:
        f.write(d)
print(len(seeds), "agent seeds written to", out)
