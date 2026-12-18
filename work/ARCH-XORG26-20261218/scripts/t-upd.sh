#!/bin/bash
set -u
D=/root/e2e/ARCH-XORG26-20261218
C=e2e-archxorg26-upd
R() { timeout 1800 qvm-run -p -u root "$C" "$1"; }
hdr() { echo; echo "######## $1 ($(date -u +%FT%TZ))"; }
echo "== $C on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
R 'echo "Server = file:///srv/mirror/repo" > /etc/pacman.d/mirrorlist; sed -i "s|^Server = .*|Server = file:///srv/mirror/repo|" /etc/pacman.d/90-qubes-current.conf.disabled; pacman -Q xorg-server qubes-vm-gui'
hdr "1. qubes-vm-update on the template up to date on 17 Dec"
timeout 1800 qubes-vm-update --targets $C --force-update --show-output --no-progress 2>&1 | tail -40; echo "qubes-vm-update rc=${PIPESTATUS[0]}"
timeout 300 qvm-start $C > /dev/null 2>&1
R 'pacman -Q xorg-server qubes-vm-gui'
hdr "2. qubes-vm-update with IgnorePkg = xorg-server xorg-server-common xf86-input-libinput"
R 'sed -i "s/^\\[options\\]$/[options]\\nIgnorePkg = xorg-server xorg-server-common xf86-input-libinput/" /etc/pacman.conf; grep -n "^IgnorePkg" /etc/pacman.conf'
timeout 1800 qubes-vm-update --targets $C --force-update --show-output --no-progress 2>&1 | tail -30; echo "qubes-vm-update rc=${PIPESTATUS[0]}"
timeout 300 qvm-start $C > /dev/null 2>&1
R 'pacman -Q xorg-server xorg-server-common xf86-input-libinput qubes-vm-gui libzip tdb'
echo "== done $(date -u +%FT%TZ)"
