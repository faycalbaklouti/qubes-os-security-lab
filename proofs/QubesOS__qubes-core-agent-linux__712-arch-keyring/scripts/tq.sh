#!/bin/bash
gnupg=/etc/pacman.d/gnupg
published=3FF924EEA0351AFC5418560C1EFEB636D53371BA
gpgp() { gpg --homedir "$gnupg" --no-permission-warning --batch "$@"; }
cmd=$1
shift
case $cmd in
versions)
    . /etc/os-release
    echo "$PRETTY_NAME; kernel $(uname -r)"
    pacman -Q qubes-vm-core qubes-vm-repo pacman gnupg archlinux-keyring | tr '\n' ';'; echo
    echo "sha256 of the installed qubes-vm-core scriptlet: $(sha256sum /var/lib/pacman/local/qubes-vm-core-*/install | cut -c1-16)"
    grep private-keys-v1.d /etc/fstab
    ;;
state)
    echo "[$*]"
    echo "  filesystem of private-keys-v1.d: $(df --output=fstype "$gnupg/private-keys-v1.d" | tail -n 1)"
    d=$(mktemp -d); mount --bind "$gnupg" "$d"
    echo "  key files on the root volume below it: $(find "$d/private-keys-v1.d" -name '*.key' -printf '%f ' | grep . || echo none)"
    echo "  that directory: $(stat -c 'mode %a' "$d/private-keys-v1.d"), $(lsattr -d "$d/private-keys-v1.d" 2>/dev/null | cut -d' ' -f1)"
    umount "$d"; rmdir "$d"
    echo "  key files in the ramfs: $(find "$gnupg/private-keys-v1.d" -name '*.key' | wc -l)"
    echo "  master keys (pacman@localhost) in the keyring: $(gpgp --with-colons --list-keys pacman@localhost 2>/dev/null | grep -c '^pub')"
    echo "  published key $published in the keyring: $(gpgp --list-keys "$published" >/dev/null 2>&1 && echo yes || echo no); its ownertrust entry: $(gpgp --export-ownertrust 2>/dev/null | grep -c "^$published:")"
    echo "  keys with full or ultimate validity: $(gpgp --with-colons --list-keys 2>/dev/null | grep -c -E '^pub:[fu]:')"
    if [ -e /root/handkey.fpr ]; then
        echo "  hand-added key: $(gpgp --with-colons --list-keys "$(cat /root/handkey.fpr)" 2>/dev/null | awk -F: '$1 == "pub" { print "present, validity " $2 }' | grep . || echo absent)"
    fi
    ;;
verify)
    pacman-key --verify "$1" >/tmp/verify.out 2>&1; rc=$?
    echo "  pacman-key --verify ${1##*/}: exit $rc  ($(grep -E 'Good signature|BAD|No public key|not valid|unknown trust|ERROR' /tmp/verify.out | head -2 | tr '\n' ' '))"
    ;;
testpkg)
    pacman -R --noconfirm published-key-test >/dev/null 2>&1
    rm -f /var/cache/pacman/pkg/published-key-test-*
    pacman --config /root/pacman-test.conf -Sy --noconfirm published-key-test >/tmp/testpkg.out 2>&1; rc=$?
    echo "  pacman -Sy published-key-test (repository signed with the published key, SigLevel = Required): exit $rc"
    grep -E '^error|invalid|unknown trust|installing published-key-test|corrupted' /tmp/testpkg.out | head -4 | sed 's/^/    /'
    echo "  marker file: $(cat /usr/share/published-key-test/marker 2>/dev/null || echo absent)"
    ;;
realpkg)
    pacman -Sy >/tmp/sy.out 2>&1; echo "  pacman -Sy (Arch mirrors and the Qubes repository, through the updates proxy): exit $?"
    rm -rf /var/cache/pacman/rccal; mkdir -p /var/cache/pacman/rccal
    pacman -Swdd --noconfirm --cachedir /var/cache/pacman/rccal tzdata qubes-vm-utils >/tmp/sw.out 2>&1; rc=$?
    echo "  pacman -Swdd tzdata qubes-vm-utils (download and signature check): exit $rc  ($(grep -E '^error|invalid|unknown trust|corrupted' /tmp/sw.out | head -2 | tr '\n' ' '))"
    ls /var/cache/pacman/rccal | grep -v '\.sig$' | sed 's/^/    /'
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
    pacman-key --add /root/handkey.pub >/dev/null 2>&1
    fpr=$(gpg --batch --with-colons --show-keys /root/handkey.pub | grep ^fpr: | head -1 | cut -d : -f 10)
    pacman-key --lsign-key "$fpr" >/dev/null 2>&1; echo "  pacman-key --init, --add, --lsign-key $fpr: exit $?"
    echo "$fpr" > /root/handkey.fpr
    ;;
localrepo)
    rm -rf /srv/localrepo; mkdir -p /srv/localrepo
    cp "$1"/*.pkg.tar.zst /srv/localrepo/
    repo-add -q /srv/localrepo/testbuild.db.tar.gz /srv/localrepo/*.pkg.tar.zst >/dev/null 2>&1; echo "  repo-add (local repository with the built qubes-vm packages, unsigned): exit $?"
    grep -q '^\[testbuild\]' /etc/pacman.conf || sed -i '0,/^\[core\]/s//[testbuild]\nSigLevel = Optional TrustAll\nServer = file:\/\/\/srv\/localrepo\n\n[core]/' /etc/pacman.conf
    grep -n -A2 '^\[testbuild\]' /etc/pacman.conf | sed 's/^/    /'
    ;;
together)
    echo "  pacman -Sy archlinux-keyring testbuild/qubes-vm-core testbuild/qubes-vm-networking testbuild/qubes-vm-passwordless-root"
    pacman -Sy --noconfirm archlinux-keyring testbuild/qubes-vm-core testbuild/qubes-vm-networking testbuild/qubes-vm-passwordless-root > /tmp/together.out 2>&1; rc=$?
    grep -E '^(upgrading|installing|error|warning)|^==> (ERROR|Generating|Appending|Locally|Importing|Disabling|Updating)|Removed pacman master key|Removing pacman master key|There is no secret key' /tmp/together.out | sed 's/^/  | /'
    echo "  pacman -Sy exit: $rc"
    ;;
fullupgrade)
    echo "  packages installed: $(pacman -Q | wc -l); out of date: $(pacman -Qu 2>/dev/null | wc -l)"
    for try in 1 2 3 4; do
        timeout 2700 pacman -Syu --noconfirm --disable-download-timeout > /tmp/full.out 2>&1; rc=$?
        grep -q 'failed to synchronize all databases' /tmp/full.out || break
        echo "  try $try: the package databases could not be downloaded ($(grep -m1 'failed retrieving file' /tmp/full.out)); trying again"
        sleep 60
    done
    echo "  pacman -Syu exit: $rc ($(grep -c '^upgrading ' /tmp/full.out) packages upgraded, $(grep -c '^installing ' /tmp/full.out) installed)"
    grep -E '^error|^warning: .*(signature|key|trust)|invalid or corrupted|unknown trust|Removed pacman master key|Removing pacman master key' /tmp/full.out | head -8 | sed 's/^/  | /'
    echo "  out of date afterwards: $(pacman -Qu 2>/dev/null | wc -l)"
    pacman -Q qubes-vm-core archlinux-keyring pacman | tr '\n' ';'; echo
    ;;
nonroot)
    echo "  [$*] trust database: $(gpg --homedir "$gnupg" --batch --no-auto-check-trustdb --with-colons --list-keys 2>/dev/null | grep ^tru: | cut -d: -f1-3)"
    runuser -u user -- pacman-key -l >/dev/null 2>/tmp/l.err; echo "  [$*] pacman-key -l as user: exit $? ($(grep -m1 -i -E 'fatal|error' /tmp/l.err))"
    ;;
esac
