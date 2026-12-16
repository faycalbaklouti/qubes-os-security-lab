#!/bin/bash
# How gpg 2.4 treats `--no-default-keyring --keyring FILE`, as prepare-chroot-base
# uses it, depending on whether root's GnuPG home exists before the first call.
# usage (as root in the executor image): gpg-home-probe.sh <builder-gentoo keys dir>
keys=$1
run() {
    local tag=$1
    shift
    env -i PATH=/usr/bin:/bin gpg --no-default-keyring --keyring "/tmp/k-$tag.gpg" "$@"
}
visible() {
    echo "public keys visible to the next call: $(run "$1" --list-keys 2>/dev/null | grep -c '^pub')"
}

echo "=== A: no root GnuPG home yet (a new executor container)"
rm -rf /root/.gnupg
run A --import "$keys/gentoo-release.asc.20200704" 2>&1 | grep -E "keybox|directory|imported:"
echo "common.conf written by gpg: $(grep -v '^#' /root/.gnupg/common.conf 2>/dev/null)"
visible A

echo "=== B: root has used gpg before (home created by an earlier call)"
rm -rf /root/.gnupg
env -i PATH=/usr/bin:/bin gpg --list-keys > /dev/null 2>&1
run B --import "$keys/gentoo-release.asc.20200704" 2>&1 | grep -E "keybox|imported:|ignored"
visible B

echo "=== C: root GnuPG home created empty before the first call"
rm -rf /root/.gnupg
mkdir -m 700 /root/.gnupg
run C --import "$keys/gentoo-release.asc.20200704" 2>&1 | grep -E "keybox|imported:|ignored"
visible C
