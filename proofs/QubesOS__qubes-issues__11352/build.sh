#!/bin/bash
# Lane B2B build script (lab host). Builds RPMs inside fedora containers.
set -e
L=/srv/qubes-lab/runs/B2B
mkdir -p $L/src $L/out $L/patches
cd $L/src
[ -d usb-proxy ] || git clone -q https://github.com/QubesOS/qubes-app-linux-usb-proxy usb-proxy
[ -d qvc ] || git clone -q https://github.com/QubesOS/qubes-video-companion qvc
[ -d cal ] || git clone -q --branch release4.3 https://github.com/QubesOS/qubes-core-agent-linux cal
(cd usb-proxy && git fetch -q origin pull/65/head:pr65)
(cd qvc && git fetch -q origin pull/48/head:pr48)
(cd cal && git fetch -q --tags origin)

# prepare a source tree for each variant: name|repo|ref|patch
mk() { # name repo ref [patch]
  rm -rf $L/build/$1; mkdir -p $L/build/$1
  git -C $L/src/$2 worktree remove -f $L/build/$1/tree 2>/dev/null || true
  git -C $L/src/$2 archive --format=tar --prefix=tree/ $3 | tar -C $L/build/$1 -x
  if [ -n "$4" ]; then (cd $L/build/$1/tree && git apply --exclude=qubesagent/test_firewall_leaks.py $4); fi
  git -C $L/src/$2 rev-parse $3 > $L/build/$1/REF
}
mk usbproxy-main usb-proxy 4591e95c
mk usbproxy-pr65 usb-proxy pr65
mk qvc-main qvc b9a06e94
mk qvc-pr48 qvc pr48
mk cal-fix05 cal v4.3.48 $L/patches/05.patch
mk cal-fix24 cal v4.3.48 $L/patches/24.patch
echo prepared
