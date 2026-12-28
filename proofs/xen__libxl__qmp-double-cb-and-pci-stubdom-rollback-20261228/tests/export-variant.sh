#!/bin/sh
# export-variant.sh <git-repo> <rev> <outdir>: libxl sources of <rev> into <outdir>
set -eu
REPO=$1; REV=$2; OUT=$3
rm -rf "$OUT"; mkdir -p "$OUT"
git -C "$REPO" archive "$REV" tools/libs/light | tar -x -C "$OUT"
echo "export-variant: $REV -> $OUT"
