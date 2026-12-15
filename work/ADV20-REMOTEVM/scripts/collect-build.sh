#!/bin/bash
# Build host (aws2): pack the unit-test, lint and RPM build logs.
set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
rm -rf $W/collect && mkdir -p $W/collect/unit $W/collect/build
cd $W
cp logs/third-ci-run/ci.log collect/unit/ci-image.log
cp logs/third-ci-run/build-ci.log collect/unit/ci-image-trees.log
for f in policy-tests-main policy-tests-testsonly policy-tests-fixed new-tests-arm1-baseline new-tests-arm2-fixed new-tests-arm3-reverted pylint-main pylint-fixed run-tests-main run-tests-fixed; do
    cp logs/third-ci-run/$f.log collect/unit/ci-image-$f.log
done
cp logs/ci-f41.log collect/unit/fedora41.log
cp work/out/f41-run-tests-main.log work/out/f41-run-tests-fixed.log collect/unit/
cp logs/build-rpm.log logs/rpm-fixed.log logs/rpm-stock.log logs/rpm-official.log collect/build/
cp work/out/rpm-fixed/rpmbuild-base.log collect/build/rpmbuild-fixed-base.log
cp work/out/rpm-fixed/rpmbuild-dom0.log collect/build/rpmbuild-fixed-dom0.log
(cd work/out && sha256sum rpm-fixed/*.x86_64.rpm rpm-stock/*.x86_64.rpm rpm-official/*.x86_64.rpm) > collect/build/RPM-SHA256SUMS
git -C work/r43fixed log -1 --format='4.3 build source: commit %H, tree %T, parent %P' > collect/build/SOURCE-r43fixed.txt
tar -czf collect.tgz collect && ls -la collect.tgz && find collect -type f | wc -l
