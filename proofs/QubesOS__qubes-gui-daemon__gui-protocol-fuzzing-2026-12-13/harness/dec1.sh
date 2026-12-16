#!/bin/bash
cd /fr
for f in amainfix-default-6-crash-01c9c78e3abe466dd69d912ae810926f2898aa37 ar43fix-verbose-7-crash-65c82faf2e133815882e3f0300c155182c79c3fa; do
  echo "########## $f ($(stat -c %s $f) bytes)"
  python3 /work/harness/u22_decode.py --agent $f | cut -c1-170 | head -70
done
