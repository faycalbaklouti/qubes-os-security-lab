#!/bin/bash
# Rebuild the two commits that add 1019 and 1021 to qubes-vmm-xen on release4.3
# and main from the exported patch files: the patch file, one Patch line in
# xen.spec.in, nothing else (no version, rel, Epoch or changelog edit).
. <workdir>/env.sh
. $W/work/commits-r43.env; . $W/work/commits-main.env
set -e
git -C $W/work/xen-4.19-tree log -1 --format=%B $R43_P1 > $W/work/repo-msg-1019.txt
git -C $W/work/xen-4.19-tree log -1 --format=%B $R43_P2 > $W/work/repo-msg-1021.txt
add_commit() {
  cd $1
  cp $2/$3 ./$3
  n=$(echo $3 | cut -c1-4)
  line="Patch$n: $3"
  if [ "$n" = "1019" ]; then sed -i "/^Patch1018: /a $line" xen.spec.in; else sed -i "/^Patch1019: /a $line" xen.spec.in; fi
  git add $3 xen.spec.in
  git commit -q -F $4
}
for pair in "qubes-vmm-xen-r43:bc267922e79e60d5e75827c02862807404a43011:out-r43" "qubes-vmm-xen:2b5ce0da24613a60fce335a47cbf0f646e306769:out-main"; do
  repo=$(echo $pair | cut -d: -f1); base=$(echo $pair | cut -d: -f2); out=$(echo $pair | cut -d: -f3)
  cd $W/work/$repo
  git reset -q --hard $base
  add_commit $W/work/$repo $W/work/$out 1019-libxl-only-consider-0000-00-02.0-an-IGD.patch $W/work/repo-msg-1019.txt
  add_commit $W/work/$repo $W/work/$out 1021-libxl-revoke-IGD-permissions-on-detach.patch $W/work/repo-msg-1021.txt
  echo "######## $repo"
  git log -3 --format='%h %an <%ae> / %cn | %s'
  git diff --stat $base HEAD | tail -4
  git diff $base HEAD -- xen.spec.in | grep '^[+-]Patch'
  git status --short | head -3
done
