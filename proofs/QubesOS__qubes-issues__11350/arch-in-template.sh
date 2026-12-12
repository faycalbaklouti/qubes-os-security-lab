#!/bin/bash
# Runs as root inside the installed archlinux TemplateVM. Usage: arch-in-template.sh before|after
# Repo /var/tmp/tr2a/repo: tr2a.db and tr2a-leaked-key-test signed with the key copied out of the
# public template RPM; tr2a-unrelated-key-test signed with an unrelated key.
P=$1
C=/etc/pacman-tr2a.conf
say(){ echo; echo "# $*"; }
say "[$P] the issue's check (disk beneath the ramfs mount)"
echo '$ mkdir /mnt/r && mount --bind / /mnt/r'
mkdir /mnt/r && mount --bind / /mnt/r
echo '$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls'
find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
echo '$ lsattr -d /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d; stat -c "%a %U" ...'
lsattr -d /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d; stat -c '%a %U' /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d
umount /mnt/r && rmdir /mnt/r
say "[$P] runtime view"
echo '$ findmnt /etc/pacman.d/gnupg/private-keys-v1.d'
findmnt /etc/pacman.d/gnupg/private-keys-v1.d
echo '$ pacman-key --finger pacman@localhost'
pacman-key --finger pacman@localhost 2>&1 | grep -v '^gpg: checking\|^gpg: marginals\|^gpg: depth'
say "[$P] install from a local repo with SigLevel = Required"
if [ ! -f $C ]; then
  sed -n '/^\[options\]/,/^\[core\]/p' /etc/pacman.conf | grep -v '^\[core\]' > $C
  printf '\n[tr2a]\nSigLevel = Required\nServer = file:///var/tmp/tr2a/repo\n' >> $C
fi
grep -E '^\[|^SigLevel|^Server' $C
pacman -Q tr2a-leaked-key-test >/dev/null 2>&1 && pacman -R --noconfirm tr2a-leaked-key-test >/dev/null
echo '$ pacman --config /etc/pacman-tr2a.conf -Sy'
pacman --config $C -Sy 2>&1; echo "rc=$?"
echo '$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test'
pacman --config $C -S --noconfirm tr2a-leaked-key-test 2>&1 | grep -v '^:: Proceed\|^$\|^Total Installed\|^Net Upgrade'; echo "rc=${PIPESTATUS[0]}"
echo '$ cat /usr/share/tr2a/leaked'; cat /usr/share/tr2a/leaked 2>&1
echo '$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-unrelated-key-test'
pacman --config $C -S --noconfirm tr2a-unrelated-key-test 2>&1 | grep -v '^:: Proceed\|^$\|^Total Installed\|^Net Upgrade'; echo "rc=${PIPESTATUS[0]}"
say "[$P] regression: an official Arch package signature still verifies"
echo '$ pacman-key --verify /var/tmp/tr2a/official/which-2.25-1-x86_64.pkg.tar.zst.sig'
pacman-key --verify /var/tmp/tr2a/official/which-2.25-1-x86_64.pkg.tar.zst.sig 2>&1 | grep -E 'Good signature|BAD|not|unknown|trust|valid|==>' ; echo "rc=${PIPESTATUS[0]}"
echo '$ pacman-key --list-keys | grep -c "^pub"'; pacman-key --list-keys 2>/dev/null | grep -c '^pub'
echo '$ pacman-key --list-keys qubes'; pacman-key --list-keys 2>/dev/null | grep -B1 -A1 -i 'qubes' | head -6
