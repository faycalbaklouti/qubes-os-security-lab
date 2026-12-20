#!/bin/bash
# In-qube helper for the live arms of QubesOS/qubes-core-agent-linux#712: reads the state of the ramfs, the key file below
# it and the keyring that pacman.conf names, and runs the pacman checks. Run as root inside the template or an app qube.
ramfs_dir=/etc/pacman.d/gnupg
moved=/var/lib/pacman-gnupg
published=3FF924EEA0351AFC5418560C1EFEB636D53371BA
ignore=xorg-server,xorg-server-common,xf86-input-libinput
gpgh() { local h=$1; shift; gpg --homedir "$h" --no-permission-warning --batch "$@"; }
keyring_line() {
    local h=$1 v
    v=$(gpgh "$h" --with-colons --list-keys "$published" 2>/dev/null | awk -F: '$1 == "pub" { print $2 }')
    echo "published key $( [ -n "$v" ] && echo "present, validity $v" || echo absent);" \
        "ownertrust entry: $(gpgh "$h" --export-ownertrust 2>/dev/null | grep -c "^$published:");" \
        "master keys (pacman@localhost): $(gpgh "$h" --with-colons --list-keys pacman@localhost 2>/dev/null | grep -c '^pub');" \
        "keys with full or ultimate validity: $(gpgh "$h" --with-colons --list-keys 2>/dev/null | grep -c -E '^pub:[fu]:')"
}
cmd=$1
shift
case $cmd in
versions)
    . /etc/os-release
    echo "$PRETTY_NAME; kernel $(uname -r); qube boot_id $(cat /proc/sys/kernel/random/boot_id)"
    pacman -Q qubes-vm-core qubes-vm-repo pacman gnupg archlinux-keyring | tr '\n' ';'; echo
    echo "sha256 of the installed qubes-vm-core scriptlet: $(sha256sum /var/lib/pacman/local/qubes-vm-core-*/install | cut -d' ' -f1)"
    grep private-keys-v1.d /etc/fstab
    ;;
state)
    gpgdir=$(pacman-conf GPGDir)
    echo "[$*]"
    echo "  GPGDir in pacman.conf: $gpgdir"
    echo "  filesystem of $ramfs_dir/private-keys-v1.d: $(df --output=fstype "$ramfs_dir/private-keys-v1.d" | tail -n 1)"
    d=$(mktemp -d); mount --bind "$ramfs_dir" "$d"
    echo "  key files on the root volume below it: $(find "$d/private-keys-v1.d" -name '*.key' -printf '%f ' | grep . || echo none)"
    umount "$d"; rmdir "$d"
    echo "  pacman's keyring: $(keyring_line "$gpgdir")"
    if [ "${gpgdir%/}" != "$ramfs_dir" ]; then
        echo "  secret key files in $gpgdir/private-keys-v1.d: $(find "$gpgdir/private-keys-v1.d" -name '*.key' | wc -l)," \
            "filesystem $(df --output=fstype "$gpgdir/private-keys-v1.d" | tail -n 1)"
        echo "  the old keyring in $ramfs_dir, no longer used by pacman: $(keyring_line "$ramfs_dir")"
    fi
    if [ -e /root/handkey.fpr ]; then
        echo "  hand-added key: $(gpgh "$gpgdir" --with-colons --list-keys "$(cat /root/handkey.fpr)" 2>/dev/null | awk -F: '$1 == "pub" { print "present, validity " $2 }' | grep . || echo absent)"
    fi
    ;;
movegpgdir)
    case $1 in
    copy) cp -a "$ramfs_dir" "$moved" ;;
    files)
        mkdir -m 700 "$moved"
        find "$ramfs_dir" -mindepth 1 -maxdepth 1 ! -name private-keys-v1.d -exec mv -t "$moved" {} +
        mkdir -m 700 "$moved/private-keys-v1.d"
        ;;
    esac
    sed -i "s|^\[options\]|[options]\nGPGDir = $moved/|" /etc/pacman.conf
    echo "  keyring $1 to $moved; pacman.conf: $(grep -n '^GPGDir' /etc/pacman.conf); pacman-conf GPGDir: $(pacman-conf GPGDir)"
    ;;
verify)
    pacman-key --verify "$1" >/tmp/verify.out 2>&1; rc=$?
    echo "  pacman-key --verify ${1##*/}: exit $rc  ($(grep -E 'Good signature|BAD|No public key|not valid|unknown trust|ERROR' /tmp/verify.out | head -2 | tr '\n' ' '))"
    ;;
testpkg)
    printf '[options]\nArchitecture = auto\nSigLevel = Required\nGPGDir = %s\n\n[testrepo]\nSigLevel = Required\nServer = file:///root/testrepo\n' \
        "$(pacman-conf GPGDir)" > /root/pacman-test.conf
    pacman -R --noconfirm published-key-test >/dev/null 2>&1
    rm -f /var/cache/pacman/pkg/published-key-test-*
    pacman --config /root/pacman-test.conf -Sy --noconfirm published-key-test >/tmp/testpkg.out 2>&1; rc=$?
    echo "  pacman -Sy published-key-test (repository signed with the published key, SigLevel = Required, GPGDir $(pacman-conf GPGDir)): exit $rc"
    grep -E '^error|invalid|unknown trust|installing published-key-test|corrupted' /tmp/testpkg.out | head -4 | sed 's/^/    /'
    echo "  marker file: $(cat /usr/share/published-key-test/marker 2>/dev/null || echo absent)"
    ;;
mirror)
    echo "Server = file:///srv/mirror/repo" > /etc/pacman.d/mirrorlist
    sed -i --follow-symlinks 's|^Server = .*|Server = file:///srv/mirror/repo|' /etc/pacman.d/90-qubes-current.conf
    echo "  pacman servers: $(grep -h ^Server /etc/pacman.d/mirrorlist /etc/pacman.d/90-qubes-current.conf | sort -u | tr '\n' ' ')"
    (cd /srv/mirror/repo && sha256sum ./*.db | cut -c1-16,64- | tr '\n' ' '); echo
    ;;
realpkg)
    pacman -Sy >/tmp/sy.out 2>&1; echo "  pacman -Sy (copy of today's Arch and Qubes repositories): exit $?"
    rm -rf /var/cache/pacman/r712; mkdir -p /var/cache/pacman/r712
    pacman -Swdd --noconfirm --cachedir /var/cache/pacman/r712 tzdata qubes-vm-utils >/tmp/sw.out 2>&1; rc=$?
    echo "  pacman -Swdd tzdata qubes-vm-utils (download and signature check): exit $rc  ($(grep -E '^error|invalid|unknown trust|corrupted' /tmp/sw.out | head -2 | tr '\n' ' '))"
    ls /var/cache/pacman/r712 | grep -v '\.sig$' | sed 's/^/    /'
    ;;
upgrade)
    cd "$1" || exit 1
    list=""
    for f in *.pkg.tar.zst; do n=$(pacman -Qp "$f" | cut -d' ' -f1); pacman -Q "$n" >/dev/null 2>&1 && list="$list $f"; done
    echo "  pacman -U$list"
    pacman -U --noconfirm $list > /tmp/upgrade.out 2>&1; rc=$?
    grep -v -E '^\(|^$|^::|^Packages|^Total|^Net|^loading|^resolving|^looking|^checking' /tmp/upgrade.out | sed 's/^/  | /'
    echo "  pacman -U exit: $rc"
    ;;
handkey)
    pacman-key --init >/dev/null 2>&1
    pacman-key --add /root/in/handkey.pub >/dev/null 2>&1
    fpr=$(gpg --batch --with-colons --show-keys /root/in/handkey.pub | grep ^fpr: | head -1 | cut -d : -f 10)
    pacman-key --lsign-key "$fpr" >/dev/null 2>&1; echo "  pacman-key --init, --add, --lsign-key $fpr: exit $?"
    echo "$fpr" > /root/handkey.fpr
    ;;
fullupgrade)
    echo "  packages installed: $(pacman -Q | wc -l); out of date: $(pacman -Qu 2>/dev/null | wc -l)"
    pacman -Syu --noconfirm --ignore "$ignore" > /tmp/full.out 2>&1; rc=$?
    echo "  pacman -Syu --ignore $ignore exit: $rc ($(grep -c '^upgrading ' /tmp/full.out) packages upgraded, $(grep -c '^installing ' /tmp/full.out) installed)"
    grep -E '^error|^warning: .*(signature|key|trust)|invalid or corrupted|unknown trust|Removed pacman master key|Removing pacman master key|checking package integrity|^:: Proceed' /tmp/full.out | head -8 | sed 's/^/  | /'
    echo "  out of date afterwards: $(pacman -Qu 2>/dev/null | tr '\n' ' ')"
    pacman -Q qubes-vm-core archlinux-keyring pacman linux 2>/dev/null | tr '\n' ';'; echo
    ;;
install)
    pacman -S --noconfirm "$@" > /tmp/install.out 2>&1; rc=$?
    echo "  pacman -S $*: exit $rc"
    grep -E '^error|invalid|unknown trust|corrupted|^installing ' /tmp/install.out | head -6 | sed 's/^/  | /'
    pacman -Q "$@" 2>&1 | tr '\n' ';'; echo
    ;;
nonroot)
    runuser -u user -- pacman-key -l >/dev/null 2>/tmp/l.err; echo "  [$*] pacman-key -l as user: exit $? ($(grep -m1 -i -E 'fatal|error' /tmp/l.err))"
    ;;
esac
