import sys
from pathlib import Path

from PIL import Image

L = Path("/srv/lanes/DOCS-PROOFS-10-A2")
shot, height, cols, scale, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), float(sys.argv[4]), sys.argv[5]
names = sys.argv[6:]
tiles = []
for n in names:
    img = Image.open(L / "render-full" / "after" / n / f"{shot}.png")
    img = img.crop((0, 0, img.width, min(img.height, height)))
    tiles.append(img.resize((int(img.width * scale), int(img.height * scale))))
w = max(t.width for t in tiles)
h = max(t.height for t in tiles)
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * w, rows * h), "white")
for i, t in enumerate(tiles):
    sheet.paste(t, ((i % cols) * w, (i // cols) * h))
sheet.save(L / "views" / out)
print(out, sheet.size)
