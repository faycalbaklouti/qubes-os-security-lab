#!/bin/bash
set -u
D=/root/e2e/ARCH-XORG26-20261218
C=e2e-archxorg26-inspect
echo "== $(date -u +%FT%TZ) $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-clone archlinux $C > /dev/null && echo "cloned $C"
timeout 300 qvm-start $C && echo "started"
R() { timeout 300 qvm-run -p -u root $C "$1"; }
R 'cat /etc/pacman.conf | grep -v "^#" | grep -v "^$"; echo ---; ls -la /etc/pacman.d/; echo ---; for f in /etc/pacman.d/*.conf; do echo "## $f"; cat $f; done; echo "## mirrorlist"; grep -v "^#" /etc/pacman.d/mirrorlist | grep -v "^$" | head -5'
echo "== packages"
R 'pacman -Q | wc -l; pacman -Q xorg-server xorg-server-common xf86-input-libinput xf86-video-dummy qubes-vm-gui qubes-vm-core qubes-vm-gui-common pipewire-qubes qubes-vm-pulseaudio qubes-libvchan-xen pipewire libpulse xorg-xinit 2>&1; pacman -Qi xorg-server | grep -E "^(Version|Provides|Install Date)"; pacman -Qi qubes-vm-gui | grep -E "^(Version|Depends On)"; pacman -Qq | grep -E "^xf86-|^xorg-" | tr "\n" " "'
echo "== Xorg log (stock)"
R 'grep -E "X.Org X Server|LoadModule|Loading /usr/lib/xorg/modules/(drivers|input)|compiled for|ABI class|dummyqbs|qubes\(|\(EE\)" /var/log/Xorg.0.log | head -40'
echo "== local db tarball"
R 'tar -C /var/lib/pacman -czf - local' > $D/template-localdb.tar.gz
ls -la $D/template-localdb.tar.gz
R 'pacman -Qq' > $D/template-pkglist.txt; wc -l $D/template-pkglist.txt
R 'df -h / /rw | tail -2'
timeout 300 qvm-shutdown --wait $C && echo "shut down"
