#!/usr/bin/env python3
# Wait until a screen region of a lab changes from its current look (QMP screendump), then print REGION_CHANGED.
# Usage: wait-region.py <lab> <x0> <y0> <x1> <y1> [interval_s] [timeout_s]
import json
import os
import socket
import sys
import time

lab = sys.argv[1]
x0, y0, x1, y1 = map(int, sys.argv[2:6])
interval = float(sys.argv[6]) if len(sys.argv) > 6 else 30
limit = float(sys.argv[7]) if len(sys.argv) > 7 else 7200
vm = f"/srv/e2e/REV-1046-BEN-20261218/{lab}/vm"
ppm = f"{vm}/.region.ppm"


def grab():
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(20)
    s.connect(f"{vm}/qmp.sock")
    f = s.makefile("rwb")
    f.readline()
    for cmd in ({"execute": "qmp_capabilities"}, {"execute": "screendump", "arguments": {"filename": ppm}}):
        f.write(json.dumps(cmd).encode() + b"\n")
        f.flush()
        while "event" in json.loads(f.readline()):
            pass
    s.close()
    with open(ppm, "rb") as p:
        data = p.read()
    os.unlink(ppm)
    parts = data.split(b"\n", 3)
    w, h = map(int, parts[1].split())
    px = parts[3]
    rows = [px[(y * w + x0) * 3:(y * w + x1) * 3] for y in range(y0, y1)]
    return b"".join(rows)


base = grab()
start = time.time()
print(f"watching {lab} region {x0},{y0}-{x1},{y1}", flush=True)
while time.time() - start < limit:
    time.sleep(interval)
    try:
        cur = grab()
    except Exception as e:
        print(f"grab failed: {e}", flush=True)
        continue
    diff = sum(1 for a, b in zip(cur[::3], base[::3]) if abs(a - b) > 40)
    if diff > 50:
        print(f"REGION_CHANGED after {int(time.time() - start)}s ({diff} pixels)", flush=True)
        sys.exit(0)
print("REGION_TIMEOUT", flush=True)
sys.exit(1)
