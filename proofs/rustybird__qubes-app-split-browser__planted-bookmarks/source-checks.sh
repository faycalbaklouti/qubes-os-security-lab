#!/bin/bash
# Source checks for the Split Browser proof folder, re-run on 16 December 2026.
set -u
cd "$(dirname "$0")"
rm -rf sb && git clone -q https://github.com/QubesOS-contrib/qubes-app-split-browser sb
echo "=== date"
date -u '+%Y-%m-%d %H:%M:%S UTC'
echo
echo "=== upstream heads (git ls-remote)"
echo "\$ git ls-remote https://github.com/rustybird/qubes-app-split-browser HEAD refs/heads/main"
git ls-remote https://github.com/rustybird/qubes-app-split-browser HEAD refs/heads/main
echo "\$ git ls-remote https://github.com/QubesOS-contrib/qubes-app-split-browser HEAD refs/heads/master"
git ls-remote https://github.com/QubesOS-contrib/qubes-app-split-browser HEAD refs/heads/master
echo
echo "=== tested commit"
echo "\$ git log -1 --format='%H %cs %s' 3bf9c08"
git -C sb log -1 --format='%H %cs %s' 3bf9c08
echo "\$ git rev-parse 3bf9c08^{tree}"
git -C sb rev-parse '3bf9c08^{tree}'
echo
echo "=== the three prototype commits applied to 3bf9c08"
git -C sb checkout -q -b proto 3bf9c08
echo "\$ git am patch/0001-*.patch patch/0002-*.patch patch/0003-*.patch"
git -C sb -c user.name=check -c user.email=check@invalid am -q "$PWD"/patch/0001-*.patch "$PWD"/patch/0002-*.patch "$PWD"/patch/0003-*.patch && echo "am_rc=0"
echo "\$ git rev-parse HEAD^{tree}"
git -C sb rev-parse 'HEAD^{tree}'
echo "\$ git diff --stat 3bf9c08 HEAD"
git -C sb diff --stat 3bf9c08 HEAD
echo "\$ git diff 3bf9c08 HEAD | cmp - patch/qubes-app-split-browser-combined.diff"
if git -C sb diff 3bf9c08 HEAD | cmp -s - patch/qubes-app-split-browser-combined.diff; then echo "same"; else echo "differs"; fi
echo
echo "=== SHA-256 of the files under test, 0.17.5 (3bf9c08) and with the patch"
for f in vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js vm/qubes-split-browser/usr/bin/split-browser vm/qubes-split-browser/usr/bin/split-browser-bookmark vm/qubes-split-browser/usr/bin/split-browser-login; do
  s=$(git -C sb show "3bf9c08:$f" | sha256sum | cut -d' ' -f1)
  p=$(git -C sb show "HEAD:$f" | sha256sum | cut -d' ' -f1)
  echo "$f"
  echo "  0.17.5  $s"
  echo "  patch   $p"
done
rm -rf sb
