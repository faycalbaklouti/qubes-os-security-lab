#!/usr/bin/env python3
"""qmp.py screendump <png> | reset | keys <k1,k2,...> [interval] | holdkeys <seconds> <key> | status"""
import json, socket, sys, time, zlib, struct
SOCK = "/srv/qubes-lab/vm/qmp.sock"
def conn():
    s = socket.socket(socket.AF_UNIX); s.settimeout(10); s.connect(SOCK)
    f = s.makefile("rwb")
    f.readline(); cmd(f, "qmp_capabilities"); return s, f
def cmd(f, name, args=None):
    m = {"execute": name}
    if args: m["arguments"] = args
    f.write(json.dumps(m).encode() + b"\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r: return r
def key(f, k): return cmd(f, "send-key", {"keys": [{"type": "qcode", "data": x} for x in k.split("+")]})
def text2keys(t):
    m = {" ": "spc", "=": "equal", "-": "minus", ".": "dot", "_": "shift+minus", ",": "comma", "/": "slash"}
    return [m.get(c, c) for c in t]
def ppm2png(src, dst):
    d = open(src, "rb").read(); toks = []; i = 0
    while len(toks) < 4:
        while d[i:i+1] in b" \t\r\n": i += 1
        st = i
        while d[i:i+1] not in b" \t\r\n": i += 1
        toks.append(d[st:i])
    i += 1; w, h = int(toks[1]), int(toks[2]); rgb = d[i:i+w*h*3]
    raw = b"".join(b"\0" + rgb[y*w*3:(y+1)*w*3] for y in range(h))
    ck = lambda t, x: struct.pack(">I", len(x)) + t + x + struct.pack(">I", zlib.crc32(t + x) & 0xffffffff)
    open(dst, "wb").write(b"\x89PNG\r\n\x1a\n" + ck(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + ck(b"IDAT", zlib.compress(raw, 6)) + ck(b"IEND", b""))
s, f = conn(); a = sys.argv[1:]
if a[0] == "screendump":
    ppm = a[1] + ".ppm"; print(cmd(f, "screendump", {"filename": ppm})); ppm2png(ppm, a[1])
elif a[0] == "status": print(cmd(f, "query-status"))
elif a[0] == "reset": print(cmd(f, "system_reset"))
elif a[0] == "keys":
    iv = float(a[2]) if len(a) > 2 else 0.15
    for k in a[1].split(","): print(k, key(f, k)); time.sleep(iv)
elif a[0] == "type":
    for k in text2keys(a[1]): key(f, k); time.sleep(0.05)
    print("typed", a[1])
elif a[0] == "holdkeys":
    end = time.time() + float(a[1])
    while time.time() < end: key(f, a[2]); time.sleep(0.25)
    print("held", a[2])
s.close()
