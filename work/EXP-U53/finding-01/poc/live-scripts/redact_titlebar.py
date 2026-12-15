#!/usr/bin/env python3
import sys
from collections import Counter

from PIL import Image


def title_bands(im, x0=300, x1=980, step=4):
    px = im.load()
    _, h = im.size
    samples = len(range(x0, x1, step))
    rows = {}
    for y in range(h):
        colour, count = Counter(px[x, y][:3] for x in range(x0, x1, step)).most_common(1)[0]
        r, g, b = colour
        if count >= 0.4 * samples and r > 140 and b > 150 and g < r and g < b:
            rows[y] = colour
    bands = []
    for y in sorted(rows):
        if bands and y == bands[-1][-1] + 1:
            bands[-1].append(y)
        else:
            bands.append([y])
    top_colour = (197, 156, 203)
    return [[(y, rows[y]) for y in band] for band in bands
            if 12 <= len(band) <= 30 and all(abs(a - b) <= 12 for a, b in zip(rows[band[0]], top_colour))]


def redact(path_in, path_out):
    im = Image.open(path_in).convert("RGB")
    px = im.load()
    w, _ = im.size
    done = []
    for band in title_bands(im):
        ys = [y for y, _ in band]
        dark_cols = [x for x in range(w // 4, 3 * w // 4) if any(sum(px[x, y]) < 200 for y in ys)]
        if not dark_cols:
            continue
        start = end = dark_cols[0]
        for x in dark_cols[1:]:
            if x - end > 3:
                break
            end = x
        for y, colour in band:
            for x in range(start - 2, end + 3):
                px[x, y] = colour
        done.append((ys[0], ys[-1], start, end))
    im.save(path_out)
    return done


if __name__ == "__main__":
    for src, dst in zip(sys.argv[1::2], sys.argv[2::2]):
        print(src, "->", dst, redact(src, dst))
