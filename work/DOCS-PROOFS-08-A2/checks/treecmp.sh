#!/bin/sh
repo=/srv/qubes-lab/repos/qubes-manager
tr=/srv/qubes-lab/tracker/proofs
w=$(mktemp -d /tmp/dp08a2-treecmp.XXXXXX)
for pair in "QubesOS__qubes-manager__issue-10433/patch/qubes-manager-10433-name-dot.patch be9d844" "QubesOS__qubes-manager__issue-10996/patch/qubes-manager-10996-clear-threads.patch 37b2732"; do
  set -- $pair
  p=$tr/$1; m=$2
  echo "== $1 vs $m (tree $(git -C $repo rev-parse --short=8 $m^{tree}))"
  echo "merge-base with 55a87fe: $(git -C $repo merge-base 55a87fe $m | cut -c1-8)"
  echo "files changed 55a87fe..$m: $(git -C $repo diff --name-only 55a87fe $m | tr '\n' ' ')"
  rm -rf $w/t && mkdir -p $w/t
  for f in $(git -C $repo diff --name-only 55a87fe $m) $(grep '^+++ b/' $p | sed 's|^+++ b/||'); do
    mkdir -p $w/t/$(dirname $f); git -C $repo show 55a87fe:$f > $w/t/$f 2>/dev/null || : > $w/t/$f
  done
  (cd $w/t && patch -s -p1 < $p) || echo "PATCH FAILED"
  same=0; diff=0
  for f in $(git -C $repo diff --name-only 55a87fe $m) $(grep '^+++ b/' $p | sed 's|^+++ b/||'); do
    if git -C $repo show $m:$f 2>/dev/null | cmp -s - $w/t/$f; then same=$((same+1)); else diff=$((diff+1)); echo "DIFFERS: $f"; fi
  done
  echo "same=$same differs=$diff"
done
rm -rf $w
