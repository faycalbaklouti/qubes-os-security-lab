#!/bin/bash
# Build qubes-dist-upgrade from the spec the way the package ships (rpmbuild in a Fedora container of the
# dom0 release), for main and for the branch, and fetch the official signed packages to compare against.
set -euo pipefail
B=/work/build; SRC=/work/qubes-dist-upgrade
BASE=2e5077735aaba6dd9bdceba331f6406ff14805f5; HEAD=$(git -C $SRC rev-parse lvm-devices-file-r42-filter)
mkdir -p $B/keys $B/official $B/out $B/logs
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "base=$BASE head=$HEAD tree=$(git -C $SRC rev-parse "$HEAD^{tree}")"
cd $B/keys
for k in qubes-master-signing-key qubes-release-4.2-signing-key qubes-release-4.3-signing-key; do
  [ -s $k.asc ] || curl -sS --retry 3 -o $k.asc https://keys.qubes-os.org/keys/$k.asc
done
export GNUPGHOME=$(mktemp -d $B/gnupg.XXXX); chmod 700 "$GNUPGHOME"
gpg -q --import qubes-master-signing-key.asc
FPR=$(gpg --with-colons --fingerprint 'Qubes Master Signing Key' | awk -F: '/^fpr/{print $10; exit}')
[ "$FPR" = 427F11FD0FAA4B080123F01CDDFA1A3E36879494 ] || { echo MASTER_KEY_FPR_MISMATCH; exit 3; }
echo "MASTER_KEY_FPR_OK $FPR"
echo "$FPR:6:" | gpg -q --import-ownertrust
gpg -q --import qubes-release-4.2-signing-key.asc qubes-release-4.3-signing-key.asc
gpg --check-trustdb >/dev/null 2>&1
for n in 'Qubes OS Release 4.2 Signing Key' 'Qubes OS Release 4.3 Signing Key'; do gpg --check-sigs "$n" 2>&1 | grep -E '^pub|^uid|sig!' ; done
rm -rf "$GNUPGHOME"
cd $B/official
[ -s qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm ] || curl -sS --retry 3 -O https://yum.qubes-os.org/r4.3/current/dom0/fc41/rpm/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm
[ -s qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm ] || curl -sS --retry 3 -O https://yum.qubes-os.org/r4.2/current/dom0/fc37/rpm/qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm
ls -la $B/official
rm -rf $B/src.git && git clone -q --bare $SRC $B/src.git
for rel in 41 37; do
  img=registry.fedoraproject.org/fedora:$rel
  podman run --rm -v "$B:/work:z" -e BASE=$BASE -e HEAD=$HEAD -e FC=$rel $img bash /work/inner-build.sh 2>&1 | tee $B/logs/build-fc$rel.txt || echo "BUILD_FAILED fc$rel"
done
echo "### built"; ls -la $B/out; sha256sum $B/out/*.rpm $B/official/*.rpm
echo BUILD_DONE
