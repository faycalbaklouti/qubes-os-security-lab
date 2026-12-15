#!/bin/bash
# builds the stock-version RPMs with the lane patches (release tag u2v)
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver
mkdir -p $L/rpms
one() { # repo ref tag spec.in tarname image extra-sed
  local R=$1 REF=$2 TAG=$3 SPEC=$4 TN=$5 IMG=$6
  cd $L/build/$R
  VER=$(git show $REF:version)
  W=$L/work/$TAG; rm -rf $W; mkdir -p $W/SOURCES $W/SPECS $L/rpms/$TAG
  git archive --prefix=$TN-$VER/ -o $W/SOURCES/$TN-$VER.tar.gz $REF
  git show $REF:$SPEC | sed -e "s/@VERSION@/$VER/" -e "s/@REL@/1/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t1.$TAG%{?dist}/" -e "s/@CHANGELOG@//" > $W/SPECS/x.spec
  echo "$REF $(git rev-parse $REF)" > $L/rpms/$TAG/SOURCE_COMMIT
  nice -n 19 podman run --rm -v $W:/root/rpmbuild:Z $IMG rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/x.spec > $L/rpms/$TAG/build.log 2>&1 || { tail -30 $L/rpms/$TAG/build.log; exit 1; }
  find $W/RPMS -name "*.rpm" -exec cp {} $L/rpms/$TAG/ \;
  rm -rf $W; ls $L/rpms/$TAG
}
one qubes-app-linux-usb-proxy u2v-r43 u2vusb rpm_spec/qubes-usb-proxy-dom0.spec.in qubes-usb-proxy localhost/l1-f41-build
one qubes-core-admin u2v-r43 u2vcore rpm_spec/core-dom0.spec.in qubes-core-dom0 localhost/lending-r9-offhost-build-builddeps-core-dom0
one qubes-core-admin-client u2v-r43 u2vcli rpm_spec/qubes-core-admin-client.spec.in qubes-core-admin-client localhost/l1-f41-build
echo ALLDONE
