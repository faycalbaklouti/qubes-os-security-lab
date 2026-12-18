#!/bin/bash
set -u
C=e2e-archxorg26-inspect
R() { timeout 1800 qvm-run -p -u root "$C" "$1"; }
echo "== $C (template image as installed) on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
R 'echo "Server = file:///srv/mirror/repo" > /etc/pacman.d/mirrorlist; sed -i "s|^Server = .*|Server = file:///srv/mirror/repo|" /etc/pacman.d/90-qubes-current.conf.disabled; pacman -Q xorg-server qubes-vm-gui'
R 'pacman -Syu --noconfirm 2>&1 | grep -v -E "^ .* downloading"; echo "pacman rc=${PIPESTATUS[0]}"'
timeout 300 qvm-shutdown --wait $C && echo "shut down"
