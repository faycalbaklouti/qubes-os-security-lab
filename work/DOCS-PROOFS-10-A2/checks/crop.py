import sys
from pathlib import Path

from PIL import Image

L = Path("/srv/lanes/DOCS-PROOFS-10-A2")
out = L / "views"
out.mkdir(exist_ok=True)
phase, shot, top, height = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
for name in sys.argv[5:]:
    src = L / "render-full" / phase / name / f"{shot}.png"
    img = Image.open(src)
    box = (0, top, img.width, min(img.height, top + height))
    dest = out / f"{name}--{phase}-{shot}-{top}.png"
    img.crop(box).save(dest)
    print(dest, img.size)
