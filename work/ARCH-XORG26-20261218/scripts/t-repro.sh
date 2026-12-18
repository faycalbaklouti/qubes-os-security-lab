#!/bin/bash
C=e2e-archxorg26-repro
set -u
D=/root/e2e/ARCH-XORG26-20261218
R() { timeout 1800 qvm-run -p -u root "$C" "$1"; }
hdr() { echo; echo "######## $1 ($(date -u +%FT%TZ))"; }
use_snapshot() {
  R 'cp -a /etc/pacman.d/mirrorlist /root/mirrorlist.stock
cp -a /etc/pacman.d/90-qubes-current.conf.disabled /root/90-qubes-current.conf.stock
echo "Server = file:///srv/mirror/repo" > /etc/pacman.d/mirrorlist
sed -i "s|^Server = .*|Server = file:///srv/mirror/repo|" /etc/pacman.d/90-qubes-current.conf.disabled
echo "pacman servers now: $(grep -h ^Server /etc/pacman.d/mirrorlist /etc/pacman.d/90-qubes-current.conf)"'
}
restore_servers() {
  R 'cp -a /root/mirrorlist.stock /etc/pacman.d/mirrorlist; cp -a /root/90-qubes-current.conf.stock /etc/pacman.d/90-qubes-current.conf.disabled; rm -f /etc/pacman.d/80-qubes-test.conf; echo "servers restored: $(grep -h ^Server /etc/pacman.d/mirrorlist /etc/pacman.d/90-qubes-current.conf | head -2 | tr "\n" " ")"'
}
versions() { R 'pacman -Q xorg-server xorg-server-common xf86-input-libinput qubes-vm-gui qubes-vm-core 2>&1'; }
restart_and_xorg() {
  timeout 300 qvm-shutdown --wait "$C" && echo "shut down"
  timeout 600 qvm-start "$C"; echo "qvm-start rc=$?"
  sleep 20
  R 'echo "boot: $(cat /proc/sys/kernel/random/boot_id)"; grep -E "X.Org X Server|Loading /usr/lib/xorg/modules/drivers/(dummyqbs|qubes)_drv|compiled for|ABI class: X.Org (Video|XInput)|\\(EE\\)|Fatal server error|no screens found" /var/log/Xorg.0.log | head -30; echo "qubes-gui-agent: $(systemctl is-active qubes-gui-agent)"'
}

echo "== $C on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
use_snapshot
hdr "1. stock template up to date on 17 Dec: pacman -Syu against the 18 Dec repositories"
versions
R 'pacman -Syu --noconfirm; echo "pacman rc=$?"'
hdr "2. workaround candidate: IgnorePkg = xorg-server xorg-server-common"
R 'sed -i "s/^\\[options\\]$/[options]\\nIgnorePkg = xorg-server xorg-server-common/" /etc/pacman.conf; grep -n "^IgnorePkg" /etc/pacman.conf; pacman -Syu --noconfirm; echo "pacman rc=$?"'
hdr "3. workaround: IgnorePkg = xorg-server xorg-server-common xf86-input-libinput"
R 'sed -i "s/^IgnorePkg = .*/IgnorePkg = xorg-server xorg-server-common xf86-input-libinput/" /etc/pacman.conf; grep -n "^IgnorePkg" /etc/pacman.conf; pacman -Syu --noconfirm > /root/ignorepkg-syu.log 2>&1; echo "pacman rc=$?"; grep -E "^(warning|error|:: |Packages|Total)" /root/ignorepkg-syu.log | cut -c1-400'
R 'cat /root/ignorepkg-syu.log' > $D/repro-ignorepkg-syu.log
versions
hdr "4. pacman -Syu again with the workaround in place"
R 'pacman -Syu --noconfirm; echo "pacman rc=$?"'
restore_servers
hdr "5. restart: Xorg and the Qubes modules after the held-back upgrade"
restart_and_xorg
echo "== done $(date -u +%FT%TZ)"
