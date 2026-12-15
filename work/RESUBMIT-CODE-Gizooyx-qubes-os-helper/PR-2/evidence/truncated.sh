#!/bin/bash
set -u
D=$(mktemp -d "/srv/lanes/RESUBMIT-CODE-Gizooyx-qubes-os-helper/work/exp/trunc-XXXXXX")
mkdir -p "$D/src/payload" "$D/outside"
ln -s ../../outside "$D/src/payload/l"
head -c 3000000 /dev/urandom > "$D/src/payload/big"
tar czf "$D/full.tgz" -C "$D/src" --no-recursion payload payload/l payload/big; tar tvzf "$D/full.tgz" | cut -c1-60
SZ=$(stat -c %s "$D/full.tgz"); head -c $((SZ / 2)) "$D/full.tgz" > "$D/trunc.tgz"
for i in 1 2 3; do
  rm -rf "$D/dest"
  bash -c 'set -euo pipefail
  TMP="$1"; DEST="$2"
  if tar tvzf "$TMP" | cut -c1 | grep -q "^l"; then echo REFUSED >&2; exit 1; fi
  mkdir -p "$DEST"
  tar xzf "$TMP" -C "$DEST"' _ "$D/trunc.tgz" "$D/dest" 2>"$D/err"; rc=$?
  echo "stock run $i: rc=$rc link=$( [ -L "$D/dest/payload/l" ] && echo symlink || ([ -e "$D/dest/payload/l" ] && echo placeholder || echo none)) err=$(tr '\n' '|' < "$D/err" | cut -c1-160)"
done
rm -rf "$D"
