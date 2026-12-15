#!/usr/bin/env python3
"""Type text into a lab's keyboard through QMP, one key at a time, slowly.

usage: qtype.py <lab> '<text>' [gap-seconds]   tokens: {ret} {esc} {tab} {bksp} {down} {up} {ctrl-a}
Keys are released before the next one is pressed, so a slow guest does not
drop scancodes or see a key as held.
"""
import json
import re
import socket
import sys
import time

lab, text = sys.argv[1], sys.argv[2]
HOLD_MS = 60
GAP_S = float(sys.argv[3]) if len(sys.argv) > 3 else 0.5

PLAIN = {" ": "spc", "-": "minus", ".": "dot", "/": "slash", ",": "comma", "=": "equal", ";": "semicolon"}
SHIFT = {"_": "minus", "@": "2", ":": "semicolon", "(": "9", ")": "0", "+": "equal"}
TOKENS = {
    "ret": ["ret"], "esc": ["esc"], "tab": ["tab"], "bksp": ["backspace"],
    "down": ["down"], "up": ["up"], "ctrl-a": ["ctrl", "a"],
}


def keys_for(ch):
    if ch in PLAIN:
        return [PLAIN[ch]]
    if ch in SHIFT:
        return ["shift", SHIFT[ch]]
    if ch.isupper():
        return ["shift", ch.lower()]
    return [ch]


s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(10)
s.connect(f"/srv/e2e/{lab}/vm/qmp.sock")
f = s.makefile("rwb")
f.readline()


def call(obj):
    f.write(json.dumps(obj).encode() + b"\n")
    f.flush()
    while True:
        reply = json.loads(f.readline())
        if "event" not in reply:
            return reply


call({"execute": "qmp_capabilities"})
for part in re.findall(r"\{[a-z-]+\}|.", text):
    names = TOKENS[part[1:-1]] if part.startswith("{") and part.endswith("}") and len(part) > 2 else keys_for(part)
    call({
        "execute": "send-key",
        "arguments": {"keys": [{"type": "qcode", "data": n} for n in names], "hold-time": HOLD_MS},
    })
    time.sleep(GAP_S)
print("typed", len(text))
