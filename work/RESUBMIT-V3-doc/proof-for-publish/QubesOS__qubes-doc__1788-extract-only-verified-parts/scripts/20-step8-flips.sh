#!/bin/bash
set -u
W=$(cd "$(dirname "$0")/.." && pwd); cd $W
. scripts/lib.sh
kind=$1
mkdir -p trials
if [ $kind = c ]; then
  BK=$(ls c/qubes-2* | head -1); VM=$(tar -i -tf $BK | grep 'private.img.000.enc' | cut -d/ -f1)
  hdr "One bit flipped in the first of the two parts (private.img.000.enc): 16 runs on the compressed backup"
  series $BK $VM 000 gz ref-c first-c 16 0
  hdr "One bit flipped in the last part (private.img.001.enc): 8 runs on the compressed backup"
  series $BK $VM 001 gz ref-c last-c 8 200
else
  BK=$(ls n/qubes-2* | head -1); VM=$(tar -i -tf $BK | grep 'private.img.000.enc' | cut -d/ -f1)
  hdr "One bit flipped in the first of the two parts: 8 runs on the uncompressed backup (commands without gzip -d)"
  series $BK $VM 000 nogz ref-n first-n 8 100
  hdr "One bit flipped in the last part: 8 runs on the uncompressed backup (commands without gzip -d)"
  series $BK $VM 001 nogz ref-n last-n 8 300
fi
echo "$BK back to its original bytes: $(sha256sum $BK | grep -q -F -f - sums-before.txt && echo yes || echo NO)"
echo "[[FLIPS-$kind-END $(date -u +%FT%TZ)]]"
