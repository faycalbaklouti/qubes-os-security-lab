#!/bin/bash
# EXP-U25-ver: build qubes-core-dom0-linux v4.3.26 + the draft PR QubesOS/qubes-core-admin-linux#246 (crass), unchanged,
# to test it next to our 3-line variant. Nothing here is pushed anywhere.
set -euo pipefail
W=/srv/qubes-lab/runs/EXP-U25-ver
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
sha256sum $W/patches/qubes-core-admin-linux-pr246-crass.patch
grep -E '^(From|Subject):' $W/patches/qubes-core-admin-linux-pr246-crass.patch
rm -rf $W/work/al-pr246
git clone -q $W/src/qubes-core-admin-linux $W/work/al-pr246
cd $W/work/al-pr246
git checkout -q -b pr246-on-v4.3.26 v4.3.26
git -c user.name=verifier -c user.email=verifier@localhost am -q $W/patches/qubes-core-admin-linux-pr246-crass.patch
git log --format='%h %an: %s' -2
git diff --stat v4.3.26
sed -e 's|^src=.*|src=/work/work/al-pr246|' -e 's|^ref=.*|ref=pr246-on-v4.3.26|' -e 's|^rel=.*|rel=1.3.pr246|' \
    $W/bin/inner-build-al-v2.sh > $W/bin/inner-build-al-pr246.sh
chmod +x $W/bin/inner-build-al-pr246.sh
grep -nE '^(src|ref|rel)=' $W/bin/inner-build-al-pr246.sh
podman run --rm -v $W:/work:Z fedora:41 bash /work/bin/inner-build-al-pr246.sh
ls -la $W/build/patched/
sha256sum $W/build/patched/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm
mkdir -p $W/work/x246 && cd $W/work/x246 && rm -rf usr etc
rpm2cpio $W/build/patched/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm | cpio -idm --quiet './usr/lib/udev/rules.d/00-qubes-ignore-devices.rules'
echo "## rules file shipped in the #246 build:"; cat usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
echo "PR246_BUILD_DONE"
