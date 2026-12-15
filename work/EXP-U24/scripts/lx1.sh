#!/bin/bash
# Build Qubes kernel source trees: upstream stable tag + Qubes patch queue, as %autopatch -p1 does
set -u
W=/srv/exp-u24
L=$W/linux.git
T=$W/work/lintree
rm -f $L/objects/pack/tmp_pack_* 2>/dev/null
git -C $L worktree prune
if [ ! -d $T ]; then git -C $L worktree add -q --detach $T v6.18.66 || exit 1; fi
cd $T
for tag in v6.18.64-1 v6.18.66-1 v6.18.66-2; do
  up=v$(git -C $W/qubes-linux-kernel show $tag:version)
  git checkout -q -f $up; git clean -fdqx
  n=0; fail=0
  for p in $(git -C $W/qubes-linux-kernel show $tag:kernel.spec.in | sed -n 's/^Patch[0-9]*:[[:space:]]*//p'); do
    n=$((n+1))
    git -C $W/qubes-linux-kernel show $tag:$p > /tmp/exp-u24-kcur.patch
    if ! patch -p1 -s --fuzz=0 --no-backup-if-mismatch < /tmp/exp-u24-kcur.patch > /tmp/exp-u24-kpatch.out 2>&1; then
      fail=$((fail+1)); echo "FAILED $tag $p"; head -4 /tmp/exp-u24-kpatch.out
    fi
  done
  git add -A >/dev/null 2>&1
  git -c user.name=exp -c user.email=exp@invalid commit -q -m "Qubes kernel $tag: $up + $n patches ($fail failed)"
  git branch -f qk-$tag HEAD
  echo "$tag: upstream $up + $n patches, $fail failed -> $(git rev-parse --short HEAD)"
done
git checkout -q -f v6.18.66; git clean -fdqx
git -C $L branch --list 'qk-*'
echo DONE-LX1
