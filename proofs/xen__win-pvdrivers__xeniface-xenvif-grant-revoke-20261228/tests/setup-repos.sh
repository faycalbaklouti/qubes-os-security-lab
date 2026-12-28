#!/bin/sh
# Clones the two upstream drivers at the commits the patches apply to and applies the patches,
# so that the revision the cases call "patched" exists in both repositories.
# Run it from anywhere; it works in the folder above tests/.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
ID="-c user.name=tester -c user.email=tester@example.invalid"

prepare() {
    name=$1; url=$2; base=$3; patch=$4; tag=$5; tree=$6
    [ -d "repo-$name/.git" ] || git clone -q "$url" "repo-$name"
    git -C "repo-$name" checkout -q --detach "$base"
    git -C "repo-$name" $ID am -q "$ROOT/$patch"
    git -C "repo-$name" tag -f "$tag" HEAD > /dev/null
    got=$(git -C "repo-$name" rev-parse 'HEAD^{tree}')
    if [ "$got" != "$tree" ]; then
        echo "repo-$name: tree $got, expected $tree" >&2
        exit 1
    fi
    echo "repo-$name: $tag is tree $got"
}

prepare xeniface https://xenbits.xen.org/git-http/pvdrivers/win/xeniface.git \
    e2ae4b01e4079a612253576080d02bb62c097ba9 \
    patches/xeniface/0001-xeniface-Don-t-release-granted-memory-if-a-revoke-fa.patch \
    patched d37788ecd53d6d4a299961f18ec174b180302647
prepare xenvif https://xenbits.xen.org/git-http/pvdrivers/win/xenvif.git \
    c042e3b5beb149ab176bfffe785321388632540f \
    patches/xenvif/0001-xenvif-Don-t-reuse-pages-that-the-backend-still-maps.patch \
    patched eb582c9aa313d12522d6dbd6f186a6d9196c4e81
