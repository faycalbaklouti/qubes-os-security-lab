#!/bin/bash
C=e2e-archxorg26-udd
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
hdr "1. upgrade everything except the X server packages"
R 'pacman -Syu --noconfirm --ignore xorg-server,xorg-server-common,xf86-input-libinput > /root/udd-syu.log 2>&1; echo "pacman rc=$?"; grep -E "^(warning|error)" /root/udd-syu.log | head'
hdr "2. force xorg-server 26.1.0-4 in past the dependency of the unfixed qubes-vm-gui 4.3.21-1"
R 'cd /srv/mirror/repo && pacman -Udd --noconfirm xorg-server-26.1.0-4-x86_64.pkg.tar.zst xorg-server-common-26.1.0-4-x86_64.pkg.tar.zst xf86-input-libinput-1.5.0-3-x86_64.pkg.tar.zst 2>&1 | grep -v -E "^ *\\(|checking|loading|resolving|looking"; echo "pacman -Udd rc=$?"'
versions
R 'pacman -Dk 2>&1 | head -5'
restore_servers
hdr "3. restart: do the 4.3.21-1 modules (built for ABI 25.2/24.4) load in Xorg 26.1?"
restart_and_xorg
R 'cat /var/log/Xorg.0.log' > $D/udd-Xorg.0.log
R 'journalctl -b -u qubes-gui-agent --no-pager | tail -15'
echo "== done $(date -u +%FT%TZ)"
