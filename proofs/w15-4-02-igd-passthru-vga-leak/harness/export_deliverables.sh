#!/bin/bash
# Re-export every deliverable from the final commits: the upstream RFC patch (with the
# note below the --- line), the stack patches and repository commits of qubes-vmm-xen
# for release4.3 and main, their git bundles, and the 0022 files of
# qubes-vmm-xen-stubdom-linux. The harness, its logs and the tools are copied into
# verification/ so the folder stands on its own.
. <workdir>/env.sh
set -e
Q=$W/qubes-vmm-xen; S=$W/qubes-stubdom-linux; V=$W/verification
OUT=$W/upstream-xen/0001-RFC-libxl-pci-restrict-IGD-and-revoke-VGA-iomem.patch
git -C $W/work/xen-staging format-patch -1 --subject-prefix="RFC PATCH" --stdout > $OUT
python3 $W/harness/insert_note.py $OUT $W/work/upstream-note.txt

rm -rf $Q/release4.3 $Q/main; mkdir -p $Q/release4.3/stack-patches $Q/release4.3/repo-commits $Q/main/stack-patches $Q/main/repo-commits
cp $W/work/out-r43/*.patch $Q/release4.3/stack-patches/; cp $W/work/out-main/*.patch $Q/main/stack-patches/
git -C $W/work/qubes-vmm-xen-r43 format-patch -o $Q/release4.3/repo-commits bc267922e79e60d5e75827c02862807404a43011..HEAD > /dev/null
git -C $W/work/qubes-vmm-xen format-patch -o $Q/main/repo-commits 2b5ce0da24613a60fce335a47cbf0f646e306769..HEAD > /dev/null
git -C $W/work/qubes-vmm-xen-r43 bundle create $Q/release4.3/qubes-vmm-xen-fix-w15-4-02-release4.3.bundle bc267922e79e60d5e75827c02862807404a43011..HEAD > /dev/null 2>&1
git -C $W/work/qubes-vmm-xen bundle create $Q/main/qubes-vmm-xen-fix-w15-4-02-main.bundle 2b5ce0da24613a60fce335a47cbf0f646e306769..HEAD > /dev/null 2>&1

rm -rf $S/*; mkdir -p $S/release4.3 $S/main
cp $W/work/out-qemu/0022-hw-xen-only-consider-0000-00-02.0-an-IGD.patch $S/
git -C $W/work/stubdom-r43 format-patch -o $S/release4.3 45b6b8687b080947b2643910c5897ad3d95ddc50..HEAD > /dev/null
git -C $W/work/qubes-vmm-xen-stubdom-linux format-patch -o $S/main 33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8..HEAD > /dev/null
git -C $W/work/stubdom-r43 bundle create $S/release4.3/qubes-vmm-xen-stubdom-linux-fix-w15-4-02-release4.3.bundle 45b6b8687b080947b2643910c5897ad3d95ddc50..HEAD > /dev/null 2>&1
git -C $W/work/qubes-vmm-xen-stubdom-linux bundle create $S/main/qubes-vmm-xen-stubdom-linux-fix-w15-4-02-main.bundle 33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8..HEAD > /dev/null 2>&1

mkdir -p $V/logs $V/harness
rm -rf $V/harness/inc $V/harness/qemu-inc $V/harness/*.c $V/harness/*.sh $V/harness/*.py $V/harness/*.env
cd $W/harness
cp -r inc $V/harness/inc; mkdir -p $V/harness/qemu-inc; cp -r qemu-inc/qemu9.0.2-* qemu-inc/qemu11.1.3-* $V/harness/qemu-inc/ 2>/dev/null || true
rm -f $V/harness/qemu-inc/*.orig $V/harness/qemu-inc/*.rej $V/harness/inc/*.orig
cp harness.c qemu_harness.c extract.py build_run.sh qemu_build_run.sh compare_legit.py insert_note.py make_summary.py $V/harness/
cp $W/work/commits-r43.env $W/work/commits-main.env $V/harness/
cp $W/tools/*.sh $V/harness/
rm -f $V/logs/*.log
cp out/*.run.log out/compare-legit.log out/variants.*.txt $V/logs/
for f in apply-before-r43 apply-after-r43 apply-before-main apply-after-main qemu-before-r43 qemu-after-r43 qemu-before-main qemu-after-main quilt-release4.3-qemu9.0.2 quilt-main-qemu11.1.3 rpmbp-r43 rpmbp-main staging-make-libs stable419-make-libs stable419-patch-apply stable419-base xen-4.19-tree-libs xen-4.22-tree-libs xen-4.19-tree-final-pci.o xen-4.22-tree-final-pci.o xen-4.19-tree-p1-pci.o xen-4.22-tree-p1-pci.o staging-libxl_pci.o style-checks strict-checks quilt-exit; do
    [ -f $W/logs/$f.log ] && cp $W/logs/$f.log $V/logs/ || { [ -f $W/logs/$f.txt ] && cp $W/logs/$f.txt $V/logs/; }
done
ls $V/logs | wc -l
