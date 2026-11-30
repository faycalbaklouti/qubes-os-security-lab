#!/bin/bash
# usage: cross-ref.sh <daemon-ref> <tests-ref> <log> [extra CFLAGS]
# Builds tests/regression from <tests-ref> against daemon/ include/ fuzz/ from
# <daemon-ref> (both refs of /srv/qubes-lab/repos/qubes-core-qubesdb), runs
# "make check" and writes the full output to <log>.
set -u
B=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-core-qubesdb
R=/srv/qubes-lab/repos/qubes-core-qubesdb
dref=$1; tref=$2; log=$3; extra=${4:-}
mkdir -p $B/scratch
T=$(mktemp -d $B/scratch/xref.XXXX)
git -C $R archive "$dref" daemon include fuzz | tar -x -C $T
git -C $R archive "$tref" tests/regression | tar -x -C $T
{
  echo "# $(date -u +%FT%TZ) daemon sources: $dref ($(git -C $R rev-parse --short "$dref")); tests/regression: $tref ($(git -C $R rev-parse --short "$tref")); extra CFLAGS: '$extra'"
  cd $T/tests/regression && CFLAGS="$extra" make check 2>&1
  echo "make-exit=$?"
} > "$log" 2>&1
rm -rf $T
grep -E '^(PASS|FAIL)|passed$|make-exit|check failed|runtime error|SUMMARY' "$log"
