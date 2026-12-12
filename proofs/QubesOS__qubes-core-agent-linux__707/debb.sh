#!/bin/bash
# debb.sh <repo> <ref> <tag> : build Debian packages from <ref> (inside trixie container, /w = lane dir)
set -euo pipefail
repo=$1 ref=$2 tag=$3; out=/w/debs/$tag; mkdir -p $out
git config --global --add safe.directory '*'
d=$(mktemp -d); cd /w/src/$repo; git archive --prefix=src/ $ref | tar -C $d -xf -
cd $d/src
mk-build-deps -i -r -t 'apt-get -y --no-install-recommends' debian/control > /dev/null 2>&1 || true
dpkg-buildpackage -b -uc -us -j8 > /w/logs/deb-$tag.log 2>&1 || { tail -30 /w/logs/deb-$tag.log; exit 1; }
cp $d/*.deb $out/; echo "$repo $ref $(git -C /w/src/$repo rev-parse $ref) -> $(ls $out | tr '\n' ' ')" | tee -a /w/debs/BUILT.txt
rm -rf $d
