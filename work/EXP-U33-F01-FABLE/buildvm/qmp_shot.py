#!/usr/bin/env python3
import json, os, socket, subprocess, sys, time

sock_path, out_png = sys.argv[1], sys.argv[2]
ppm = out_png + ".ppm"
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(20)
s.connect(sock_path)
f = s.makefile("rw")

def cmd(name, **args):
    msg = {"execute": name}
    if args:
        msg["arguments"] = args
    f.write(json.dumps(msg) + "\n")
    f.flush()
    while True:
        line = f.readline()
        if not line:
            raise SystemExit("qmp closed")
        reply = json.loads(line)
        if "return" in reply or "error" in reply:
            return reply

json.loads(f.readline())
cmd("qmp_capabilities")
print("status", cmd("query-status").get("return"))
print("screendump", cmd("screendump", filename=ppm))
for _ in range(50):
    if os.path.exists(ppm) and os.path.getsize(ppm) > 0:
        break
    time.sleep(0.1)
try:
    from PIL import Image
    im = Image.open(ppm)
    im.save(out_png)
    print("png", im.size, os.path.getsize(out_png))
except ImportError:
    rc = subprocess.call(["convert", ppm, out_png])
    print("convert rc", rc, os.path.getsize(out_png) if os.path.exists(out_png) else None)
os.unlink(ppm)
