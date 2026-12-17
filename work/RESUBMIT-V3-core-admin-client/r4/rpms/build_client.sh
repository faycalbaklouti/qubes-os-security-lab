#!/bin/bash
# usage: build_client.sh <bundle> <git-ref> <tag>  ->  rpms/<tag>/*.rpm
# Builds qubes-core-admin-client and python3-qubesadmin from
# rpm_spec/qubes-core-admin-client.spec.in at <git-ref>, in the Fedora 41
# build image localhost/rv4cac-f41build (dom0 of Qubes OS 4.3 is Fedora 41).
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
BUNDLE=$1 REF=$2 TAG=$3
WD=$D/work-$TAG
rm -rf "$WD" "$D/rpms/$TAG"; mkdir -p "$WD/SOURCES" "$WD/SPECS" "$D/rpms/$TAG"
git clone -q "$BUNDLE" "$WD/src"
cd "$WD/src"
git checkout -q "$REF"
VER=$(cat version)
git archive --prefix="qubes-core-admin-client-$VER/" -o "$WD/SOURCES/qubes-core-admin-client-$VER.tar.gz" HEAD
sed -e "s/@VERSION@/$VER/" -e "s/@REL@/1/" -e "s/^Release:.*/Release:\t1.$TAG%{?dist}/" -e "s/@CHANGELOG@//" \
    rpm_spec/qubes-core-admin-client.spec.in > "$WD/SPECS/client.spec"
echo "$REF $(git rev-parse HEAD) $(git log -1 --format=%s)" > "$D/rpms/$TAG/SOURCE_COMMIT"
cd "$D"
podman run --rm -v "$WD:/root/rpmbuild:Z" localhost/rv4cac-f41build \
    rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/client.spec > "$D/rpms/$TAG/build.log" 2>&1 \
    || { tail -30 "$D/rpms/$TAG/build.log"; exit 1; }
find "$WD/RPMS" -name '*.rpm' -exec cp {} "$D/rpms/$TAG/" \;
rm -rf "$WD"
cd "$D/rpms/$TAG" && cat SOURCE_COMMIT && sha256sum ./*.rpm
