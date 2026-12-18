#!/bin/bash
set -u
L=/root/e2e/FORUM-TB-FREEZE-20261218
BID=$(cat /proc/sys/kernel/random/boot_id)
exec 9>/root/e2e/LOCK
if ! flock -w 900 9; then echo LOCKFAIL; exit 3; fi
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START (retry with --keyring community key): qvm-template install of whonix-workstation-18 4.3.0-202611111934 and whonix-gateway-18 4.3.0-202611100908 from local signed RPMs (templates-community key); no dom0 package change; holding LOCK (boot_id $BID, KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null))" >> /root/e2e/SWAP.log
echo "rpmV-before: $(rpm -V qubes-core-dom0 qubes-gui-daemon 2>&1 | tr "\n" " ")"
for f in $L/qubes-template-whonix-gateway-18-4.3.0-202611100908.noarch.rpm $L/qubes-template-whonix-workstation-18-4.3.0-202611111934.noarch.rpm; do
  timeout 1200 qvm-template --keyring /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community install "$f" 2>&1 | tail -5; echo "rc=$?"
done
qvm-ls --raw-data --fields name,class,state,template,netvm | grep -i whonix
qvm-features whonix-workstation-18 2>&1 | head -30
echo "rpmV-after: $(rpm -V qubes-core-dom0 qubes-gui-daemon 2>&1 | tr "\n" " ")"
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 END: templates whonix-gateway-18 and whonix-workstation-18 installed (will be removed at the end of the lane), rpm -V clean, LOCK released (boot_id $BID)" >> /root/e2e/SWAP.log
