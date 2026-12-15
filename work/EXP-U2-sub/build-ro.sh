#!/bin/bash
# build qubes-core-dom0 4.3.53 with only the block.xml read-only change (release tag u2sro)
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-sub
V=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver
mkdir -p $L/build $L/rpms/u2sro
rm -rf $L/build/qubes-core-admin
git clone -q $V/build/qubes-core-admin $L/build/qubes-core-admin
cd $L/build/qubes-core-admin
git checkout -q -b u2sro v4.3.53
sed -i "s/{%- if options.get('read-only', 'no') == 'yes' %}/{%- if options.get('read-only', 'no') == 'yes' or device.mode == 'r' %}/" templates/libvirt/devices/block.xml
git diff > $L/rpms/u2sro/qubes-core-admin-v4.3.53-readonly.patch
test "$(git diff --numstat | awk '{print $1+$2}')" = 2
git -c user.name=lab -c user.email=lab@localhost commit -q -am "u2sro: block.xml read-only for mode r"
REF=u2sro TAG=u2sro TN=qubes-core-dom0 IMG=localhost/lending-r9-offhost-build-builddeps-core-dom0 SPEC=rpm_spec/core-dom0.spec.in
VER=$(git show $REF:version)
W=$L/work/$TAG; rm -rf $W; mkdir -p $W/SOURCES $W/SPECS
git archive --prefix=$TN-$VER/ -o $W/SOURCES/$TN-$VER.tar.gz $REF
git show $REF:$SPEC | sed -e "s/@VERSION@/$VER/" -e "s/@REL@/1/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t1.$TAG%{?dist}/" -e "s/@CHANGELOG@//" > $W/SPECS/x.spec
echo "$REF $(git rev-parse $REF) on v4.3.53 $(git rev-parse v4.3.53)" > $L/rpms/$TAG/SOURCE_COMMIT
nice -n 19 podman run --rm -v $W:/root/rpmbuild:Z $IMG rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/x.spec > $L/rpms/$TAG/build.log 2>&1 || { tail -30 $L/rpms/$TAG/build.log; exit 1; }
find $W/RPMS -name "qubes-core-dom0-4*.rpm" -exec cp {} $L/rpms/$TAG/ \;
rm -rf $W
cd $L/rpms/$TAG && sha256sum *.rpm | tee rpm-sha256.txt
echo BUILD-OK
