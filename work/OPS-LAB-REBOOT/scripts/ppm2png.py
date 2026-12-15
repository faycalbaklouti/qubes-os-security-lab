#!/usr/bin/env python3
import sys

from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
Image.open(src).save(dst, optimize=True)
print("png", dst)
