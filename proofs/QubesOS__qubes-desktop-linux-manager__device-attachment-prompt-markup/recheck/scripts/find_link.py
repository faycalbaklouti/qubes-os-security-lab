#!/usr/bin/env python3
import sys
from PIL import Image

img_path = sys.argv[1]
wx, wy, ww, wh = map(int, sys.argv[2:6])
im = Image.open(img_path).convert("RGB")

x0 = max(0, wx + int(ww * 0.15))
x1 = min(im.width, wx + int(ww * 0.95))
y0 = max(0, wy + int(wh * 0.35))
y1 = min(im.height, wy + int(wh * 0.80))

red_pts = []
blue_pts = []
for y in range(y0, y1):
    for x in range(x0, x1):
        r, g, b = im.getpixel((x, y))
        if r > 170 and g < 80 and b < 80:
            red_pts.append((x, y))
        if b > 140 and b - r > 55 and b - g > 25:
            blue_pts.append((x, y))

print(f"RED_PIXELS={len(red_pts)}", end=" ")
if red_pts:
    ry_min = min(p[1] for p in red_pts); ry_max = max(p[1] for p in red_pts)
    print(f"RED_Y_RANGE={ry_min}..{ry_max}", end=" ")
print(f"BLUE_PIXELS={len(blue_pts)}", end=" ")

cand = []
if red_pts:
    ry_max = max(p[1] for p in red_pts)
    cand = [p for p in blue_pts if ry_max <= p[1] <= ry_max + 35]
if not cand:
    cand = [p for p in blue_pts if p[1] < wy + int(wh * 0.65)]

if cand:
    cx = sum(p[0] for p in cand) // len(cand)
    cy = sum(p[1] for p in cand) // len(cand)
    print(f"LINK_CAND_PIXELS={len(cand)} CLICK_X={cx} CLICK_Y={cy}")
else:
    print("LINK_CAND_PIXELS=0 CLICK_X=-1 CLICK_Y=-1")
