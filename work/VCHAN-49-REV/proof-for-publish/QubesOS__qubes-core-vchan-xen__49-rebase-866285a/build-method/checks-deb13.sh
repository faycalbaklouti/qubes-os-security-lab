#!/bin/bash
# Build check on Debian 13 (the Debian template's build root) with the packaged libxen-dev.
# usage (container): checks-deb13.sh ; /src = work clone (ro)
set -u
export DEBIAN_FRONTEND=noninteractive
apt-get -qq update >/dev/null && apt-get -qq install -y gcc make pkg-config libxen-dev git >/tmp/apt.log 2>&1 \
  || { tail -20 /tmp/apt.log; exit 1; }
git config --global --add safe.directory '*'
. /etc/os-release; echo "$PRETTY_NAME; $(gcc --version | head -1); xencontrol $(pkg-config --modversion xencontrol)"
for ref in 866285a v49-rebased; do
  rm -rf /t; mkdir /t; git -C /src archive "$ref" | tar x -C /t
  if make -s -C /t all >/tmp/b.log 2>&1; then r=OK; else r=FAIL; fi
  echo "BUILD debian13 $ref ($(git -C /src rev-parse --short=12 "$ref")): $r"; [ $r = OK ] || tail -20 /tmp/b.log
done
