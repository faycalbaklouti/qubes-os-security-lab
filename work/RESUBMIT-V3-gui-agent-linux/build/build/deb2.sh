#!/bin/bash
# deb2.sh <tag> <ref>... : inside the trixie container (/w = build dir). Builds qubes-gui-common
# (main) once, installs it, then builds qubes-gui-agent-linux debs for each <tag>=<ref> pair.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -q >/dev/null
apt-get install -y -q --no-install-recommends devscripts equivs git ca-certificates build-essential >/dev/null
git config --global --add safe.directory '*'
if ! ls /w/debs/guicommon/qubes-gui-common_*.deb >/dev/null 2>&1; then
  d=$(mktemp -d); git clone -q https://github.com/QubesOS/qubes-gui-common $d/gc
  cd $d/gc; echo "qubes-gui-common $(git rev-parse HEAD)" >> /w/debs/BUILT.txt
  mk-build-deps -i -r -t 'apt-get -y -q --no-install-recommends' debian/control >/dev/null
  dpkg-buildpackage -b -uc -us > /w/logs/deb-guicommon.log 2>&1 || { tail -30 /w/logs/deb-guicommon.log; exit 1; }
  mkdir -p /w/debs/guicommon; cp $d/*.deb /w/debs/guicommon/
fi
apt-get install -y -q /w/debs/guicommon/qubes-gui-common_*.deb >/dev/null
for pair in "$@"; do
  tag=${pair%%=*} ref=${pair#*=}; out=/w/debs/$tag; mkdir -p $out
  d=$(mktemp -d); cd /w/src/qubes-gui-agent-linux; git archive --prefix=src/ $ref | tar -C $d -xf -
  cd $d/src
  mk-build-deps -i -r -t 'apt-get -y -q --no-install-recommends' debian/control >/dev/null
  dpkg-buildpackage -b -uc -us -j8 > /w/logs/deb-$tag.log 2>&1 || { tail -30 /w/logs/deb-$tag.log; exit 1; }
  cp $d/*.deb $out/
  echo "qubes-gui-agent-linux $ref $(git -C /w/src/qubes-gui-agent-linux rev-parse $ref) -> $(ls $out | tr '\n' ' ')" | tee -a /w/debs/BUILT.txt
done
