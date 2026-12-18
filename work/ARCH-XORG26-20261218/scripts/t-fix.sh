#!/bin/bash
C=e2e-archxorg26-fix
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
R 'printf "[qubes-test]\nSigLevel = Optional TrustAll\nServer = file:///srv/mirror/repo\n" > /etc/pacman.d/80-qubes-test.conf; echo "repo order: $(pacman-conf --repo-list | tr "\n" " ")"'
hdr "1. pacman -Syu with qubes-vm-gui 4.3.21 rebuilt from #282 (qubes-test repo) against the 18 Dec repositories"
versions
R 'pacman -Syu --noconfirm > /root/fix-syu.log 2>&1; echo "pacman rc=$?"; grep -E "^(warning|error|:: |Packages|Total)" /root/fix-syu.log | cut -c1-600; grep -o -E "(xorg-server|xorg-server-common|xf86-input-libinput|qubes-vm-gui)-[0-9][^ ]*" /root/fix-syu.log | sort -u'
R 'cat /root/fix-syu.log' > $D/fix-syu.log
R 'pacman -S --noconfirm --needed xorg-xev xclip > /root/tools.log 2>&1; echo "test tools rc=$?"'
versions
R 'pacman -Qi qubes-vm-gui | grep -E "^(Version|Depends On|Build Date|Packager)"; pacman -Qi xorg-server | grep -E "^(Version|Provides)"'
restore_servers
hdr "2. restart: Xorg and the Qubes modules"
restart_and_xorg
R 'grep -c "ABI major version" /var/log/Xorg.0.log || true'
R 'cat /var/log/Xorg.0.log' > $D/fix-Xorg.0.log
echo "== done $(date -u +%FT%TZ)"
