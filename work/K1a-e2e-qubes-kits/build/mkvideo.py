#!/usr/bin/python3
# usage: mkvideo.py <proof dir> <name> [segment:start_title_regex:end_title_regex ...]
# Builds WebM/VP9 videos (real time, 4 fps) from the root-window frames in <dir>/frames,
# drawing what the capture omits: the mouse cursor at the logged pointer
# position (frames/pointer.log), the scripted input from events.log as
# captions ("keys: Return", "typed: ..."), and the current step as a title
# bar. One WebM per segment, cut between two title events.
import os, re, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
D, NAME = sys.argv[1], sys.argv[2]
F = os.path.abspath(os.path.join(D, "frames")); OV = "/tmp/ov"; os.makedirs(OV, exist_ok=True)
ptr = {}
for line in open(os.path.join(F, "pointer.log")):
    f, t, x, y = line.split()
    ptr[f] = (float(t), None if x == "-" else int(x), None if y == "-" else int(y))
ev = [(float(l.split(" ", 1)[0]), l.split(" ", 1)[1].strip()) for l in open(os.path.join(D, "events.log")) if l.strip()]
# the run started these commands from a script; say so instead of implying a key press
ev = [(t, e.replace("command (keyboard shortcut): ", "scripted, what the keyboard shortcut runs: ").replace("command (Print shortcut): ", "scripted, what the Print shortcut runs: ").replace("command (as Ctrl+Print would run it): ", "scripted, as Ctrl+Print would run it: ")) for t, e in ev]
font = ImageFont.truetype("/usr/share/fonts/dejavu-sans-fonts/DejaVuSans.ttf", 17)
fontb = ImageFont.truetype("/usr/share/fonts/dejavu-sans-fonts/DejaVuSans-Bold.ttf", 17)
ARROW = [(0, 0), (0, 21), (5, 16), (9, 25), (12, 24), (8, 15), (15, 15)]
frames = sorted(ptr, key=lambda f: ptr[f][0])
out = []
for f in frames:
    t, x, y = ptr[f]
    im = Image.open(os.path.join(F, f + ".png")).convert("RGB"); d = ImageDraw.Draw(im)
    if x is not None:
        pts = [(x + a, y + b) for a, b in ARROW]; d.polygon(pts, fill="white", outline="black")
    title = [e for (te, e) in ev if te <= t and e.startswith("title: ")]
    if title:
        s = title[-1][7:]; w = d.textlength(s, font=fontb)
        d.rectangle([0, 0, w + 16, 26], fill=(20, 20, 20)); d.text((8, 4), s, font=fontb, fill="yellow")
    recent = [e for (te, e) in ev if t - 3.0 <= te <= t and not e.startswith("title: ")]
    yy = im.height - 34 * len(recent) - 8
    for e in recent:
        w = d.textlength(e, font=font); d.rectangle([8, yy, w + 24, yy + 28], fill=(0, 0, 0)); d.text((16, yy + 4), e, font=font, fill="white"); yy += 34
    note = "scripted run: no mouse clicks; cursor drawn from the logged pointer position"
    w = d.textlength(note, font=font); d.text((im.width - w - 8, im.height - 24), note, font=font, fill=(255, 255, 160), stroke_width=2, stroke_fill="black")
    p = os.path.join(OV, f + ".png"); im.save(p); out.append((t, p))
def concat(sel, path):
    with open(path, "w") as c:
        for i, (t, p) in enumerate(sel):
            nxt = sel[i + 1][0] if i + 1 < len(sel) else t + 0.5
            c.write(f"file '{p}'\nduration {max(0.05, nxt - t):.3f}\n")
        c.write(f"file '{sel[-1][1]}'\n")
def ff(*a): subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *a], check=True)
print(f"{NAME}: {len(out)} frames, {out[-1][0]-out[0][0]:.0f} s real time, {len(ev)} events")
for spec in sys.argv[3:]:
    seg, a, b = spec.split("|")
    ta = [te for te, e in ev if e.startswith("title: ") and re.search(a, e)][0]
    tb = [te for te, e in ev if e.startswith("title: ") and te > ta and re.search(b, e)]
    tb = tb[0] if tb else out[-1][0]
    sel = [x for x in out if ta - 0.5 <= x[0] <= tb]
    concat(sel, "/tmp/seg.txt")
    # real-time pacing from the frame timestamps, resampled to a constant 4 fps
    ff("-f", "concat", "-safe", "0", "-i", "/tmp/seg.txt", "-vf", "fps=4,scale=trunc(iw/2)*2:trunc(ih/2)*2", "-c:v", "libvpx-vp9", "-crf", "32", "-b:v", "0", "-row-mt", "1", "-pix_fmt", "yuv420p", "-an", "-cues_to_front", "1", f"{D}/{seg}.webm")
    print(f"{seg}.webm: {len(sel)} frames, {sel[-1][0]-sel[0][0]:.1f} s, {os.path.getsize(f'{D}/{seg}.webm')/1e6:.2f} MB")
