#!/bin/bash
set -u
scriptlet=$1
func=$2
gnupg=/etc/pacman.d/gnupg
published=${PUBLISHED:-3FF924EEA0351AFC5418560C1EFEB636D53371BA}
qrel=${QREL:-r4.3}
fetch_pkgs=${FETCH_PKGS:-tzdata qubes-vm-utils}

say() { printf '\n### %s\n' "$*"; }
gpgp() { gpg --homedir "$gnupg" --batch "$@"; }
state() {
    local d
    echo "[$1]"
    echo "  filesystem of private-keys-v1.d: $(df --output=fstype "$gnupg/private-keys-v1.d" | tail -n 1)"
    d=$(mktemp -d); mount --bind "$gnupg" "$d"
    echo "  key files on the root volume below it: $(find "$d/private-keys-v1.d" -name '*.key' | wc -l)"
    umount "$d"; rmdir "$d"
    echo "  key files visible in private-keys-v1.d: $(find "$gnupg/private-keys-v1.d" -name '*.key' 2>/dev/null | wc -l)"
    echo "  master keys (pacman@localhost) in the keyring: $(gpgp --with-colons --list-keys pacman@localhost 2>/dev/null | grep -c '^pub')"
    echo "  published key in the keyring: $(gpgp --list-keys "$published" >/dev/null 2>&1 && echo yes || echo no); its ownertrust entry: $(gpgp --export-ownertrust 2>/dev/null | grep -c "^$published:")"
    echo "  keys with full or ultimate validity: $(gpgp --with-colons --list-keys 2>/dev/null | grep -c -E '^pub:[fu]:')"
    if [ -e /root/handkey.fpr ]; then
        echo "  hand-added key: $(gpgp --with-colons --list-keys "$(cat /root/handkey.fpr)" 2>/dev/null | awk -F: '$1 == "pub" { print "present, validity " $2 }' | grep . || echo absent)"
    fi
}
verify() {
    local rc
    pacman-key --verify "$1" >/tmp/verify.out 2>&1; rc=$?
    echo "  pacman-key --verify ${1##*/}: exit $rc  ($(grep -E 'Good signature|BAD|No public key|not valid|unknown trust|ERROR' /tmp/verify.out | head -2 | tr '\n' ' '))"
}
fetch() {
    local rc
    rm -rf /var/cache/pacman/harness; mkdir -p /var/cache/pacman/harness
    pacman -Swdd --noconfirm --cachedir /var/cache/pacman/harness $fetch_pkgs >/tmp/fetch.out 2>&1; rc=$?
    echo "  pacman -Swdd $fetch_pkgs (download and signature check by pacman): exit $rc  ($(grep -E 'error|invalid|corrupted|unknown trust' /tmp/fetch.out | head -2 | tr '\n' ' '))"
}
run() { ( . "$scriptlet"; "$func" ) 2>&1 | sed 's/^/  | /'; echo "  $func exit: ${PIPESTATUS[0]}"; }
ramfs() { mount -t ramfs -o noexec,nosuid,nodev,mode=600 tmpfs "$gnupg/private-keys-v1.d"; }
unramfs() { gpgconf --homedir "$gnupg" --kill all; umount "$gnupg/private-keys-v1.d"; }
fresh() {
    mountpoint -q "$gnupg/private-keys-v1.d" && unramfs
    chattr -i "$gnupg/private-keys-v1.d" 2>/dev/null
    rm -rf "$gnupg" /usr/share/pacman/keyrings /root/handkey.fpr
    cp -a /tpl/pacman.d/gnupg "$gnupg"; chown -R root:root "$gnupg"
    cp -a /tpl/keyrings /usr/share/pacman/keyrings; chown -R root:root /usr/share/pacman/keyrings
    rm -f "$gnupg"/S.gpg-agent*
}

say "environment: $(pacman -Q pacman gnupg archlinux-keyring | tr '\n' ' ')"
say "the attacker's side: a signature made with the key file taken from the template package"
att=/root/attacker; rm -rf "$att"; cp -a /tpl/pacman.d/gnupg "$att"; chown -R root:root "$att"; chmod 700 "$att"
echo forged > /root/forged.pkg.tar.zst
gpg --homedir "$att" --batch --yes --local-user "$published" --detach-sign --output /root/forged.pkg.tar.zst.sig /root/forged.pkg.tar.zst 2>&1 | tail -1
gpgconf --homedir "$att" --kill all
say "a key pair the user of the template adds by hand"
hand=/root/hand; rm -rf "$hand"; mkdir -m 700 "$hand"
gpg --homedir "$hand" --batch --passphrase '' --quick-generate-key 'Hand Added Repo <repo@example.org>' ed25519 sign never 2>/dev/null
gpg --homedir "$hand" --batch --export --output /root/handkey.pub
echo handpkg > /root/hand.pkg.tar.zst
gpg --homedir "$hand" --batch --yes --detach-sign --output /root/hand.pkg.tar.zst.sig /root/hand.pkg.tar.zst
handfpr=$(gpg --homedir "$hand" --batch --with-colons --list-keys | grep ^fpr: | head -1 | cut -d : -f 10)
gpgconf --homedir "$hand" --kill all
echo "  $handfpr"

fresh
say "package databases (Arch mirrors and the Qubes repository of the template)"
say "template keyring: published key $published, Qubes repository $qrel"
printf '[qubes-%s-current]\nServer = https://archlinux.qubes-os.org/%s/current/vm/archlinux/pkgs\n' "$qrel" "$qrel" >> /etc/pacman.conf
pacman -Sy >/tmp/sy.out 2>&1; echo "  pacman -Sy: exit $?"

say "case 1: no ramfs over private-keys-v1.d (a build chroot)"
state before; run; state after

say "case 2: a tmpfs instead of the ramfs"
mount -t tmpfs tmpfs "$gnupg/private-keys-v1.d"
state before; run; state after
umount "$gnupg/private-keys-v1.d"

say "case 3: the published template when it runs (ramfs mounted, key file on the root volume)"
fresh; ramfs
state before; verify /root/forged.pkg.tar.zst.sig; fetch
run
state after; verify /root/forged.pkg.tar.zst.sig; fetch

say "case 4: run again"
before=$(cat "$gnupg/pubring.gpg" "$gnupg"/private-keys-v1.d/*.key | sha256sum)
run
[ "$before" = "$(cat "$gnupg/pubring.gpg" "$gnupg"/private-keys-v1.d/*.key | sha256sum)" ] && echo "  keyring and ramfs key unchanged" || echo "  CHANGED"

say "case 5: after a restart (ramfs empty again)"
unramfs; ramfs
run
state after; verify /root/forged.pkg.tar.zst.sig; fetch

say "case 6: the user created a master key in this boot and added a key by hand before the upgrade"
fresh; ramfs
pacman-key --init >/dev/null 2>&1
pacman-key --add /root/handkey.pub >/dev/null 2>&1; pacman-key --lsign-key "$handfpr" >/dev/null 2>&1
echo "$handfpr" > /root/handkey.fpr
state before; verify /root/forged.pkg.tar.zst.sig; verify /root/hand.pkg.tar.zst.sig
run
state after; verify /root/forged.pkg.tar.zst.sig; verify /root/hand.pkg.tar.zst.sig; fetch
unramfs; ramfs
state "after a restart"; verify /root/hand.pkg.tar.zst.sig; fetch

say "case 7: a clean system (directory with README, mode 0000, immutable, under the ramfs)"
fresh
rm -f "$gnupg"/private-keys-v1.d/*.key; echo readme > "$gnupg/private-keys-v1.d/README"
chmod 0000 "$gnupg/private-keys-v1.d"; chattr +i "$gnupg/private-keys-v1.d" 2>/dev/null || echo "  (chattr +i not possible on this filesystem)"
ramfs
before=$(sha256sum "$gnupg/pubring.gpg" "$gnupg/trustdb.gpg" | sha256sum)
run
[ "$before" = "$(sha256sum "$gnupg/pubring.gpg" "$gnupg/trustdb.gpg" | sha256sum)" ] && echo "  keyring unchanged" || echo "  CHANGED"
unramfs; chattr -i "$gnupg/private-keys-v1.d" 2>/dev/null

say "case 8: the keyring package runs pacman-key --populate before the repair, and after it"
fresh; ramfs
pacman-key --populate archlinux >/tmp/pop.out 2>&1; echo "  pacman-key --populate archlinux before the repair: exit $?  ($(grep -m1 ERROR /tmp/pop.out))"
run >/dev/null
pacman-key --populate archlinux >/tmp/pop.out 2>&1; echo "  pacman-key --populate archlinux after the repair: exit $?"
state after; fetch
unramfs

say "case 9: pacman-key --populate fails during the repair (a stand-in that exits 1), then a normal run"
fresh; ramfs
mkdir -p /root/fake
printf '#!/bin/sh\ncase "$*" in *--populate*) echo "stand-in pacman-key: populate fails" >&2; exit 1;; esac\nexec /usr/bin/pacman-key "$@"\n' > /root/fake/pacman-key
chmod +x /root/fake/pacman-key
( PATH=/root/fake:$PATH; . "$scriptlet"; "$func" ) 2>&1 | grep -v -E '^(==>|  ->|gpg:)' | sed 's/^/  | /'
state "after the failed run"; verify /root/forged.pkg.tar.zst.sig; fetch
run | grep -v -E '\| (==>|  ->|gpg:)'
state "after a normal run"; verify /root/forged.pkg.tar.zst.sig; fetch
unramfs

say "case 10: right after the upgrade, before any other gpg call: trust database state and pacman-key as a normal user"
id tester >/dev/null 2>&1 || useradd -m tester
for arm in stock patched; do
    fresh; ramfs
    if [ $arm = patched ]; then run | grep -E "Removed|Removing" ; fi
    echo "  [$arm] trust database: $(gpg --homedir "$gnupg" --batch --no-auto-check-trustdb --with-colons --list-keys 2>/dev/null | grep ^tru: | cut -d: -f1-3)"
    su tester -s /bin/sh -c "pacman-key -l >/dev/null 2>/tmp/l.err"; echo "  [$arm] pacman-key -l as a normal user: exit $? ($(grep -m1 -i -E "fatal|error" /tmp/l.err))"
    su tester -s /bin/sh -c "pacman-key -f $published >/dev/null 2>/tmp/f.err"; echo "  [$arm] pacman-key -f as a normal user: exit $? ($(grep -m1 -i -E "fatal|error" /tmp/f.err))"
    unramfs
done

say "case 11: the user added a key by hand in an earlier boot (its master key is no longer in the ramfs)"
fresh; ramfs
pacman-key --init >/dev/null 2>&1
pacman-key --add /root/handkey.pub >/dev/null 2>&1; pacman-key --lsign-key "$handfpr" >/dev/null 2>&1
echo "$handfpr" > /root/handkey.fpr
unramfs; ramfs
state before; verify /root/forged.pkg.tar.zst.sig; verify /root/hand.pkg.tar.zst.sig
run
state after; verify /root/forged.pkg.tar.zst.sig; verify /root/hand.pkg.tar.zst.sig; fetch
unramfs
say "end"
