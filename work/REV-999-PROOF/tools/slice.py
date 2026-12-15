import sys
from PIL import Image
src, prefix, step = sys.argv[1], sys.argv[2], int(sys.argv[3])
im = Image.open(src); w, h = im.size
n = 0
for top in range(0, h, step):
    im.crop((0, top, w, min(h, top + step))).save(f"{prefix}-{n:02d}.png"); n += 1
print(src, w, h, n, "tiles")
