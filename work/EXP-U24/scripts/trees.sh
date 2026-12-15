#!/bin/bash
# Build source trees: RELEASE-4.19.6 pristine + Qubes patch queue per tag, as %autosetup -p1 does (patch --fuzz=0)
set -u
W=/srv/exp-u24
T=$W/work/xentree
rm -rf $T; mkdir -p $T; cd $T
git init -q .
git -C $W/xen.git archive RELEASE-4.19.6 | tar -x -C $T
git add -A >/dev/null 2>&1
git -c user.name=exp -c user.email=exp@invalid commit -q -m "RELEASE-4.19.6 pristine ($(git -C $W/xen.git rev-parse RELEASE-4.19.6^{commit}))"
git branch -q base
for tag in v4.19.6-5 v4.19.6-6 v4.19.6-7; do
  git checkout -q -f base; git checkout -q -B q-$tag
  n=0; fail=0
  for p in $(git -C $W/qubes-vmm-xen show $tag:xen.spec.in | sed -n 's/^Patch[0-9]*:[[:space:]]*//p'); do
    n=$((n+1))
    git -C $W/qubes-vmm-xen show $tag:$p > /tmp/exp-u24-cur.patch
    if ! patch -p1 -s --fuzz=0 --no-backup-if-mismatch < /tmp/exp-u24-cur.patch > /tmp/exp-u24-patch.out 2>&1; then
      fail=$((fail+1)); echo "FAILED $tag $p"; head -5 /tmp/exp-u24-patch.out
    fi
  done
  git -C $W/qubes-vmm-xen show $tag:config > xen/.config.qubes
  git add -A >/dev/null 2>&1
  git -c user.name=exp -c user.email=exp@invalid commit -q -m "Qubes $tag: $n patches applied, $fail failed"
  echo "$tag: $n patches applied, $fail failed; tree $(git rev-parse --short HEAD)"
done
git checkout -q -f base
git log --all --oneline | cat
echo "== diffstat base..q-v4.19.6-7 limited to 05xx security patches area"
git diff --stat base q-v4.19.6-7 -- xen/ | tail -3
echo DONE-TREES
