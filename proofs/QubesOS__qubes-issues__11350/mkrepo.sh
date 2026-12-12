#!/bin/bash
# Runs in an archlinux container (/w = lane arch dir). Builds two test packages and a pacman
# repository. The repository database and one package are signed with the pacman master key
# copied out of the public template RPM; the other package is signed with an unrelated key.
set -e
pacman -Sy --noconfirm --needed base-devel >/dev/null 2>&1
echo "container: $(pacman -Q pacman gnupg | tr '\n' ' ')"
export GNUPGHOME=/tmp/leaked
rm -rf $GNUPGHOME; cp -a /w/attacker/gnupg-from-rpm $GNUPGHOME; chmod 700 $GNUPGHOME; rm -f $GNUPGHOME/S.*
echo "--- secret keys in /etc/pacman.d/gnupg copied out of qubes-template-archlinux-4.3.0-202608190001.noarch.rpm:"
gpg --batch --list-secret-keys --with-fingerprint 2>/dev/null
LFPR=$(gpg --batch --with-colons --list-secret-keys | awk -F: '/^fpr/{print $10; exit}')
U=/tmp/unrel; rm -rf $U; mkdir -m 700 $U
GNUPGHOME=$U gpg --batch --passphrase '' --quick-gen-key "Unrelated test key <unrelated@example.invalid>" ed25519 sign never 2>/dev/null
UFPR=$(GNUPGHOME=$U gpg --batch --with-colons --list-secret-keys | awk -F: '/^fpr/{print $10; exit}')
echo "leaked key fpr:    $LFPR"
echo "unrelated key fpr: $UFPR"
id builder >/dev/null 2>&1 || useradd -m builder
rm -f /w/repo/*
for n in leaked unrelated; do
  d=/home/builder/tr2a-$n; mkdir -p $d
  cat > $d/PKGBUILD <<PKG
pkgname=tr2a-$n-key-test
pkgver=1
pkgrel=1
arch=(any)
pkgdesc="test package signed with the $n key"
package() { mkdir -p "\$pkgdir/usr/share/tr2a"; echo "installed tr2a-$n-key-test" > "\$pkgdir/usr/share/tr2a/$n"; }
PKG
  chown -R builder: $d
  (cd $d && runuser -u builder -- makepkg -f >/dev/null 2>&1)
  cp $d/tr2a-$n-key-test-1-1-any.pkg.tar.zst /w/repo/
done
cd /w/repo
gpg --batch --yes --detach-sign -u "$LFPR" tr2a-leaked-key-test-1-1-any.pkg.tar.zst
GNUPGHOME=$U gpg --batch --yes --detach-sign -u "$UFPR" tr2a-unrelated-key-test-1-1-any.pkg.tar.zst
repo-add -q --sign --key "$LFPR" tr2a.db.tar.gz tr2a-leaked-key-test-1-1-any.pkg.tar.zst tr2a-unrelated-key-test-1-1-any.pkg.tar.zst
for s in *.sig; do echo "$s signed by $(gpg --batch --list-packets "$s" 2>/dev/null | sed -n 's/.*issuer fpr v4 \([0-9A-F]*\).*/\1/p')"; done
ls -la /w/repo
