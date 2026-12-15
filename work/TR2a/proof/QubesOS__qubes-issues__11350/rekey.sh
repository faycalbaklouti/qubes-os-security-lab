#!/bin/bash
# The re-key commands from the first comment on qubes-issues#11350, verbatim, except the final
# "pacman -Syu" (this template has no network in the test).
set -x
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
if mountpoint -q /etc/pacman.d/gnupg/private-keys-v1.d; then
    umount /etc/pacman.d/gnupg/private-keys-v1.d
fi
chattr -R -i /etc/pacman.d/gnupg/private-keys-v1.d 2>/dev/null || true
shred -u /etc/pacman.d/gnupg/private-keys-v1.d/*.key 2>/dev/null || true
rm -rf /etc/pacman.d/gnupg

install -d -m 0755 /etc/pacman.d/gnupg
install -d -m 0000 /etc/pacman.d/gnupg/private-keys-v1.d
chattr +i /etc/pacman.d/gnupg/private-keys-v1.d
lsattr -d /etc/pacman.d/gnupg/private-keys-v1.d    # confirm 'i' flag on disk
mount /etc/pacman.d/gnupg/private-keys-v1.d        # mount ramfs from /etc/fstab

pacman-key --init
pacman-key --add /usr/share/pacman/keyrings/qubesos-vm.gpg
pacman-key --populate archlinux qubesos-vm
gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null || true
