#!/bin/sh
# Runs inside docker.io/library/alpine:3.25 (privileged, --network host), replicating the
# "RPM build" steps of qubes-builder-alpine/.forgejo/workflows/release-build.yaml, with
# QUBESALPINE_MIRROR/KEYFILE pointing at the lab mirror (ayakael's v3.25/qubes-r4.3 packages
# with the 3 patched packages replaced).  $1 = mirror URL, $2 = key URL, /src = builder-alpine tree
set -eu
apk add -q rpm wget coreutils eudev e2fsprogs xen doas sudo curl nodejs git alpine-sdk fuse2fs patch findutils grep bash
cd /etc/apk/keys && curl -sJO https://ayakael.net/api/packages/forge/alpine/key && cd /
git config --global --add safe.directory '*'
echo "builder-alpine: $(git -C /src log -1 --format='%H %s')"
W=/build; rm -rf $W/qubes-builder; mkdir -p $W; cd $W
git clone -q https://github.com/QubesOS/qubes-builder
echo "qubes-builder: $(git -C qubes-builder log -1 --format=%H)"
mkdir qubes-builder/qubes-src
ln -s /src qubes-builder/qubes-src/builder-alpine
cp /src/builder.conf qubes-builder/.
git clone -q https://github.com/QubesOS/qubes-linux-template-builder qubes-builder/qubes-src/linux-template-builder
echo "linux-template-builder: $(git -C qubes-builder/qubes-src/linux-template-builder log -1 --format=%H)"
patch -d qubes-builder/qubes-src/linux-template-builder -p1 -i /src/.forgejo/patches/linux-template-builder_use-fuse.patch
echo "%define _arch x86_64" >> qubes-builder/qubes-src/linux-template-builder/templates.spec
echo "4.3.0" > qubes-builder/qubes-src/linux-template-builder/version
sed "s|DISTS_VM :.*|DISTS_VM := alpine325|" -i ./qubes-builder/builder.conf
export QUBES_REL=r4.3 QUBESALPINE_MIRROR=$1 QUBESALPINE_KEYFILE=$2
export TEMPLATE_ENV_WHITELIST="QUBESALPINE_MIRROR QUBESALPINE_KEYFILE QUBES_REL"
curl -sSf "$QUBESALPINE_MIRROR/v3.25/qubes-r4.3/x86_64/APKINDEX.tar.gz" -o /dev/null && echo "lab mirror reachable"
cd qubes-builder
date -u
make linux-template-builder
date -u
ls -la qubes-src/linux-template-builder/rpm/noarch/
sha256sum qubes-src/linux-template-builder/rpm/noarch/*.rpm
