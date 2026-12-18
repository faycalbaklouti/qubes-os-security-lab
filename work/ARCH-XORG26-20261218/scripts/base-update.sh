#!/bin/bash
set -u
C=e2e-archxorg26-base
R() { timeout 1800 qvm-run -p -u root $C "$1"; }
echo "== $(date -u +%FT%TZ) $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
R 'cat > /root/pacman-s1.conf <<EOF
[options]
HoldPkg     = pacman glibc
Architecture = auto
CheckSpace
ParallelDownloads = 5
DownloadUser = alpm
SigLevel    = Required DatabaseOptional
LocalFileSigLevel = Optional
NoUpgrade = etc/pam.d/su-l
[core]
Server = file:///srv/mirror-s1/repo
[extra]
Server = file:///srv/mirror-s1/repo
[multilib]
SigLevel = PackageRequired
Server = file:///srv/mirror-s1/repo
[qubes-r4.3-current]
Server = file:///srv/mirror-s1/repo
EOF
pacman --config /root/pacman-s1.conf -Syu --noconfirm > /root/s1-upgrade.log 2>&1; echo "pacman -Syu (17 Dec snapshot) rc=$?"; grep -E "^(error|warning|:: )" /root/s1-upgrade.log | head -20; tail -3 /root/s1-upgrade.log
pacman -Q xorg-server xorg-server-common xf86-input-libinput qubes-vm-gui qubes-vm-core
rm -rf /srv/mirror-s1 /root/pacman-s1.conf; pacman -Scc --noconfirm > /dev/null 2>&1; df -h / | tail -1'
R 'cat /root/s1-upgrade.log' > /root/e2e/ARCH-XORG26-20261218/base-s1-upgrade.log
timeout 300 qvm-shutdown --wait $C && echo "shut down"
timeout 300 qvm-start $C && echo "restarted"
sleep 15
R 'grep -E "X.Org X Server|Loading /usr/lib/xorg/modules/(drivers|input)|compiled for|ABI class: X.Org (Video|XInput)|\\(EE\\)" /var/log/Xorg.0.log | head -20; systemctl is-active qubes-gui-agent'
R 'tar -C /var/lib/pacman -czf - local' > /root/e2e/ARCH-XORG26-20261218/base-localdb.tar.gz
ls -la /root/e2e/ARCH-XORG26-20261218/base-localdb.tar.gz
timeout 300 qvm-shutdown --wait $C && echo "shut down"
echo "== done $(date -u +%FT%TZ)"
