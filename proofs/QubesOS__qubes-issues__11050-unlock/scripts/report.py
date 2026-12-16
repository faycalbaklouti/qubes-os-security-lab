#!/usr/bin/env python3
"""QubesOS/qubes-issues#11050 unlock test: per-run and per-scenario tables from logs/results.jsonl, and a labelled contact sheet of screens/.

usage: report.py <proof dir>
"""
import collections
import json
import os
import sys

from PIL import Image, ImageDraw

PROOF = sys.argv[1]
SCENARIOS = {
    "a": "Lock Screen, then unlock",
    "q": "Lock Screen, unlock within about 4 s",
    "b": "Lock Screen, suspend, resume, unlock",
    "c": "Suspend from the unlocked desktop, resume, unlock",
    "d": "Switch User, log in at the greeter",
    "s": "Switch User, log in within about 4 s",
    "p": "Lock Screen, display power state logged (probe, not counted)",
}
CONFIGS = {"stock": "running (stock session)", "noxss": "stopped"}
INVALID = {
    "stock-b2": "left out: the user menu stayed open and held the X grab, so the lock waited until the menu closed (#3898)",
    "stock-d2": "left out: the click closed the menu left open by stock-b2, and the delayed lock appeared instead of Switch User",
}
IDLE_NOTE = "session was not on the desktop at the start (idle lock)"

runs = [json.loads(line) for line in open(os.path.join(PROOF, "logs/results.jsonl"))]

print("| Run | xss-lock | Scenario | Passphrase prompts | Back on the desktop | Note |")
print("|---|---|---|---|---|---|")
for r in runs:
    note = INVALID.get(r["run"], r["note"])
    if note.startswith(IDLE_NOTE):
        note = "started on the idle lock screen, which the driver unlocked first"
    print(f"| {r['run']} | {CONFIGS[r['config']]} | {SCENARIOS[r['scenario']]} | {r['count']} ({', '.join(r['prompts'])}) "
          f"| {'yes' if r['desktop_back'] else 'no'} | {note} |")

print()
print("| Scenario | xss-lock | Valid runs | Prompts in each valid run |")
print("|---|---|---|---|")
groups = collections.OrderedDict()
for r in runs:
    if r["run"] not in INVALID and r["scenario"] != "p":
        groups.setdefault((r["scenario"], r["config"]), []).append(r)
for (sc, cfg), rs in sorted(groups.items(), key=lambda kv: ("aqbcds".index(kv[0][0]), kv[0][1] != "stock")):
    where = sorted({p for r in rs for p in r["prompts"]})
    print(f"| {SCENARIOS[sc]} | {CONFIGS[cfg]} | {len(rs)} | {', '.join(str(r['count']) for r in rs)} ({', '.join(where)}) |")

shots = sorted(f for f in os.listdir(os.path.join(PROOF, "screens")) if f.endswith(".png"))
tw, th, cols = 320, 200, 6
sheet = Image.new("RGB", (cols * tw, ((len(shots) + cols - 1) // cols) * (th + 18)), "white")
draw = ImageDraw.Draw(sheet)
for i, name in enumerate(shots):
    im = Image.open(os.path.join(PROOF, "screens", name)).convert("RGB")
    lo, hi = im.convert("L").getextrema()
    im.thumbnail((tw, th))
    x, y = (i % cols) * tw, (i // cols) * (th + 18)
    sheet.paste(im, (x, y + 18))
    draw.text((x + 4, y + 3), f"{name[:-4]} ({lo}-{hi})", fill="black")
sheet.save(os.path.join(os.path.dirname(PROOF.rstrip("/")), "contact-sheet.png"))
print(f"\ncontact sheet: {len(shots)} screenshots", file=sys.stderr)
