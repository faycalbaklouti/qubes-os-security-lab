#!/usr/bin/env python3
import json, socket, sys, time
sock_path = sys.argv[1]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(20); s.connect(sock_path)
f = s.makefile("rw")
def cmd(name, **args):
    msg = {"execute": name}
    if args: msg["arguments"] = args
    f.write(json.dumps(msg) + "\n"); f.flush()
    while True:
        line = f.readline()
        if not line: raise SystemExit("qmp closed")
        r = json.loads(line)
        if "return" in r or "error" in r: return r
json.loads(f.readline()); cmd("qmp_capabilities")
CH = {" ": ["spc"], "\\": ["backslash"], ".": ["dot"], "-": ["minus"], "/": ["slash"], ":": ["shift", "semicolon"], ";": ["semicolon"],
      "=": ["equal"], ",": ["comma"], "'": ["apostrophe"], '"': ["shift", "apostrophe"], "_": ["shift", "minus"], "&": ["shift", "7"],
      "(": ["shift", "9"], ")": ["shift", "0"], "*": ["shift", "8"], "|": ["shift", "backslash"], ">": ["shift", "dot"], "<": ["shift", "comma"],
      "$": ["shift", "4"], "%": ["shift", "5"], "+": ["shift", "equal"], "!": ["shift", "1"], "@": ["shift", "2"], "#": ["shift", "3"],
      "{": ["shift", "bracket_left"], "}": ["shift", "bracket_right"], "[": ["bracket_left"], "]": ["bracket_right"], "?": ["shift", "slash"], "~": ["shift", "grave_accent"], "`": ["grave_accent"], "^": ["shift", "6"]}
def chord(keys, hold=120):
    r = cmd("send-key", keys=[{"type": "qcode", "data": k} for k in keys], **{"hold-time": hold})
    if "error" in r: print("ERR", keys, r)
    time.sleep(hold / 1000.0 + 0.06)
args = sys.argv[2:]
if args and args[0] == "--type":
    for c in args[1]:
        if c in CH: chord(CH[c], 60)
        elif c.isupper(): chord(["shift", c.lower()], 60)
        else: chord([c], 60)
else:
    for a in args:
        chord(a.split("+"))
print("sent")
