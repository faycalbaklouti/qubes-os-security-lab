#!/usr/bin/env python3
"""qmp.py <tag> type <text> | key <qcode>[+<qcode>] ... | cmd '<json [cmd, args]>' : QMP helper for the i3 VMs"""
import json, socket, sys, time
tag, op, *args = sys.argv[1:]
s = socket.socket(socket.AF_UNIX)
s.connect(f"/srv/e2e/runs/i3/vm/{tag}/qmp.sock")
f = s.makefile("rw")


def rd():
    while True:
        m = json.loads(f.readline())
        if "event" not in m:
            return m


def cmd(c, a=None):
    f.write(json.dumps({"execute": c, **({"arguments": a} if a else {})}) + "\n")
    f.flush()
    return rd()


rd()
cmd("qmp_capabilities")
SH = {":": "semicolon", "_": "minus", "+": "equal", '"': "apostrophe", "?": "slash", "<": "comma",
      ">": "dot", "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7", "*": "8",
      "(": "9", ")": "0", "{": "bracket_left", "}": "bracket_right", "|": "backslash", "~": "grave_accent"}
PL = {" ": "spc", "=": "equal", "/": "slash", ".": "dot", ",": "comma", "-": "minus", ";": "semicolon",
      "'": "apostrophe", "\n": "ret", "[": "bracket_left", "]": "bracket_right", "\\": "backslash",
      "`": "grave_accent"}


def keys(ks):
    r = cmd("send-key", {"keys": [{"type": "qcode", "data": k} for k in ks], "hold-time": 120})
    time.sleep(0.35)
    return r


if op == "type":
    for ch in " ".join(args):
        if ch in SH:
            keys(["shift", SH[ch]])
        elif ch in PL:
            keys([PL[ch]])
        elif ch.isupper():
            keys(["shift", ch.lower()])
        else:
            keys([ch])
elif op == "key":
    for a in args:
        keys(a.split("+"))
        time.sleep(0.3)
elif op == "cmd":
    print(json.dumps(cmd(*json.loads(args[0]))))
