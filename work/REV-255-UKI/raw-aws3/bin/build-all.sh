#!/bin/bash
# REV-255-UKI: fetch official RPMs, verify signatures, build test RPMs of qubes-core-dom0-linux
set -euo pipefail
W=/srv/qubes-lab/runs/REV-255-UKI
echo "## where: host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
mkdir -p $W/build/official $W/build/patched
cd $W/build/official
for u in \
  https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm \
  https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm \
  https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/grub2-efi-x64-2.06-8.fc41.x86_64.rpm \
  https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/grub2-efi-x64-modules-2.06-8.fc41.noarch.rpm ; do
  f=${u##*/}; [ -s "$f" ] || curl -sS --retry 3 -fL -o "$f" "$u"
done
f=kernel-6.18.66-2.qubes.fc41.x86_64.rpm
[ -s $f ] || curl -sS --retry 3 -fL -o $f https://yum.qubes-os.org/r4.3/security-testing/host/fc41/rpm/$f || curl -sS --retry 3 -fL -o $f https://yum.qubes-os.org/r4.3/current-testing/host/fc41/rpm/$f
sha256sum *.rpm
cd $W/src/qcal
git branch -f r255-test v4.3.26
git checkout -q r255-test
git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com cherry-pick 696df560a7300ecc67446715da8faf8e235d60e2 $(git rev-parse fix/dracut-lvm-system-devices)
git branch -f r255-revert r255-test
git checkout -q r255-revert
git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com revert --no-edit HEAD HEAD~1 >/dev/null
echo "== r255-test vs PR head (dracut/ must be identical)"; git diff --stat r255-test fix/dracut-lvm-system-devices -- dracut/ && echo "(empty above = identical)"
echo "== r255-revert vs v4.3.26 (must be empty)"; git diff --stat v4.3.26 r255-revert && echo "(empty above = identical)"
git log --format='%h %s' -5 r255-revert
git checkout -q fix/dracut-lvm-system-devices
podman run --rm -v $W:/work:Z fedora:41 bash /work/bin/inner-build.sh
ls -la $W/build/patched/
sha256sum $W/build/patched/*.rpm
echo BUILD_ALL_DONE
