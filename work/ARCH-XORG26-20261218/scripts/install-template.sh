#!/bin/bash
set -u
D=/root/e2e/ARCH-XORG26-20261218
LANE=ARCH-XORG26-20261218
F=$D/qubes-template-archlinux-4.3.0-202608190001.noarch.rpm
BID=$(cat /proc/sys/kernel/random/boot_id)
PKGS="qubes-core-dom0 qubes-core-dom0-linux qubes-gui-daemon qubes-core-admin-client qubes-repo-templates"
exec 9>/root/e2e/LOCK
echo "$(date -u +%FT%TZ) waiting for LOCK"
flock -w 5400 9 || { echo "LOCK timeout"; exit 1; }
echo "$(date -u +%FT%TZ) got LOCK"
echo "$(date -u +%FT%TZ) $LANE START: qvm-template install of archlinux 4.3.0-202608190001 (templates-community-testing) from a local signed RPM, community key; no dom0 package change; holding LOCK (boot_id $BID, KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null))" >> /root/e2e/SWAP.log
rpm -V $PKGS > $D/rpmV-before.txt 2>&1; echo "rpm -V before rc=$?"
timeout 1800 qvm-template --keyring /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community install "$F" > $D/qvm-template-install.log 2>&1
RC=$?
echo "qvm-template rc=$RC"; tail -5 $D/qvm-template-install.log
rpm -V $PKGS > $D/rpmV-after.txt 2>&1
if cmp -s $D/rpmV-before.txt $D/rpmV-after.txt; then V="rpm -V unchanged"; else V="rpm -V CHANGED"; diff $D/rpmV-before.txt $D/rpmV-after.txt; fi
echo "$V"; cat $D/rpmV-after.txt
rpm -q qubes-template-archlinux
qvm-prefs archlinux 2>&1 | grep -E "^(netvm|memory|maxmem|kernel|virt_mode|installed_by_rpm) " 
echo "$(date -u +%FT%TZ) $LANE END: template archlinux installed rc=$RC (removed with qvm-template remove at the end of the lane), $V, LOCK released (boot_id $BID)" >> /root/e2e/SWAP.log
echo "$(date -u +%FT%TZ) done"
