#!/bin/bash
# Check that the updated xen.spec.in stacks apply the way the package build applies
# them: every spec patch with --fuzz=0 on a clean Xen release tree (before = the
# repository base, after = the branch with 1019 and 1021), then RPM's own %prep
# (rpmbuild -bp) on the release tarball, then compare libxl_pci.c with the tree that
# was compiled with -Werror.
. <workdir>/env.sh
cd $W/work/xen
for t in x419-after:RELEASE-4.19.6 x422-after:RELEASE-4.22.1; do
    n=${t%%:*}; tag=${t##*:}
    git worktree remove --force $W/work/$n 2>/dev/null
    git worktree add -q --detach $W/work/$n $tag
done
rm -rf $W/work/base-spec-r43 $W/work/base-spec-main
mkdir -p $W/work/base-spec-r43 $W/work/base-spec-main
git -C $W/work/qubes-vmm-xen-r43 archive bc267922e79e60d5e75827c02862807404a43011 | tar -x -C $W/work/base-spec-r43
git -C $W/work/qubes-vmm-xen archive 2b5ce0da24613a60fce335a47cbf0f646e306769 | tar -x -C $W/work/base-spec-main

run_apply() {
    label=$1; pdir=$2; tree=$3; tag=$4; log=$5
    git -C $tree reset -q --hard $tag; git -C $tree clean -fdxq
    $W/tools/apply_spec_patches.sh $pdir $tree > $W/logs/$log 2>&1
    echo "$log: exit=$? patches=$(wc -l < $W/logs/$log) FAIL=$(grep -c ' FAIL' $W/logs/$log) fuzz=$(grep -c FUZZ $W/logs/$log)"
    grep -E '^(1019|1021) ' $W/logs/$log
}
run_apply r43-before $W/work/base-spec-r43 $W/work/x419-after RELEASE-4.19.6 apply-before-r43.log
run_apply main-before $W/work/base-spec-main $W/work/x422-after RELEASE-4.22.1 apply-before-main.log
run_apply r43-after $W/work/qubes-vmm-xen-r43 $W/work/x419-after RELEASE-4.19.6 apply-after-r43.log
run_apply main-after $W/work/qubes-vmm-xen $W/work/x422-after RELEASE-4.22.1 apply-after-main.log
cmp $W/work/x419-after/tools/libs/light/libxl_pci.c $W/work/xen-4.19-tree/tools/libs/light/libxl_pci.c && echo "r43: full-stack libxl_pci.c == compiled dev tree"
cmp $W/work/x422-after/tools/libs/light/libxl_pci.c $W/work/xen-4.22-tree/tools/libs/light/libxl_pci.c && echo "main: full-stack libxl_pci.c == compiled dev tree"

echo "=== RPM %prep"
cd $W/work/rpm
run_bp() {
    label=$1; repo=$2; ver=$3
    top=$W/work/rpm/top-$label
    rm -rf $top; mkdir -p $top/SOURCES $top/SPECS $top/BUILD
    cp $repo/*.patch $repo/config $repo/xen.logrotate $repo/xen.modules-load.conf $top/SOURCES/ 2>/dev/null
    cp xen-$ver.tar.gz $top/SOURCES/
    sed -e "s/@VERSION@/$ver/g" -e "s/@REL@/$(cat $repo/rel)/g" -e 's/@CHANGELOG@//g' $repo/xen.spec.in > $top/SPECS/xen.spec
    rpmbuild --nodeps --define "_topdir $top" -bp $top/SPECS/xen.spec > $W/logs/rpmbp-$label.log 2>&1
    echo "$label: rpmbuild -bp exit=$? ; distinct patch files processed: $(grep -oE 'SOURCES/[0-9]{4}-[^ ]+\.patch' $W/logs/rpmbp-$label.log | sort -u | wc -l); failed-or-fuzzed hunks: $(grep -ciE "FAILED|reject|with fuzz" $W/logs/rpmbp-$label.log)"
    grep -E 'SOURCES/(1019|1021)-' $W/logs/rpmbp-$label.log | sed 's#.*SOURCES/##' | sort -u
}
run_bp r43 $W/work/qubes-vmm-xen-r43 4.19.6
run_bp main $W/work/qubes-vmm-xen 4.22.1
cmp $W/work/rpm/top-r43/BUILD/xen-4.19.6/tools/libs/light/libxl_pci.c $W/work/xen-4.19-tree/tools/libs/light/libxl_pci.c && echo "r43: RPM-prepared libxl_pci.c == compiled dev tree"
cmp $W/work/rpm/top-main/BUILD/xen-4.22.1/tools/libs/light/libxl_pci.c $W/work/xen-4.22-tree/tools/libs/light/libxl_pci.c && echo "main: RPM-prepared libxl_pci.c == compiled dev tree"
echo SPEC_CHECKS_DONE
