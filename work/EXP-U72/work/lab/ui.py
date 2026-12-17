#!/usr/bin/env python3
import json
import socket
import sys
import time

VM = "/srv/e2e/EXP-U72/vm"
NAMES = {"\n": "ret", " ": "spc", "-": "minus", ".": "dot", "/": "slash", "_": "shift+minus",
         ":": "shift+semicolon", ";": "semicolon", "=": "equal", "+": "shift+equal", ",": "comma",
         "'": "apostrophe", '"': "shift+apostrophe", "|": "shift+backslash", "\\": "backslash",
         ">": "shift+dot", "<": "shift+comma", "?": "shift+slash", "[": "bracket_left",
         "]": "bracket_right", "{": "shift+bracket_left", "}": "shift+bracket_right",
         "`": "grave_accent", "~": "shift+grave_accent", "!": "shift+1", "@": "shift+2",
         "#": "shift+3", "$": "shift+4", "%": "shift+5", "^": "shift+6", "&": "shift+7",
         "*": "shift+8", "(": "shift+9", ")": "shift+0"}


class Qmp:
    def __init__(self):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(30)
        self.sock.connect(f"{VM}/qmp.sock")
        self.f = self.sock.makefile("rwb")
        self.f.readline()
        self.call({"execute": "qmp_capabilities"})

    def call(self, obj):
        self.f.write(json.dumps(obj).encode() + b"\n")
        self.f.flush()
        while True:
            reply = json.loads(self.f.readline())
            if "event" not in reply:
                return reply

    def keys(self, combo):
        return self.call({"execute": "send-key",
                          "arguments": {"keys": [{"type": "qcode", "data": k} for k in combo.split("+")]}})


def screen_size(q):
    tmp = f"{VM}/.size.ppm"
    q.call({"execute": "screendump", "arguments": {"filename": tmp}})
    with open(tmp, "rb") as p:
        p.readline()
        line = p.readline()
        while line.startswith(b"#"):
            line = p.readline()
        w, h = map(int, line.split())
    return w, h


def main():
    action, args = sys.argv[1], sys.argv[2:]
    q = Qmp()
    if action == "shot":
        print(q.call({"execute": "screendump", "arguments": {"filename": args[0], "format": "png"}}))
    elif action == "click":
        w, h = screen_size(q)
        x, y = int(args[0]), int(args[1])
        ax, ay = x * 32767 // (w - 1), y * 32767 // (h - 1)
        q.call({"execute": "input-send-event", "arguments": {"events": [
            {"type": "abs", "data": {"axis": "x", "value": ax}},
            {"type": "abs", "data": {"axis": "y", "value": ay}}]}})
        time.sleep(0.3)
        for down in (True, False):
            q.call({"execute": "input-send-event", "arguments": {"events": [
                {"type": "btn", "data": {"down": down, "button": "left"}}]}})
            time.sleep(0.15)
        print(f"clicked {x},{y} on {w}x{h}")
    elif action == "key":
        for combo in args:
            print(q.keys(combo))
            time.sleep(0.2)
    elif action == "type":
        for ch in args[0].encode().decode("unicode_escape"):
            combo = NAMES.get(ch, "shift+" + ch.lower() if ch.isupper() else ch)
            q.keys(combo)
            time.sleep(0.06)
        print("typed")
    else:
        sys.exit(f"unknown action {action}")


if __name__ == "__main__":
    main()
