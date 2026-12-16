#!/bin/bash
# After the #712 repair, does the published master key become trusted again
# when its public part comes back (keyserver, WKD, or a user importing it),
# or after pacman-key --populate? Run in an Arch container (--privileged).
set -u
gnupg=/etc/pacman.d/gnupg
say() { printf '\n### %s\n' "$*"; }
gpgp() { gpg --homedir "$gnupg" --batch --no-permission-warning "$@"; }
state() {
    echo "  [$1] published key in the keyring: $(gpgp --list-keys "$P" >/dev/null 2>&1 && echo yes || echo no);" \
        "validity: $(gpgp --with-colons --list-keys "$P" 2>/dev/null | awk -F: '$1 == "pub" { print $2 }' | grep . || echo -);" \
        "ownertrust entry: $(gpgp --export-ownertrust 2>/dev/null | grep -c "^$P:")"
}
try_install() {
    pacman -Rdd --noconfirm tzdata >/dev/null 2>&1
    pacman -U --noconfirm --config /root/pacman-req.conf /root/pkg/"$pkgfile" >/tmp/u.out 2>&1
    echo "  pacman -U (LocalFileSigLevel = Required) of a package signed with the published key: exit $?" \
        "($(grep -E "^error|unknown trust|invalid|not trusted|installing" /tmp/u.out | head -3 | tr '\n' ' '))"
    pacman-key --verify /root/pkg/"$pkgfile".sig >/tmp/v.out 2>&1
    echo "  pacman-key --verify: exit $? ($(grep -m2 -E 'Good signature|not trusted|No public key|ERROR' /tmp/v.out | tr '\n' ' '))"
}

say "environment: $(pacman -Q pacman gnupg archlinux-keyring | tr '\n' ' ')"
say "a template keyring as the builder makes it: master key generated on disk, then the ramfs over private-keys-v1.d"
rm -rf "$gnupg"
pacman-key --init >/dev/null 2>&1 && pacman-key --populate archlinux >/dev/null 2>&1; echo "  pacman-key --init and --populate archlinux: exit $?"
P=$(gpgp --with-colons --list-secret-keys pacman@localhost | awk -F: '$1 == "fpr" { print $10; exit }')
echo "  master key, published with the template: $P"
gpgconf --homedir "$gnupg" --kill all
cp -a "$gnupg" /root/published; chmod 700 /root/published
mount -t ramfs -o noexec,nosuid,nodev,mode=600 tmpfs "$gnupg/private-keys-v1.d"
gpg --homedir /root/published --batch --export "$P" > /root/published.pub

say "attacker side: a real package signed with the published key"
mkdir -p /root/pkg
pacman -Sy >/dev/null 2>&1
pacman -Swdd --noconfirm tzdata >/dev/null 2>&1; echo "  pacman -Sw tzdata: exit $?"
cp /var/cache/pacman/pkg/tzdata-*.pkg.tar.zst /root/pkg/
pkgfile=$(cd /root/pkg && ls tzdata-*.pkg.tar.zst | head -1)
rm -f /root/pkg/"$pkgfile".sig
gpg --homedir /root/published --batch --local-user "$P" --detach-sign --output /root/pkg/"$pkgfile".sig /root/pkg/"$pkgfile"
gpgconf --homedir /root/published --kill all
sed 's/^#\?LocalFileSigLevel.*/LocalFileSigLevel = Required/' /etc/pacman.conf > /root/pacman-req.conf
grep -n '^LocalFileSigLevel' /root/pacman-req.conf | sed 's/^/  /'

say "1. before the repair"
state before; try_install

say "2. the repair: post_upgrade of archlinux/PKGBUILD.install at the PR head"
( . /h/run-scriptlet.sh; real_post_upgrade ) 2>&1 | grep -E 'Removed|Removing' | sed 's/^/  | /'
state after; try_install

say "3. a revocation certificate for the published key, imported after the repair"
echo "  revocation certificate gpg wrote when --init made the key: $(ls /root/published/openpgp-revocs.d/)"
sed 's/^:-----/-----/' /root/published/openpgp-revocs.d/"$P".rev > /root/rev.asc
gpgp --import /root/rev.asc >/tmp/r.out 2>&1; echo "  gpg --import of it into the repaired keyring: exit $? ($(head -2 /tmp/r.out | tr '\n' ' '))"

say "4. the public key comes back (a keyserver, WKD or a user imports it)"
pacman-key --add /root/published.pub >/dev/null 2>&1; echo "  pacman-key --add published.pub: exit $?"
pacman-key --updatedb >/dev/null 2>&1
state "after re-import"; try_install

say "5. pacman-key --populate (every keyring) after that"
pacman-key --populate >/dev/null 2>&1; echo "  pacman-key --populate: exit $?"
state "after populate"; try_install

say "6. a new master key in this boot (pacman-key --init) after that"
pacman-key --init >/dev/null 2>&1; echo "  pacman-key --init: exit $?"
state "after init"; try_install
umount "$gnupg/private-keys-v1.d" 2>/dev/null
say end
