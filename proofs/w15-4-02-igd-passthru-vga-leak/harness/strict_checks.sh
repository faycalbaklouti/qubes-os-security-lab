#!/bin/bash
# Strict checks of the final stack patches on their baselines, whitespace checks of the
# repository commits, and a -Werror compile of libxl_pci.o at the intermediate commit
# (1019 alone) of each stack, so every commit builds on its own.
. <workdir>/env.sh
. $W/work/commits-r43.env; . $W/work/commits-main.env
echo "=== strict git apply --check (whitespace=error) of the final stack patches on their baselines"
chk() { tree=$1; commit=$2; patch=$3
  rm -rf $W/work/chk-q; git -C $W/work/$tree worktree add -q --detach $W/work/chk-q $commit
  (cd $W/work/chk-q && git apply --check --whitespace=error $patch && echo "  $(basename $patch) on $tree@$(echo $commit | cut -c1-10): OK")
  git -C $W/work/$tree worktree remove --force $W/work/chk-q; }
chk xen-4.19-tree stack-r43-below-1019 $W/work/out-r43/1019-libxl-only-consider-0000-00-02.0-an-IGD.patch
chk xen-4.19-tree $R43_P1 $W/work/out-r43/1021-libxl-revoke-IGD-permissions-on-detach.patch
chk xen-4.22-tree stack-main-below-1019 $W/work/out-main/1019-libxl-only-consider-0000-00-02.0-an-IGD.patch
chk xen-4.22-tree $MAIN_P1 $W/work/out-main/1021-libxl-revoke-IGD-permissions-on-detach.patch
echo "=== whitespace of the repository commits"
for pair in "qubes-vmm-xen-r43:bc267922e79e60d5e75827c02862807404a43011" "qubes-vmm-xen:2b5ce0da24613a60fce335a47cbf0f646e306769"; do
  r=${pair%%:*}; b=${pair##*:}
  (cd $W/work/$r && git diff --check $b HEAD -- xen.spec.in && echo "  $r: spec lines whitespace clean")
done
echo "=== libxl_pci.o at 1019 alone, -Werror"
for pair in "xen-4.19-tree:$R43_P1:$R43_P2:xen-4.19-tree-p1-pci.o.log" "xen-4.22-tree:$MAIN_P1:$MAIN_P2:xen-4.22-tree-p1-pci.o.log"; do
  IFS=: read tree p1 p2 log <<< "$pair"
  cd $W/work/$tree
  git checkout -q --detach $p1
  touch tools/libs/light/libxl_pci.c
  make -C tools/libs/light libxl_pci.o > $W/logs/$log 2>&1 && rc=0 || rc=$?
  echo "  $tree@1019: make exit=$rc warnings/errors=$(grep -ciE ' warning:| error:' $W/logs/$log) -Werror=$(grep -c -- -Werror $W/logs/$log)"
  git checkout -q --detach $p2
  touch tools/libs/light/libxl_pci.c
  make -C tools/libs/light libxl_pci.o > /dev/null 2>&1
done
git -C $W/work/xen-4.19-tree rev-parse HEAD; git -C $W/work/xen-4.22-tree rev-parse HEAD
