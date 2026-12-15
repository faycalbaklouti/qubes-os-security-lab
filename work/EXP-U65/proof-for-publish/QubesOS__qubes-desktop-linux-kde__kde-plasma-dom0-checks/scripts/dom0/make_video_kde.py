#!/usr/bin/python3
"""usage: make_video_kde.py TRIAL_DIR OUT.webm [START_S END_S]  (WebM VP9 from whole-screen frames; cursor, clicks and keys from the event log)"""
import datetime
import json
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

d, out = sys.argv[1], sys.argv[2]
start_s = float(sys.argv[3]) if len(sys.argv) > 3 else 0.0
end_s = float(sys.argv[4]) if len(sys.argv) > 4 else 1e9
FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 16)
BAR = 56

ev = [json.loads(l) for l in open(os.path.join(d, "events.jsonl"))]
t0 = ev[0]["t"]
marks = []
for e in ev:
    if e["kind"] == "prompt-mapped":
        st = e.get("net_wm_state") or []
        how = "KWin gave it the focus" if "_NET_WM_STATE_FOCUSED" in st else "KWin left the focus on the qube window (demands attention)"
        marks.append((e["t"] - t0, "dom0 prompt %d mapped, %s" % (e.get("n", 1), how)))
    elif e["kind"] == "input-key":
        marks.append((e["t"] - t0, "user pressed %s" % e["key"]))
    elif e["kind"] == "input-click":
        marks.append((e["t"] - t0, "user clicked at %d,%d" % (e["x"], e["y"])))
for line in open(os.path.join(d, "journal.txt")):
    if "qrexec:" in line and "untrusted" in line and "Filecopy" in line:
        ts = datetime.datetime.fromisoformat(line.split()[0]).timestamp()
        marks.append((ts - t0, "dom0: " + line.split("qrexec: ", 1)[1].strip()[:70]))
marks.sort()
clicks = [(e["t"] - t0, e["x"], e["y"]) for e in ev if e["kind"] == "input-click"]
frames = []
for line in open(os.path.join(d, "frames.tsv")):
    n, t, px, py = line.split("\t")
    frames.append((int(n), float(t) - t0, int(px), int(py)))
frames = [f for f in frames if start_s <= f[1] <= end_s]
fps = (len(frames) - 1) / (frames[-1][1] - frames[0][1])
tmp = tempfile.mkdtemp()
for i, (n, t, px, py) in enumerate(frames):
    im = Image.open(os.path.join(d, "frames", "f%05d.png" % n)).convert("RGB")
    w, h = im.size
    canvas = Image.new("RGB", (w, h + BAR), (24, 24, 24))
    canvas.paste(im, (0, 0))
    dr = ImageDraw.Draw(canvas)
    dr.polygon([(px, py), (px, py + 18), (px + 5, py + 14), (px + 9, py + 22), (px + 12, py + 20),
                (px + 8, py + 13), (px + 14, py + 13)], fill=(255, 255, 255), outline=(0, 0, 0))
    for ct, cx, cy in clicks:
        if 0 <= t - ct < 0.8:
            dr.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], outline=(255, 200, 0), width=3)
            dr.text((cx + 20, cy - 8), "click (button 1)", font=FONT, fill=(255, 200, 0))
    recent = [m for m in marks if m[0] <= t][-2:]
    dr.text((10, h + 6), "t=%5.2fs" % t, font=FONT, fill=(200, 200, 200))
    dr.text((100, h + 6), "  |  ".join(m[1] for m in recent)[:120], font=FONT, fill=(255, 230, 120))
    dr.text((10, h + 30), "real time, %.1f frames/s, KDE Plasma 6.4.4 (KWin X11) in dom0" % fps, font=FONT, fill=(150, 150, 150))
    canvas.save(os.path.join(tmp, "%05d.png" % i))
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "%.3f" % fps, "-i", os.path.join(tmp, "%05d.png"),
                "-c:v", "libvpx-vp9", "-crf", "32", "-b:v", "0", "-row-mt", "1", "-pix_fmt", "yuv420p",
                "-an", "-cues_to_front", "1", out], check=True)
print(out, len(frames), "frames", round(fps, 2), "fps", os.path.getsize(out), "bytes")
