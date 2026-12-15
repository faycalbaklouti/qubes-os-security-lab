#!/usr/bin/python3
"""Build a WebM (VP9) from one trial's whole-screen frames, with the pointer drawn from the logged
positions and a caption bar showing the logged input and prompt events.

usage: make_video.py TRIAL_DIR OUT.webm [START_S END_S]
"""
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
at = [json.loads(l) for l in open(os.path.join(d, "atspi.jsonl"))]
journal = open(os.path.join(d, "journal.txt")).read().splitlines()
marks = []
for a in at:
    if a.get("type") == "window:create" and a.get("name") == "Operation execution":
        marks.append((a["t"] - t0, "dom0 qrexec prompt created and focused"))
    if a.get("type") == "object:state-changed:sensitive" and a.get("name") == "OK" and a.get("d1") == 1:
        marks.append((a["t"] - t0, "prompt OK button enabled (1 s focus guard passed)"))
    if a.get("type") == "window:destroy":
        marks.append((a["t"] - t0, "prompt closed"))
for e in ev:
    if e["kind"] == "input-key":
        marks.append((e["t"] - t0, "user pressed: %s" % e["key"]))
    if e["kind"] == "input-click":
        marks.append((e["t"] - t0, "user clicked at %d,%d" % (e["x"], e["y"])))
for line in journal:
    if "qrexec:" in line and "e2e-exp-u50-att" in line:
        marks.append((None, line.split("qrexec: ", 1)[1]))
marks.sort(key=lambda m: (m[0] is None, m[0] or 0))
decision = [m[1] for m in marks if m[0] is None]
clicks = [(e["t"] - t0, e["x"], e["y"]) for e in ev if e["kind"] == "input-click"]

frames = []
for line in open(os.path.join(d, "frames.tsv")):
    n, t, px, py = line.split("\t")
    frames.append((int(n), float(t) - t0, int(px), int(py)))
frames = [f for f in frames if start_s <= f[1] <= end_s]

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
    recent = [m for m in marks if m[0] is not None and m[0] <= t][-2:]
    dr.text((10, h + 6), "t=%5.2fs" % t, font=FONT, fill=(200, 200, 200))
    msg = "  |  ".join(m[1] for m in recent)
    dr.text((100, h + 6), msg[:110], font=FONT, fill=(255, 230, 120))
    dr.text((10, h + 30), "real time, 8 frames/s", font=FONT, fill=(150, 150, 150))
    closed = [m[0] for m in marks if m[0] is not None and m[1] == "prompt closed"]
    if decision and closed and t >= closed[0]:
        dr.text((200, h + 30), "dom0 policy log: " + decision[0][:100], font=FONT, fill=(150, 220, 150))
    canvas.save(os.path.join(tmp, "%05d.png" % i))

subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "8", "-i", os.path.join(tmp, "%05d.png"),
                "-c:v", "libvpx-vp9", "-crf", "32", "-b:v", "0", "-row-mt", "1", "-pix_fmt", "yuv420p",
                "-an", "-cues_to_front", "1", out], check=True)
print(out, len(frames), "frames", os.path.getsize(out), "bytes")
