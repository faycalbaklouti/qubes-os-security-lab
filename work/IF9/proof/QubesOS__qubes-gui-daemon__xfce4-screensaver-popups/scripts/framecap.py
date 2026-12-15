#!/usr/bin/python3
"""framecap.py <lab> <seconds> <outdir> <label>
Grab full-screen frames from the lab's VGA framebuffer over one QMP connection as fast as QEMU allows,
count bright magenta pixels (the VM test popup, #ff00ff) in each frame, and keep PNGs of frames that
show it (plus one sample frame every 50). Writes <outdir>/<label>-frames.tsv and a summary line."""
import json, os, socket, sys, time
from PIL import Image
lab, secs, outdir, label = sys.argv[1], float(sys.argv[2]), sys.argv[3], sys.argv[4]
metric = sys.argv[5] if len(sys.argv) > 5 else "magenta"  # or "nonblack": any pixel brighter than black (blank lock screen)
os.makedirs(outdir, exist_ok=True)
s = socket.socket(socket.AF_UNIX); s.connect(f"/srv/e2e/{lab}/vm/qmp.sock"); f = s.makefile("rwb")
def call(o):
    f.write(json.dumps(o).encode() + b"\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "event" not in r: return r
f.readline(); call({"execute": "qmp_capabilities"})
tmp = f"/dev/shm/framecap-{lab}-{os.getpid()}.ppm"
tsv = open(os.path.join(outdir, f"{label}-frames.tsv"), "w")
tsv.write("frame\tutc\tmagenta_pixels\n")
t0 = time.time(); n = hit = 0; maxpx = 0
while time.time() - t0 < secs:
    call({"execute": "screendump", "arguments": {"filename": tmp}})
    ts = time.time()
    im = Image.open(tmp).convert("RGB")
    # count magenta pixels on a 2x2 grid (4x faster, enough for a 480x160 popup)
    px = im.resize((im.width // 2, im.height // 2), Image.NEAREST).getdata()
    m = sum(1 for (r, g, b) in px if ((r > 200 and g < 80 and b > 200) if metric == "magenta" else (r + g + b > 60))) * 4
    tsv.write(f"{n}\t{time.strftime('%H:%M:%S', time.gmtime(ts))}.{int(ts*1000)%1000:03d}\t{m}\n")
    if m > 0:
        hit += 1; maxpx = max(maxpx, m)
        if hit <= 40: im.save(os.path.join(outdir, f"{label}-hit-{n:05d}.png"))
    elif n % 50 == 0:
        im.save(os.path.join(outdir, f"{label}-sample-{n:05d}.png"))
    n += 1
os.unlink(tmp)
dt = time.time() - t0
what = "the magenta VM popup" if metric == "magenta" else "non-black pixels"
line = f"{label}: {n} frames in {dt:.1f} s ({n/dt:.1f} fps), {hit} frames show {what} (max {maxpx} px)"
tsv.close(); print(line); open(os.path.join(outdir, f"{label}-summary.txt"), "w").write(line + "\n")