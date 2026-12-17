#!/usr/bin/env python3
# Lab screen and input over QMP (from EXP-U34 ui.py; PNG written with zlib because the lab host has no ffmpeg).
# ui.py <lab> shot <out.png> | click <x> <y> | key <qcode>[+<qcode>] ... | type <text>
import json
import os
import socket
import struct
import sys
import time
import zlib

lab, action, args = sys.argv[1], sys.argv[2], sys.argv[3:]
vm = f"/srv/e2e/{lab}/vm"
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(20)
s.connect(f"{vm}/qmp.sock")
f = s.makefile("rwb")
f.readline()


def call(obj):
    f.write(json.dumps(obj).encode() + b"\n")
    f.flush()
    while True:
        r = json.loads(f.readline())
        if "event" not in r:
            return r


def read_ppm(path):
    with open(path, "rb") as p:
        data = p.read()
    os.unlink(path)
    magic, dims, maxval, pixels = data.split(b"\n", 3)
    w, h = map(int, dims.split())
    return w, h, pixels[: w * h * 3]


def write_png(path, w, h, rgb):
    raw = b"".join(b"\x00" + rgb[y * w * 3:(y + 1) * w * 3] for y in range(h))

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    with open(path, "wb") as out:
        out.write(png)


def screen_size():
    ppm = f"{vm}/.size.ppm"
    call({"execute": "screendump", "arguments": {"filename": ppm}})
    w, h, _ = read_ppm(ppm)
    return w, h


call({"execute": "qmp_capabilities"})
if action == "shot":
    ppm = args[0] + ".ppm"
    call({"execute": "screendump", "arguments": {"filename": ppm}})
    w, h, rgb = read_ppm(ppm)
    write_png(args[0], w, h, rgb)
    print(f"{args[0]} {w}x{h}")
elif action == "click":
    w, h = screen_size()
    x, y = int(args[0]), int(args[1])
    ax, ay = x * 32767 // (w - 1), y * 32767 // (h - 1)
    move = [{"type": "abs", "data": {"axis": "x", "value": ax}}, {"type": "abs", "data": {"axis": "y", "value": ay}}]
    print(call({"execute": "input-send-event", "arguments": {"events": move}}))
    time.sleep(0.3)
    for down in (True, False):
        call({"execute": "input-send-event", "arguments": {"events": [{"type": "btn", "data": {"down": down, "button": "left"}}]}})
        time.sleep(0.15)
    print(f"clicked {x},{y} on {w}x{h}")
elif action == "key":
    for k in args:
        print(call({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": q} for q in k.split("+")]}}))
        time.sleep(0.2)
elif action == "type":
    names = {"\n": "ret", " ": "spc", "-": "minus", ".": "dot", "/": "slash", "_": "shift+minus",
             ":": "shift+semicolon", ";": "semicolon", "=": "equal", "+": "shift+equal", ",": "comma",
             "'": "apostrophe", '"': "shift+apostrophe", "|": "shift+backslash", "\\": "backslash",
             ">": "shift+dot", "<": "shift+comma", "?": "shift+slash", "[": "bracket_left", "]": "bracket_right",
             "{": "shift+bracket_left", "}": "shift+bracket_right", "`": "grave_accent", "~": "shift+grave_accent",
             "!": "shift+1", "@": "shift+2", "#": "shift+3", "$": "shift+4", "%": "shift+5", "^": "shift+6",
             "&": "shift+7", "*": "shift+8", "(": "shift+9", ")": "shift+0"}
    for ch in args[0].encode().decode("unicode_escape"):
        q = names.get(ch, "shift+" + ch.lower() if ch.isupper() else ch)
        call({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": k} for k in q.split("+")]}})
        time.sleep(0.06)
    print("typed")
