import os
import sys

from PIL import Image

L = "/srv/lanes/DOCS-PROOFS-06-A2"
SEG = 1100


def sheet(d, theme, tree, start):
    base = os.path.join(L, "render", tree, d)
    desk = Image.open(os.path.join(base, "desktop-%s.png" % theme)).convert("RGB")
    phone = Image.open(os.path.join(base, "phone-%s.png" % theme)).convert("RGB")
    dtop = desk.crop((0, 0, 1280, min(desk.height, SEG * 2))).resize((640, min(desk.height, SEG * 2) // 2))
    segs = [phone.crop((0, y, 390, min(phone.height, y + SEG))) for y in range(start, min(phone.height, start + 3 * SEG), SEG)]
    w = dtop.width + 12 + len(segs) * (390 + 12)
    out = Image.new("RGB", (w, SEG), (128, 128, 128))
    out.paste(dtop, (0, 0))
    x = dtop.width + 12
    for s in segs:
        out.paste(s, (x, 0))
        x += 390 + 12
    os.makedirs(os.path.join(L, "render", "sheets"), exist_ok=True)
    p = os.path.join(L, "render", "sheets", "%s-%s-%s-%d.png" % (tree, d, theme, start))
    out.save(p, optimize=True)
    print(p)


theme, tree, start = sys.argv[1], sys.argv[2], int(sys.argv[3])
for d in sys.argv[4:]:
    sheet(d, theme, tree, start)
