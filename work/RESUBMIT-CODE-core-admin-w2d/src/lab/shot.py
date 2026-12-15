# usage (on the KVM host): shot.py <name>
# Whole display of the private lab as a PNG, taken with QEMU's screendump.
import os
import subprocess
import sys
import time

from PIL import Image

name = sys.argv[1]
out = "/srv/e2e/w2d/shots"
os.makedirs(out, exist_ok=True)
ppm = os.path.join(out, name + ".ppm")
subprocess.run(
    ["python3", "/srv/e2e/scripts/qmp.py", "w2d", "screendump", ppm], check=True
)
time.sleep(1)
image = Image.open(ppm)
image.save(os.path.join(out, name + ".png"))
os.remove(ppm)
print(name + ".png", image.size, len(set(image.resize((64, 40)).getdata())), "colours in a 64x40 sample")
