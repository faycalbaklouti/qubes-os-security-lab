#!/bin/bash
set -u
cd "$(dirname "$0")"
rm -rf /tmp/fmt && mkdir /tmp/fmt
echo "GraphicsMagick 1.3.42; base = qubes.GetImageRGBA at b7b82087, fixed = qubes.GetImageRGBA at 00a6ad3f"
for f in png pcx jxl tga; do gm convert -size 4x4 xc:red "$f:/tmp/fmt/img.$f"; done
run() { echo "\$ $1"; bash -c "$1" 2>&1 | head -n 2 | cut -c1-110; }
for s in base fixed; do
  run "{ printf -- '-\n'; cat /tmp/fmt/img.png; } | ./qubes.GetImageRGBA.$s | head -n1"
done
for f in pcx jxl; do
  for s in base fixed; do
    run "{ printf -- '-\n'; cat /tmp/fmt/img.$f; } | ./qubes.GetImageRGBA.$s | head -n1"
  done
done
for s in base fixed; do
  run "echo /tmp/fmt/img.tga | ./qubes.GetImageRGBA.$s | head -n1"
done
rm -rf /tmp/fmt
