#!/usr/bin/env python3
# Lab screen and input over QMP (copied from EXP-U25 ui.py):
#   ui.py <lab> shot <out.png> | click <x> <y> | key <qcode> [...] | type <text>
# PERF-855-BEN copy: screendump writes PNG itself (QEMU >= 7.1), no ffmpeg on this host.
import json
import os
import socket
import subprocess
import sys
import time

lab, action, args = sys.argv[1], sys.argv[2], sys.argv[3:]
vm = f"/srv/e2e/REV-1046-BEN-20261218/{lab}/vm"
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


def screen_size():
    ppm = f"{vm}/.size.ppm"
    call({"execute": "screendump", "arguments": {"filename": ppm}})
    with open(ppm, "rb") as p:
        p.readline()
        w, h = map(int, p.readline().split())
    os.unlink(ppm)
    return w, h


call({"execute": "qmp_capabilities"})
if action == "shot":
    print(call({"execute": "screendump", "arguments": {"filename": os.path.abspath(args[0]), "format": "png"}}))
    print(args[0])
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