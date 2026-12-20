#!/bin/bash
# Container cases for QubesOS/qubes-core-agent-linux#712 and marmarek's --gpgdir question:
# post_upgrade() of the posted head (/tree-old) and of the revision (/tree-new), with the default GPGDir and with
# GPGDir moved in pacman.conf. Run in a privileged Arch container (mount needs CAP_SYS_ADMIN).
set -u
gnupg=/etc/pacman.d/gnupg
moved=/var/lib/pacman-gnupg
say() { printf '\n### %s\n' "$*"; }
gpgh() { local h=$1; shift; gpg --homedir "$h" --batch --no-permission-warning "$@"; }
pacdir() { pacman-conf GPGDir; }
state() {
    local d k
    d=$(mktemp -d); mount --bind "$gnupg" "$d"
    k=$(find "$d/private-keys-v1.d" -name '*.key' | wc -l)
    umount "$d"; rmdir "$d"
    echo "  [$1] GPGDir in pacman.conf: $(pacdir); key files below the ramfs on $gnupg: $k"
    for h in "$gnupg" "$moved"; do
        [ -d "$h" ] || continue
        echo "    keyring $h: published key $(gpgh "$h" --list-keys "$P" >/dev/null 2>&1 && echo present || echo absent)," \
            "validity $(gpgh "$h" --with-colons --list-keys "$P" 2>/dev/null | awk -F: '$1 == "pub" { print $2 }' | grep . || echo -)," \
            "secret keys on disk $(find "$h/private-keys-v1.d" -maxdepth 1 -name '*.key' 2>/dev/null | wc -l)" \
            "$(mountpoint -q "$h/private-keys-v1.d" && echo '(a mount: ramfs)' || echo '(not a mount)')"
    done
}
try_install() {
    sed 's/^#\?LocalFileSigLevel.*/LocalFileSigLevel = Required/' /etc/pacman.conf > /root/pacman-req.conf
    pacman -Rdd --noconfirm tzdata >/dev/null 2>&1
    pacman -U --noconfirm --config /root/pacman-req.conf /root/pkg/"$pkgfile" >/tmp/u.out 2>&1
    echo "  pacman -U (LocalFileSigLevel = Required) of a package signed with the published key: exit $?" \
        "($(grep -E "^error|unknown trust|invalid|not trusted|installing" /tmp/u.out | head -2 | tr '\n' ' '))"
}
run() {
    ( . /h/stubs.sh "$1"; post_upgrade 4.3.48-6 4.3.47-1 ) 2>&1 | grep -E 'Removed|Removing|ERROR|error' | sed 's/^/  | /'
    echo "  post_upgrade of $1 done"
}
ramfs() { mount -t ramfs -o noexec,nosuid,nodev,mode=600 tmpfs "$gnupg/private-keys-v1.d"; }
reset() {
    gpgconf --homedir "$gnupg" --kill all 2>/dev/null; gpgconf --homedir "$moved" --kill all 2>/dev/null
    mountpoint -q "$gnupg/private-keys-v1.d" && umount "$gnupg/private-keys-v1.d"
    rm -rf "$gnupg" "$moved"
    cp -a /root/published "$gnupg"
    sed -i '/^GPGDir/d' /etc/pacman.conf
    ramfs
}
set_gpgdir() { sed -i "s|^\[options\]|[options]\nGPGDir = $moved/|" /etc/pacman.conf; }
move_copy() { cp -a "$gnupg" "$moved"; set_gpgdir; }
move_files() {
    mkdir -m 700 "$moved"
    find "$gnupg" -mindepth 1 -maxdepth 1 ! -name private-keys-v1.d -exec mv -t "$moved" {} +
    mkdir -m 700 "$moved/private-keys-v1.d"
    set_gpgdir
}

say "environment: $(pacman -Q pacman gnupg archlinux-keyring | tr '\n' ' ')"
say "a template keyring as the builder makes it: master key generated on disk, then the ramfs over private-keys-v1.d"
rm -rf "$gnupg"
pacman-key --init >/dev/null 2>&1 && pacman-key --populate archlinux >/dev/null 2>&1; echo "  pacman-key --init and --populate archlinux: exit $?"
P=$(gpgh "$gnupg" --with-colons --list-secret-keys pacman@localhost | awk -F: '$1 == "fpr" { print $10; exit }')
echo "  master key, as published with the template: $P"
gpgconf --homedir "$gnupg" --kill all
cp -a "$gnupg" /root/published; chmod 700 /root/published

say "attacker side: a real package signed with that key"
mkdir -p /root/pkg
pacman -Sy >/dev/null 2>&1
pacman -Swdd --noconfirm tzdata >/dev/null 2>&1; echo "  pacman -Sw tzdata: exit $?"
cp /var/cache/pacman/pkg/tzdata-*.pkg.tar.zst /root/pkg/
pkgfile=$(cd /root/pkg && ls tzdata-*.pkg.tar.zst | head -1)
rm -f /root/pkg/"$pkgfile".sig
gpg --homedir /root/published --batch --local-user "$P" --detach-sign --output /root/pkg/"$pkgfile".sig /root/pkg/"$pkgfile"
gpgconf --homedir /root/published --kill all
TREES=${TREES:-main old new}
for tree in $TREES; do
    say "case 1 ($tree): default GPGDir"
    reset
    state before; try_install
    run $tree
    state after; try_install
done

for tree in $TREES; do
    say "case 2 ($tree): GPGDir moved to $moved/ in pacman.conf, keyring copied there in the running template"
    reset; move_copy
    state before; try_install
    run $tree
    state after; try_install
done

for tree in $TREES; do
    say "case 3 ($tree): GPGDir moved to $moved/, keyring files moved there; private-keys-v1.d stays, it is the ramfs mount point"
    reset; move_files
    state before; try_install
    run $tree
    state after; try_install
done

for tree in $TREES; do
    say "case 4 ($tree): GPGDir moved to $moved/, keyring set up from scratch there (it never had the published key)"
    reset
    pacman-key --gpgdir "$moved" --init >/dev/null 2>&1 && pacman-key --gpgdir "$moved" --populate archlinux >/dev/null 2>&1
    set_gpgdir
    state before; try_install
    run $tree
    state after; try_install
    run $tree
    state "second upgrade"
done
sed -i '/^GPGDir/d' /etc/pacman.conf
gpgconf --homedir "$gnupg" --kill all 2>/dev/null; gpgconf --homedir "$moved" --kill all 2>/dev/null
umount "$gnupg/private-keys-v1.d" 2>/dev/null
say end
