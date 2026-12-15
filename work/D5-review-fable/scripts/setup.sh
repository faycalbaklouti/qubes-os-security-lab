#!/bin/bash
# Builds the trees of lane D5 from the inputs of the other lanes (read-only there).
set -eu
R=/srv/qubes-lab/runs/completion-20261212
W=$R/D5-review-fable
cd "$W"
mkdir -p logs
cp -r "$R/D3-review-carbon/og-fixed" og-d3-full
find og-d3-full -name __pycache__ -type d -prune -exec rm -r {} +
for t in og-pr16 og-simple og-d3-nit; do
  mkdir -p $t/usr/lib $t/usr/share/doc/onion-grater-merger
  cp -r og-d3-full/usr/share/doc/onion-grater-merger/examples $t/usr/share/doc/onion-grater-merger/
done
git -C "$R/D3-review-carbon/og-fixed" show 9a658c5451b4:usr/lib/onion-grater > og-pr16/usr/lib/onion-grater
python3 scripts/mk_simple.py
sed "s/timeout=5.0,/timeout=1.0,/" og-d3-full/usr/lib/onion-grater > og-d3-nit/usr/lib/onion-grater
chmod +x og-pr16/usr/lib/onion-grater og-simple/usr/lib/onion-grater og-d3-nit/usr/lib/onion-grater
python3 -m py_compile og-simple/usr/lib/onion-grater og-d3-nit/usr/lib/onion-grater
find og-simple og-d3-nit -name __pycache__ -type d -prune -exec rm -r {} +
mkdir -p x/a/usr/lib && cp og-pr16/usr/lib/onion-grater x/a/usr/lib/
(cd x/a && patch -s -p1 < "$R/D3-review-carbon/corrected-d3.diff")
cmp x/a/usr/lib/onion-grater og-d3-full/usr/lib/onion-grater && echo "corrected-d3.diff on PR head == og-fixed tree"
rm -r "$W/x"
diff -u --label a/usr/lib/onion-grater --label b/usr/lib/onion-grater og-pr16/usr/lib/onion-grater og-simple/usr/lib/onion-grater > simple-alternative.diff || true
diff -u --label a/usr/lib/onion-grater --label b/usr/lib/onion-grater og-d3-full/usr/lib/onion-grater og-d3-nit/usr/lib/onion-grater > nit-hold-timeout.diff || true
sha256sum og-*/usr/lib/onion-grater "$R/D3-review-carbon/corrected-d3.diff" simple-alternative.diff nit-hold-timeout.diff > logs/sha256.txt
cat logs/sha256.txt
