import os
import struct
import sys
import time

SIZES = dict(prop=0x20, ev=0x20, key=0x300, rel=0x10, abs=0x40, msc=0x08, led=0x10, snd=0x08, ff=0x80, sw=0x11)
ORDER = ["prop", "ev", "key", "rel", "abs", "msc", "led", "snd", "ff", "sw"]
bits = {k: [0] * ((v + 63) // 64) for k, v in SIZES.items()}


def setb(field, bit):
    bits[field][bit // 64] |= 1 << (bit % 64)


EV_SYN, EV_KEY, EV_REL, EV_MSC, EV_SW, EV_LED = 0, 1, 2, 4, 5, 0x11
KEY_A, KEY_B, KEY_F13, BTN_LEFT, BTN_SIDE = 30, 48, 183, 0x110, 0x113
for e in (EV_SYN, EV_KEY, EV_REL, EV_MSC, EV_SW, EV_LED):
    setb("ev", e)
for k in (KEY_A, KEY_B, KEY_F13, BTN_LEFT, BTN_SIDE):
    setb("key", k)
setb("rel", 0)
setb("rel", 1)
setb("msc", 4)
setb("sw", 2)
setb("led", 1)

caps = b"".join(struct.pack(f"<{len(bits[k])}Q", *bits[k]) for k in ORDER)
msg = caps + b"e2e-inpdiv-fake-mouse".ljust(128, b"\0") + b"\0" * (24 * 0x40)
out = os.fdopen(1, "wb", buffering=0)
out.write(struct.pack("<II", 1, len(msg)) + msg)
sys.stderr.write(f"{time.time():.3f} hello+caps sent ({len(msg)} bytes)\n")
time.sleep(float(sys.argv[1]) if len(sys.argv) > 1 else 5)


def ev(t, c, v):
    out.write(struct.pack("<qqHHi", 0, 0, t, c, v))


SEQ = [
    (EV_KEY, KEY_A, 1), (EV_KEY, KEY_A, 0),
    (EV_KEY, KEY_B, 1), (EV_KEY, KEY_B, 0),
    (EV_KEY, KEY_F13, 1), (EV_KEY, KEY_F13, 0),
    (EV_MSC, 4, 0x70004),
    (EV_SW, 2, 1), (EV_SW, 2, 0),
    (EV_LED, 1, 1),
    (EV_REL, 0, 5), (EV_REL, 0, -5),
    (EV_KEY, BTN_SIDE, 1),
]
for t, c, v in SEQ:
    ev(t, c, v)
    ev(EV_SYN, 0, 0)
    sys.stderr.write(f"{time.time():.3f} sent type={t} code={c:#x} value={v}\n")
    time.sleep(0.2)
sys.stderr.write(f"{time.time():.3f} BTN_SIDE left pressed; exiting in 3 s without a release\n")
time.sleep(3)
