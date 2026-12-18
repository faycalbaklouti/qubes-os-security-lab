#!/bin/bash
set -u
D=/root/e2e/ARCH-XORG26-20261218
LANE=ARCH-XORG26-20261218
BID=$(cat /proc/sys/kernel/random/boot_id)
PKGS="qubes-core-dom0 qubes-core-dom0-linux qubes-gui-daemon qubes-core-admin-client qubes-repo-templates"
exec 9>/root/e2e/LOCK
flock -w 3600 9 || { echo "LOCK timeout"; exit 1; }
echo "$(date -u +%FT%TZ) $LANE NOTE: the START/END pair just before this line removed nothing (qvm-template rejected -y after the subcommand, rc 2; rpm -V unchanged)" >> /root/e2e/SWAP.log
echo "$(date -u +%FT%TZ) $LANE START: qvm-template --yes remove archlinux (installed by this lane at 09:28Z; its clones are independent), holding LOCK (boot_id $BID)" >> /root/e2e/SWAP.log
rpm -V $PKGS > $D/rpmV-before-remove.txt 2>&1
timeout 900 qvm-template --yes remove archlinux > $D/qvm-template-remove.log 2>&1; RC=$?
echo "qvm-template remove rc=$RC"; tail -3 $D/qvm-template-remove.log
rpm -V $PKGS > $D/rpmV-after-remove.txt 2>&1
if cmp -s $D/rpmV-before-remove.txt $D/rpmV-after-remove.txt; then V="rpm -V unchanged"; else V="rpm -V CHANGED"; diff $D/rpmV-before-remove.txt $D/rpmV-after-remove.txt; fi
echo "$V"; echo "archlinux present: $(qvm-check archlinux > /dev/null 2>&1 && echo yes || echo no)"
echo "$(date -u +%FT%TZ) $LANE END: template archlinux removed rc=$RC, $V, LOCK released (boot_id $BID)" >> /root/e2e/SWAP.log
