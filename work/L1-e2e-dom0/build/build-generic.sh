#!/bin/bash
# usage: build-generic.sh <repo-dir> <git-ref> <tag> <spec.in path> <tarball-name>
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/build
R=$1; REF=$2; TAG=$3; SPEC=$4; TN=$5
cd $L/$R
VER=$(git show $REF:version)
W=$L/work/$TAG; rm -rf $W; mkdir -p $W/SOURCES $W/SPECS $L/rpms/$TAG
git archive --prefix=$TN-$VER/ -o $W/SOURCES/$TN-$VER.tar.gz $REF
git show $REF:$SPEC | sed -e "s/@VERSION@/$VER/" -e "s/@REL@/1/" -e "s/^Release:.*/Release:\t1.$TAG%{?dist}/" -e "s/@CHANGELOG@//" > $W/SPECS/x.spec
echo "$REF $(git rev-parse $REF)" > $L/rpms/$TAG/SOURCE_COMMIT
podman run --rm -v $W:/root/rpmbuild:Z localhost/l1-f41-build rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/x.spec > $L/rpms/$TAG/build.log 2>&1 || { tail -30 $L/rpms/$TAG/build.log; exit 1; }
find $W/RPMS -name "*.rpm" -exec cp {} $L/rpms/$TAG/ \;
rm -rf $W
ls $L/rpms/$TAG
