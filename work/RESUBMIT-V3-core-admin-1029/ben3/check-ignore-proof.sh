#!/bin/bash
# usage: check-ignore-proof.sh <proof folder on the lab host>   (prints every file the tracker would ignore)
set -u
DIR=$1
NAME=$(basename "$DIR")
cd "$DIR" || exit 1
find . -type f | sort > /tmp/check-ignore-$$.txt
echo "files: $(wc -l < /tmp/check-ignore-$$.txt)"
cd /srv/qubes-lab/tracker || exit 1
while read -r f; do
  git check-ignore -v "proofs/$NAME/${f#./}"
done < /tmp/check-ignore-$$.txt
rm -f /tmp/check-ignore-$$.txt
echo CHECK-IGNORE-DONE
du -sh "$DIR"
