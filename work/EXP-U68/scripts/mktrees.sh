#!/bin/bash
# Build EXP-U68 source trees: upstream tag + qubes-vmm-xen patch series (as rpm %prep applies them, fuzz 0)
set -euo pipefail
S=/srv/lanes/EXP-U68/src
cd $S
mk_q () { # name upstream_ref qubes_ref
  local name=$1 up=$2 qref=$3
  rm -rf $S/$name; git -C xen-upstream.git worktree prune
  git -C xen-upstream.git worktree add -q --detach $S/$name $up
  git -C qubes-vmm-xen show $qref:xen.spec.in > $S/$name.spec
  git -C qubes-vmm-xen show $qref:config > $S/$name.config
  local n=0
  for p in $(grep -E '^Patch[0-9]+:' $S/$name.spec | awk '{print $2}'); do
    git -C qubes-vmm-xen show $qref:$p > $S/$name.tmp.patch
    if ! (cd $S/$name && patch -p1 --fuzz=0 -s --no-backup-if-mismatch < $S/$name.tmp.patch); then echo "FAIL $name $p"; exit 1; fi
    n=$((n+1))
  done
  rm -f $S/$name.tmp.patch
  (cd $S/$name && git add -A >/dev/null && git -c user.name=lane -c user.email=lane@local commit -q -m "qubes patches $qref ($n)")
  echo "$name: upstream $(git -C xen-upstream.git rev-parse $up) + $n patches from qubes-vmm-xen $(git -C qubes-vmm-xen rev-parse $qref)"
}
mk_q q43-4.19.6-9 RELEASE-4.19.6 origin/release4.3
mk_q q44-4.22.0-1 RELEASE-4.22.0 origin/main
for b in stable-4.22 staging; do rm -rf $S/$b; git -C xen-upstream.git worktree prune; git -C xen-upstream.git worktree add -q --detach $S/$b $b; echo "$b: $(git -C $S/$b rev-parse HEAD)"; done
