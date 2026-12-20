#!/bin/bash
set -u
C=e2e-c11425-tpl
echo "== CLOSE-11425-20261220 t1 on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "$(date -u +%FT%TZ) CLOSE-11425-20261220 START: throwaway clone $C of template archlinux for a pacman -Syu re-test (no dom0 package change)" >> /root/e2e/SWAP.log
qvm-check $C >/dev/null 2>&1 || timeout 900 qvm-clone archlinux $C; echo "clone rc=$?"
qvm-prefs $C label black >/dev/null
timeout 300 qvm-start $C; echo "start rc=$?"
R() { timeout 600 qvm-run -p -u root "$C" "$1"; }
R 'echo "qube boot_id $(cat /proc/sys/kernel/random/boot_id)"; cat /etc/os-release | head -2; pacman -Q xorg-server xorg-server-common xf86-input-libinput qubes-vm-gui qubes-vm-core pacman linux 2>&1; echo; grep -E "^\[|^Include|^Server|^SigLevel|^IgnorePkg" /etc/pacman.conf /etc/pacman.d/*.conf* 2>&1; echo; tail -3 /var/log/pacman.log'
R 'tar -C /var/lib/pacman -czf - local' > /root/e2e/c11425-localdb.tar.gz; echo "localdb bytes $(stat -c %s /root/e2e/c11425-localdb.tar.gz)"
