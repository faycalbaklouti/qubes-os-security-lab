#!/bin/bash
set -u
C=arch-probe
D=/root/e2e/run
echo "== probe of a clone of arch-published on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-check $C >/dev/null 2>&1 || timeout 900 qvm-clone -q arch-published $C; echo "clone rc=$?"
timeout 300 qvm-start $C; echo "start rc=$?"
R() { timeout 600 qvm-run -p -u root "$C" "$1"; }
R 'echo "qube boot_id $(cat /proc/sys/kernel/random/boot_id)"; pacman -Q qubes-vm-core qubes-vm-qrexec qubes-vm-utils qubes-vm-repo qubes-vm-gui pacman gnupg archlinux-keyring | tr "\n" ";"; echo; echo "scriptlet sha256: $(sha256sum /var/lib/pacman/local/qubes-vm-core-*/install | cut -d" " -f1)"; grep private-keys /etc/fstab; echo "fs: $(df --output=fstype /etc/pacman.d/gnupg/private-keys-v1.d | tail -1)"; d=$(mktemp -d); mount --bind /etc/pacman.d/gnupg $d; echo "key files below the ramfs: $(ls $d/private-keys-v1.d/ | tr "\n" " ")"; umount $d; rmdir $d; echo "GPGDir: $(pacman-conf GPGDir)"; gpg --homedir /etc/pacman.d/gnupg --no-permission-warning --batch --with-colons --with-keygrip --list-keys pacman@localhost 2>/dev/null | grep -E "^(pub|fpr|grp)"; pacman -Q | wc -l; grep -E "^(SigLevel|LocalFileSigLevel|Architecture|IgnorePkg|Include|\[)" /etc/pacman.conf; for f in /etc/pacman.d/*.conf; do echo "== $f"; grep -v "^#" $f | grep .; done; head -3 /etc/pacman.d/mirrorlist'
R 'tar -C /var/lib/pacman -czf - local' > $D/localdb.tar.gz; echo "localdb bytes $(stat -c %s $D/localdb.tar.gz)"
R 'tar -C /etc -cf - pacman.conf pacman.d/mirrorlist $(cd /etc && ls pacman.d/*.conf*)' > $D/etc-pacman.tar; echo "etc bytes $(stat -c %s $D/etc-pacman.tar)"
timeout 300 qvm-shutdown --wait $C; echo "shutdown rc=$?"
timeout 300 qvm-remove -f $C; echo "remove rc=$?"
qvm-check $C 2>&1
echo "== done $(date -u +%FT%TZ)"
