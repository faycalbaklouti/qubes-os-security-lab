#!/bin/bash
set -euo pipefail
published=3FF924EEA0351AFC5418560C1EFEB636D53371BA
pacman -Sy --noconfirm --needed base-devel >/dev/null 2>&1
useradd -m build
export GNUPGHOME=/home/build/attacker
cp -a /tpl/pacman.d/gnupg "$GNUPGHOME"
chown -R build: "$GNUPGHOME"; chmod 700 "$GNUPGHOME"
mkdir -p /home/build/pkg /home/build/handpkg
cat > /home/build/pkg/PKGBUILD <<'EOF'
pkgname=published-key-test
pkgver=1
pkgrel=1
pkgdesc="Test package signed with the pacman master key that is in the published template"
arch=(any)
license=(GPL-2.0-or-later)
package() {
    install -d "$pkgdir/usr/share/published-key-test"
    echo "installed from a repository signed with the published key" > "$pkgdir/usr/share/published-key-test/marker"
}
EOF
chown -R build: /home/build
cd /home/build/pkg
sudo -u build env GNUPGHOME="$GNUPGHOME" makepkg --sign --key "$published" >/dev/null 2>&1
mkdir -p /out/testrepo
cp published-key-test-1-1-any.pkg.tar.zst published-key-test-1-1-any.pkg.tar.zst.sig /out/testrepo/
cd /out/testrepo
sudo -u build env GNUPGHOME="$GNUPGHOME" repo-add --sign --key "$published" /tmp/testrepo.db.tar.gz ./*.pkg.tar.zst >/dev/null 2>&1 || true
chown -R build: /out/testrepo
sudo -u build env GNUPGHOME="$GNUPGHOME" repo-add --sign --key "$published" testrepo.db.tar.gz published-key-test-1-1-any.pkg.tar.zst >/dev/null 2>&1
echo forged > forged.pkg.tar.zst
sudo -u build env GNUPGHOME="$GNUPGHOME" gpg --batch --yes --local-user "$published" --detach-sign --output forged.pkg.tar.zst.sig forged.pkg.tar.zst
gpgconf --kill all
ls -la /out/testrepo
gpg --batch --verify published-key-test-1-1-any.pkg.tar.zst.sig published-key-test-1-1-any.pkg.tar.zst 2>&1 | grep -E "Good signature|using"
