"""Draw cursor, click and key overlays on the recorded root-window frames.

Positions and times come only from the run's own log (run2-full-run.log):
"click at window+(X,Y) <what>" lines (xdotool mousemove --window <id> X Y click 1)
and "key <keys>" lines, with the window position from the "window ... open" line.
"""
import datetime as dt
import os
import re

from PIL import Image, ImageDraw, ImageFont

FRAMES = "/srv/qubes-lab/runs/completion-20261212/K3-e2e-qmanager/video/k3frames"
LOG = "/srv/qubes-lab/runs/completion-20261212/K3-e2e-qmanager/proof/QubesOS__qubes-manager__fw-apply-ok/raw/run2-full-run.log"
OUT = "/srv/qubes-lab/runs/completion-20261212/CL-qi/v11395/out"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
DAY = dt.datetime(2026, 12, 12, tzinfo=dt.timezone.utc).timestamp()
WAIT = (DAY + 11 * 3600 + 7 * 60 + 50, DAY + 11 * 3600 + 9 * 60 + 1)
RING_S = 1.2      # how long a click ring stays
CAPTION_S = 1.6   # how long a click/key caption stays

os.makedirs(OUT, exist_ok=True)


def logtime(hms):
    h, m, s = map(int, hms.split(":"))
    return DAY + h * 3600 + m * 60 + s


# ---- events from the log
win_x = win_y = None
events = []  # (time, kind, x, y, label)
for line in open(LOG, encoding="utf-8"):
    m = re.match(r"(\d\d:\d\d:\d\d) window \d+ open: .* Position: (\d+),(\d+)", line)
    if m:
        win_x, win_y = int(m.group(2)), int(m.group(3))
        continue
    m = re.match(r"(\d\d:\d\d:\d\d) click at window\+\((\d+),(\d+)\) (.*)", line)
    if m:
        x, y = win_x + int(m.group(2)), win_y + int(m.group(3))
        what = m.group(4).strip()
        label = {
            "tick 'Allow full access for'": "left click: Allow full access for",
            "click into the minutes box": "left click: minutes box",
        }.get(what, "left click: " + what)
        events.append((logtime(m.group(1)), "click", x, y, label))
        continue
    m = re.match(r"(\d\d:\d\d:\d\d) key (.*)", line)
    if m:
        keys = m.group(2).strip()
        label = "key: Ctrl+A" if keys == "ctrl+a" else f"typed: {keys}"
        events.append((logtime(m.group(1)), "key", None, None, label))
print("events:")
for e in events:
    print("  ", dt.datetime.fromtimestamp(e[0], dt.timezone.utc).strftime("%H:%M:%S"), e[1:])

font = ImageFont.truetype(FONT, 22)
small = ImageFont.truetype(FONT, 15)
big = ImageFont.truetype(FONT, 40)

ARROW = [(0, 0), (0, 21), (5, 16), (9, 25), (13, 23), (9, 15), (16, 15)]


def draw_cursor(d, x, y):
    pts = [(x + px, y + py) for px, py in ARROW]
    d.polygon(pts, fill=(255, 255, 255), outline=(0, 0, 0))
    d.line(pts + [pts[0]], fill=(0, 0, 0), width=2)


def caption(d, text, w, h):
    tw = d.textlength(text, font=font)
    x0, y0 = (w - tw) / 2 - 14, h - 48
    d.rounded_rectangle([x0, y0, x0 + tw + 28, y0 + 38], 8, fill=(0, 0, 0, 200))
    d.text((x0 + 14, y0 + 5), text, font=font, fill=(255, 255, 0))


def corner(d, text, w, h=768):
    tw = d.textlength(text, font=small)
    d.rounded_rectangle([6, h - 34, tw + 22, h - 8], 6, fill=(0, 0, 0, 190))
    d.text((14, h - 31), text, font=small, fill=(255, 255, 255))


names = sorted(f for f in os.listdir(FRAMES) if f.endswith(".png"))
times = [float(n[:-4]) for n in names]
first_move = min(e[0] for e in events if e[1] == "click")
for n, t in zip(names, times):
    base = Image.open(os.path.join(FRAMES, n)).convert("RGBA")
    over = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    w, h = base.size
    # rings for recent clicks
    for et, kind, x, y, label in events:
        if kind == "click" and et <= t < et + RING_S:
            for r, col in ((24, (255, 40, 40, 255)), (27, (255, 255, 255, 200))):
                d.ellipse([x - r, y - r, x + r, y + r], outline=col, width=4 if r == 24 else 2)
            d.text((x + 26, y - 30), "L", font=small, fill=(255, 40, 40, 255))
    # caption: latest event still showing
    cur = [e for e in events if e[0] <= t < e[0] + CAPTION_S]
    if cur:
        caption(d, cur[-1][4], w, h)
    if WAIT[0] <= t < WAIT[1]:
        corner(d, "75 s wait, 10x speed", w)
    if t < first_move:
        corner(d, "pointer not moved by the test yet (position not logged)", w)
    # cursor at the last logged pointer position
    moves = [e for e in events if e[1] == "click" and e[0] <= t]
    if moves:
        draw_cursor(d, moves[-1][2], moves[-1][3])
    Image.alpha_composite(base, over).convert("RGB").save(os.path.join(OUT, n))

# title card for the sped-up wait
card = Image.new("RGB", (1024, 768), (30, 34, 40))
d = ImageDraw.Draw(card)
for txt, f, y in (("75 s wait, 10x speed", big, 330),
                  ("Qube Settings stays open; the 1 min full access ends at about 11:08:43 UTC",
                   small, 395)):
    tw = d.textlength(txt, font=f)
    d.text(((1024 - tw) / 2, y), txt, font=f, fill=(255, 255, 255))
card.save(os.path.join(OUT, "card-wait.png"))

# concat lists: real time, wait 10x faster, title card before the wait
full = []
card_done = False
for i, (n, t) in enumerate(zip(names, times)):
    dur = (times[i + 1] - t) if i + 1 < len(times) else 1.0
    if WAIT[0] <= t < WAIT[1]:
        if not card_done:
            full.append(("card-wait.png", 2.0))
            card_done = True
        dur /= 10
    full.append((n, dur))
with open(os.path.join(OUT, "full.txt"), "w") as fh:
    for n, dur in full:
        fh.write(f"file '{n}'\nduration {dur:.3f}\n")
    fh.write(f"file '{full[-1][0]}'\n")

segs = [(logtime("11:07:35"), logtime("11:07:50")),
        (logtime("11:09:01"), logtime("11:09:09")),
        (logtime("11:09:13"), logtime("11:09:20"))]
gif = []
for a, b in segs:
    idx = [i for i, t in enumerate(times) if a <= t < b]
    for j, i in enumerate(idx):
        dur = (times[i + 1] - times[i]) if j + 1 < len(idx) else 1.5
        gif.append((names[i], dur))
with open(os.path.join(OUT, "gif.txt"), "w") as fh:
    for n, dur in gif:
        fh.write(f"file '{n}'\nduration {dur:.3f}\n")
    fh.write(f"file '{gif[-1][0]}'\n")
print("frames", len(names), "video entries", len(full), "gif entries", len(gif))
print("video length", round(sum(d for _, d in full), 1))
