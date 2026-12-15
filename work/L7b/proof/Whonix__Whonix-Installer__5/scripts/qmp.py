#!/usr/bin/env python3
"""qmp.py <sock> <cmd> [...]: shot <out.png> | keys <k1> [k2...] (each a qcode, chords as a+b) |
type <text> | click <x> <y> [left|right] [double] | move <x> <y>. Logs every input event with a UTC timestamp
to $QMP_EVENTLOG (for drawing cursor/click/key overlays afterwards)."""
import json, os, socket, sys, time, datetime

def qmp(sock, cmd, args=None):
    s = socket.socket(socket.AF_UNIX); s.connect(sock); f = s.makefile('rw')
    json.loads(f.readline()); f.write(json.dumps({"execute": "qmp_capabilities"}) + "\n"); f.flush(); f.readline()
    m = {"execute": cmd}
    if args: m["arguments"] = args
    f.write(json.dumps(m) + "\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r:
            s.close(); return r

def log(ev):
    p = os.environ.get("QMP_EVENTLOG")
    if p:
        with open(p, "a") as f:
            f.write(json.dumps(dict(ev, t=datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%fZ"))) + "\n")

SHIFT = {c: True for c in '~!@#$%^&*()_+{}|:"<>?ABCDEFGHIJKLMNOPQRSTUVWXYZ'}
MAP = {' ': 'spc', '\n': 'ret', '-': 'minus', '=': 'equal', '[': 'bracket_left', ']': 'bracket_right',
       ';': 'semicolon', "'": 'apostrophe', '`': 'grave_accent', '\\': 'backslash', ',': 'comma', '.': 'dot',
       '/': 'slash', '~': 'grave_accent', '!': '1', '@': '2', '#': '3', '$': '4', '%': '5', '^': '6', '&': '7',
       '*': '8', '(': '9', ')': '0', '_': 'minus', '+': 'equal', '{': 'bracket_left', '}': 'bracket_right',
       '|': 'backslash', ':': 'semicolon', '"': 'apostrophe', '<': 'comma', '>': 'dot', '?': 'slash'}

def key(sock, combo):
    keys = [{"type": "qcode", "data": k} for k in combo.split('+')]
    qmp(sock, "send-key", {"keys": keys, "hold-time": 80}); log({"ev": "key", "key": combo})

def abs_ev(x, y, W=1024, H=768):
    return [{"type": "abs", "data": {"axis": "x", "value": int(x * 32767 / (W - 1))}},
            {"type": "abs", "data": {"axis": "y", "value": int(y * 32767 / (H - 1))}}]

def main():
    sock, cmd, a = sys.argv[1], sys.argv[2], sys.argv[3:]
    W, H = int(os.environ.get("QMP_W", 1024)), int(os.environ.get("QMP_H", 768))
    if cmd == "shot":
        r = qmp(sock, "screendump", {"filename": os.path.abspath(a[0]) + ".ppm"})
        from PIL import Image
        Image.open(os.path.abspath(a[0]) + ".ppm").save(a[0]); os.unlink(os.path.abspath(a[0]) + ".ppm")
        print(a[0], Image.open(a[0]).size)
    elif cmd == "keys":
        for k in a:
            key(sock, k); time.sleep(0.15)
    elif cmd == "type":
        text = " ".join(a)
        for c in text:
            k = MAP.get(c, c.lower())
            keys = ([{"type": "qcode", "data": "shift"}] if c in SHIFT else []) + [{"type": "qcode", "data": k}]
            qmp(sock, "send-key", {"keys": keys, "hold-time": 40}); time.sleep(0.04)
        log({"ev": "type", "text": text})
    elif cmd in ("click", "move"):
        x, y = int(a[0]), int(a[1])
        qmp(sock, "input-send-event", {"events": abs_ev(x, y, W, H)}); log({"ev": "move", "x": x, "y": y})
        if cmd == "click":
            btn = a[2] if len(a) > 2 else "left"
            n = 2 if "double" in a else 1
            time.sleep(0.2)
            for _ in range(n):
                qmp(sock, "input-send-event", {"events": [{"type": "btn", "data": {"down": True, "button": btn}}]})
                time.sleep(0.08)
                qmp(sock, "input-send-event", {"events": [{"type": "btn", "data": {"down": False, "button": btn}}]})
                time.sleep(0.1)
            log({"ev": "click", "x": x, "y": y, "button": btn, "count": n})
    elif cmd == "drag":
        x1, y1, x2, y2 = map(int, a[:4])
        qmp(sock, "input-send-event", {"events": abs_ev(x1, y1, W, H)}); time.sleep(0.2)
        qmp(sock, "input-send-event", {"events": [{"type": "btn", "data": {"down": True, "button": "left"}}]})
        for i in range(1, 11):
            time.sleep(0.05)
            qmp(sock, "input-send-event", {"events": abs_ev(x1 + (x2 - x1) * i // 10, y1 + (y2 - y1) * i // 10, W, H)})
        time.sleep(0.2)
        qmp(sock, "input-send-event", {"events": [{"type": "btn", "data": {"down": False, "button": "left"}}]})
        log({"ev": "drag", "x": x1, "y": y1, "x2": x2, "y2": y2, "button": "left"})
    else:
        print(qmp(sock, cmd, json.loads(a[0]) if a else None))

main()
