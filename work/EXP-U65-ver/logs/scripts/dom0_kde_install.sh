#!/bin/bash
set -eu
L=/root/completion-20261212/EXP-U65-ver
mkdir -p "$L"
exec > >(tee -a "$L/kde-install.log") 2>&1
echo "== $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) hostname=$(hostname) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
rpm -qa | sort > "$L/rpmqa-before.txt"
qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only > "$L/security-testing-check.txt" 2>&1 || true
cat "$L/security-testing-check.txt" | tail -25
timeout 3600 qubes-dom0-update -y kde-settings-qubes
rc=$?
rpm -qa | sort > "$L/rpmqa-after.txt"
comm -13 "$L/rpmqa-before.txt" "$L/rpmqa-after.txt" > "$L/rpmqa-added.txt"
comm -23 "$L/rpmqa-before.txt" "$L/rpmqa-after.txt" > "$L/rpmqa-removed-upgraded.txt"
echo "packages_before=$(wc -l < "$L/rpmqa-before.txt") packages_after=$(wc -l < "$L/rpmqa-after.txt") added=$(wc -l < "$L/rpmqa-added.txt") removed_or_upgraded=$(wc -l < "$L/rpmqa-removed-upgraded.txt")"
rpm -q kde-settings-qubes plasma-breeze-qubes plasma-workspace plasma-workspace-x11 kwin-x11 kwin-common kscreenlocker qubes-gui-daemon qubes-core-qrexec-dom0 qubes-core-dom0 qubes-core-admin-client qubes-notification-daemon
ls -la /usr/share/xsessions/ /etc/xdg/autostart/*qubes* /etc/xdg/autostart/*qvm* 2>&1 || true
echo "KDE_INSTALL_COMPLETE rc=$rc $(date -u +%FT%TZ)"
