#!/bin/bash
# Export the two Xen-tree commits of the main stack (Xen 4.22.1) as the 1019 and
# 1021 patch files, replay them on the release4.3 stack (Xen 4.19.6) with git am,
# record the commit ids, compile libxl_pci.o in both trees with -Werror and
# point the fix branches at the new commits.
. <workdir>/env.sh
set -e
mkdir -p $W/work/out-main $W/work/out-r43
P1=1019-libxl-only-consider-0000-00-02.0-an-IGD.patch
P2=1021-libxl-revoke-IGD-permissions-on-detach.patch
cd $W/work/xen-4.22-tree
MP1=$(git rev-parse HEAD~1); MP2=$(git rev-parse HEAD)
rm -f $W/work/out-main/*.patch $W/work/out-r43/*.patch
git format-patch -1 $MP1 --stdout > $W/work/out-main/$P1
git format-patch -1 $MP2 --stdout > $W/work/out-main/$P2
cd $W/work/xen-4.19-tree
git reset -q --hard stack-r43-below-1019
git am $W/work/out-main/$P1 > /dev/null
git am $W/work/out-main/$P2 > /dev/null
RP1=$(git rev-parse HEAD~1); RP2=$(git rev-parse HEAD)
git format-patch -1 $RP1 --stdout > $W/work/out-r43/$P1
git format-patch -1 $RP2 --stdout > $W/work/out-r43/$P2
printf 'MAIN_P1=%s\nMAIN_P2=%s\n' $MP1 $MP2 > $W/work/commits-main.env
printf 'R43_P1=%s\nR43_P2=%s\n' $RP1 $RP2 > $W/work/commits-r43.env
cat $W/work/commits-main.env $W/work/commits-r43.env
for pair in "xen-4.19-tree:xen-4.19-tree-final-pci.o.log" "xen-4.22-tree:xen-4.22-tree-final-pci.o.log"; do
    tree=${pair%%:*}; log=${pair##*:}
    cd $W/work/$tree
    touch tools/libs/light/libxl_pci.c
    make -C tools/libs/light libxl_pci.o > $W/logs/$log 2>&1 && rc=0 || rc=$?
    echo "$tree: make exit=$rc warnings/errors=$(grep -ciE ' warning:| error:' $W/logs/$log) -Werror=$(grep -c -- -Werror $W/logs/$log)"
done
cd $W/work/xen-4.22-tree
git branch -f fix-w15-4-02-main-1019 $MP1; git branch -f fix-w15-4-02-main-1021 $MP2
git branch -f fix-w15-4-02-r43-1019 $RP1; git branch -f fix-w15-4-02-r43-1021 $RP2
for p in $P1 $P2; do
    diff <(grep '^[+-]' $W/work/out-main/$p | grep -v '^+++\|^---') \
         <(grep '^[+-]' $W/work/out-r43/$p | grep -v '^+++\|^---') > /dev/null &&
        echo "$p: added and removed lines identical on main and r43"
done
