#!/bin/sh
# usage: run_all.sh TREE OUTDIR
# Runs the three userspace ASan/UBSan harnesses on the kernel tree TREE (check out the unfixed
# or the fixed state first). Exit status is non-zero if any scenario fails.
HERE=$(cd "$(dirname "$0")" && pwd)
TREE=$1; OUT=$2
rc=0
for s in lmtt config vram; do
	sh "$HERE/run_$s.sh" "$TREE" "$OUT/$s" || rc=1
done
exit $rc
