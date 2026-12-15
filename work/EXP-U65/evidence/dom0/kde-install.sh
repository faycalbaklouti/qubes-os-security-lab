#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U65
exec > >(tee -a $L/kde-install.log) 2>&1
echo "== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) KDE install as kde.rst: qubes-dom0-update kde-settings-qubes (-y for the script)"
rpm -qa | sort > $L/rpmqa-before-kde.txt
echo "packages before: $(wc -l < $L/rpmqa-before-kde.txt)"
timeout 3600 qubes-dom0-update -y kde-settings-qubes
rc=$?
rpm -qa | sort > $L/rpmqa-after-kde.txt
echo "packages after: $(wc -l < $L/rpmqa-after-kde.txt)"
comm -13 $L/rpmqa-before-kde.txt $L/rpmqa-after-kde.txt > $L/rpmqa-added-by-kde.txt
comm -23 $L/rpmqa-before-kde.txt $L/rpmqa-after-kde.txt > $L/rpmqa-removed-or-upgraded-by-kde.txt
echo "added: $(wc -l < $L/rpmqa-added-by-kde.txt) removed-or-upgraded: $(wc -l < $L/rpmqa-removed-or-upgraded-by-kde.txt)"
rpm -q kde-settings-qubes plasma-breeze-qubes plasma-workspace plasma-workspace-x11 kwin-x11 kwin kscreenlocker sddm qubes-core-admin-client 2>&1
ls /usr/share/xsessions/ /usr/share/wayland-sessions/ 2>&1
ls /etc/xdg/autostart/ | grep -i -E 'qvm|qubes'
echo "KDE_INSTALL_DONE rc=$rc $(date -u +%FT%TZ)"
