#!/bin/bash
# Build qubes-desktop-linux-common and qubes-menus RPMs from /w/src-<arm> (git archive of one commit)
set -eux
dnf install -y -q rpm-build make pandoc python3 python3-devel python3-setuptools \
    GraphicsMagick desktop-file-utils python3-docutils >/dev/null
for arm in ${ARMS:-main rv84}; do
    top=/tmp/rpm-$arm; rm -rf $top; mkdir -p $top/SOURCES $top/SPECS
    ver=$(cat /w/src-$arm/version)
    cp -r /w/src-$arm /tmp/qubes-desktop-linux-common-$ver
    tar -C /tmp -czf $top/SOURCES/qubes-desktop-linux-common-$ver.tar.gz qubes-desktop-linux-common-$ver
    rm -rf /tmp/qubes-desktop-linux-common-$ver
    sed -e "s/@VERSION@/$ver/" -e "s/@CHANGELOG@//" \
        /w/src-$arm/rpm_spec/desktop-linux-common.spec.in > $top/SPECS/dlc.spec
    rpmbuild --define "_topdir $top" --define "dist .rv3dlc84$arm.fc41" -bb $top/SPECS/dlc.spec > /w/out/build-$arm.log 2>&1
    mkdir -p /w/out/$arm
    cp $top/RPMS/noarch/qubes-desktop-linux-common-[0-9]*.rpm $top/RPMS/noarch/qubes-menus-*.rpm /w/out/$arm/
    cat /w/src-$arm/SOURCE_COMMIT > /w/out/$arm/SOURCE_COMMIT
done
ls -l /w/out/*/
