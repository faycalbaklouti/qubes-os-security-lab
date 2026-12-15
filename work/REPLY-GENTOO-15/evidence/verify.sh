#!/bin/bash
set -u
cd /g
S=stage3-amd64-systemd-20261213T170451Z.tar.xz
P=$(cat portage.name)
OLD=/keys/gentoo-release.asc.20200704
NEW=/g/service-keys.gpg
run() { echo "\$ $*"; "$@"; echo "rc=$?"; echo; }

echo "=== environment ==="
date -u +%FT%TZ
cat /proc/sys/kernel/random/boot_id
grep PRETTY_NAME /etc/os-release
dnf -q -y install sequoia-sqv sequoia-sq gnupg2 >/dev/null 2>&1
rpm -q sequoia-sqv sequoia-sq gnupg2
sha256sum "$S" "$S.asc" "$S.DIGESTS" "$P" "$P.gpgsig" "$NEW" "$OLD"
echo

echo "=== 1. stage3 detached signature, key file shipped in the repository (2020 copy) ==="
run sqv --keyring "$OLD" "$S.asc" "$S"

echo "=== 2. stage3 detached signature, Gentoo's current keys ==="
run sqv --keyring "$NEW" "$S.asc" "$S"

echo "=== 3. same, tarball with one byte appended ==="
cp "$S" /tmp/tampered.tar.xz; printf x >> /tmp/tampered.tar.xz
run sqv --keyring "$NEW" "$S.asc" /tmp/tampered.tar.xz
rm -f /tmp/tampered.tar.xz

echo "=== 4. Portage snapshot detached signature ==="
run sqv --keyring "$OLD" "$P.gpgsig" "$P"
run sqv --keyring "$NEW" "$P.gpgsig" "$P"

echo "=== 5. clearsigned .DIGESTS with sqv --cleartext ==="
run sqv --keyring "$NEW" --cleartext --output /tmp/digests.verified "$S.DIGESTS"
run cat /tmp/digests.verified
cp "$S.DIGESTS" /tmp/appended.DIGESTS
printf '# SHA512 HASH\n%0128d  %s\n' 0 "$S" >> /tmp/appended.DIGESTS
rm -f /tmp/appended.verified
run sqv --keyring "$NEW" --cleartext --output /tmp/appended.verified /tmp/appended.DIGESTS
run grep -c 'SHA512 HASH' /tmp/appended.DIGESTS /tmp/appended.verified

echo "=== 6. sq verify on the same files ==="
run sq verify --signer-file "$NEW" --signature-file "$S.asc" "$S"
run sq verify --signer-file "$OLD" --signature-file "$S.asc" "$S"

echo "=== 7. gpg with the shipped 2020 key file (what the script does today) ==="
export GNUPGHOME=$(mktemp -d)
gpg --batch -q --import "$OLD" 2>/dev/null
run gpg --batch --verify "$S.asc" "$S"
run gpgv --keyring "$GNUPGHOME/pubring.kbx" "$S.asc" "$S"

echo "=== 8. sqv with only the release key taken from Gentoo's current keys ==="
export GNUPGHOME=$(mktemp -d)
gpg --batch -q --import "$NEW" 2>/dev/null
gpg --batch --armor --export 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910 > /tmp/releng.asc
gpg --batch --show-keys --with-subkey-fingerprints /tmp/releng.asc
run sqv --keyring /tmp/releng.asc "$S.asc" "$S"

echo "=== 9. would the executor image get sqv from its package list? ==="
dnf -y install --assumeno arch-install-scripts archlinux-keyring asciidoc createrepo_c debian-keyring debootstrap devscripts dnf-plugins-core dosfstools dpkg-dev e2fsprogs git hostname m4 mock pacman pbuilder perl-Digest-MD5 perl-Digest-SHA psmisc python3-debian python3-jinja2-cli python3-pyyaml python3-sh pykickstart reprepro rpm-build rpmdevtools rsync systemd-udev tree wget which zstd 2>&1 | grep -i -E "^ *(sequoia|gnupg|gpg|sqv)" 
echo "grep rc=$? (1 = no sequoia/gnupg package in the transaction beyond what step 0 installed)"
echo VERIFY_DONE
