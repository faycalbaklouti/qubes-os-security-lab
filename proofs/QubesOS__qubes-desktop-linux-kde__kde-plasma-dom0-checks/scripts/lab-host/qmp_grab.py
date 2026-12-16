#!/usr/bin/env python3
"""usage: qmp_grab.py LAB OUTDIR SECONDS FPS  (whole-framebuffer PPM dumps over QMP, index in OUTDIR/frames.tsv)"""
import json, os, socket, sys, time
lab, out, secs, fps = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
os.makedirs(out, exist_ok=True)
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect("<lab-root>/%s/vm/qmp.sock" % lab)
f = s.makefile("rwb")
f.readline()
def call(obj):
    f.write(json.dumps(obj).encode() + b"\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "event" not in r:
            return r
call({"execute": "qmp_capabilities"})
idx = open(os.path.join(out, "frames.tsv"), "a")
t_end = time.time() + secs
n = 0
while time.time() < t_end:
    t = time.time()
    call({"execute": "screendump", "arguments": {"filename": os.path.join(out, "f%05d.ppm" % n)}})
    idx.write("%d\t%.4f\n" % (n, t)); idx.flush()
    n += 1
    time.sleep(max(0, 1.0 / fps - (time.time() - t)))
print("frames", n)
