#!/usr/bin/python3
import sys
import time

KEYS = {c: 4 + i for i, c in enumerate("abcdefghijklmnopqrstuvwxyz")}
KEYS.update({d: 30 + i for i, d in enumerate("1234567890")})
KEYS.update({"\n": 40, " ": 44, "-": 45, ".": 55, "/": 56})
SHIFTED = {">": 55, "_": 45}


def press(ch):
    mod, key = (2, SHIFTED[ch]) if ch in SHIFTED else (0, KEYS[ch])
    with open("/dev/hidg0", "wb", buffering=0) as dev:
        dev.write(bytes([mod, 0, key, 0, 0, 0, 0, 0]))
        dev.write(bytes(8))
    time.sleep(0.05)


for line in sys.argv[1:]:
    for ch in line + "\n":
        press(ch)
    print(f"typed: {line} ({time.strftime('%H:%M:%S')})", flush=True)
    time.sleep(8)
