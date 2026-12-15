#!/bin/bash
set -u
date -u +%FT%TZ
grep PRETTY_NAME /etc/os-release
echo "before: $(rpm -q gnupg2 sequoia-sqv sequoia-sq 2>&1 | tr '\n' ';')"
dnf -y install --assumeno arch-install-scripts archlinux-keyring asciidoc createrepo_c debian-keyring debootstrap devscripts dnf-plugins-core dosfstools dpkg-dev e2fsprogs git hostname m4 mock pacman pbuilder perl-Digest-MD5 perl-Digest-SHA psmisc python3-debian python3-jinja2-cli python3-pyyaml python3-sh pykickstart reprepro rpm-build rpmdevtools rsync systemd-udev tree wget which zstd > /tmp/tx.txt 2>&1
echo "transaction lines: $(wc -l < /tmp/tx.txt)"
tail -6 /tmp/tx.txt
echo "--- packages matching sequoia|gnupg|gpg|sqv in the transaction:"
grep -i -E "^ *(sequoia|gnupg|gpg|sqv)" /tmp/tx.txt
echo "grep rc=$?"
echo DEPS_DONE
