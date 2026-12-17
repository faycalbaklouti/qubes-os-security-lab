#!/bin/bash
# Lab host: build kernel-latest 7.3.9 RPMs from the head of
# QubesOS/qubes-linux-kernel#1438 (the fix) with release 104, the way the
# prior lane built them (build-variant.sh, Fedora 41 container).
set -euo pipefail
B=/srv/build
HEAD=da2c23d0de13474541fd50f206246e4a38e62533
LOG=/srv/build.log
exec >"$LOG" 2>&1
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
mkdir -p "$B/src"
cd "$B"
if [ ! -d qlk ]; then
    git clone -q https://github.com/QubesOS/qubes-linux-kernel qlk
fi
git -C qlk fetch -q https://github.com/faycalbaklouti/qubes-linux-kernel fix-gnttab-deferred-count
git -C qlk checkout -q "$HEAD"
echo "head=$(git -C qlk rev-parse HEAD) tree=$(git -C qlk rev-parse HEAD^{tree})"
git -C qlk submodule update -q --init dummy-psu dummy-backlight v4l2loopback
if [ ! -f src/linux-7.3.9.tar ]; then
    curl -sf -o src/linux-7.3.9.tar.xz https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.9.tar.xz
    curl -sf -o src/linux-7.3.9.tar.sign https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.9.tar.sign
    xz -d src/linux-7.3.9.tar.xz
    export GNUPGHOME=$B/gnupg
    mkdir -p -m 700 "$GNUPGHOME"
    gpg -q --import qlk/kernel.org-1-key.asc qlk/kernel.org-2-key.asc
    gpg --verify src/linux-7.3.9.tar.sign src/linux-7.3.9.tar
fi
cp /srv/build-inputs/Containerfile /srv/build-inputs/RPM-GPG-KEY-qubes-4.3-primary "$B/"
sudo podman build -q -t localhost/kbuild-fc41 -f "$B/Containerfile" "$B"
bash /srv/build-inputs/build-variant.sh fix104 104 "$HEAD" 28
tail -n 20 "$B/build-fix104.log"
echo "end=$(date -u +%FT%TZ)"
echo KBUILD_DONE
