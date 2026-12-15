#!/bin/sh
# Runs in dom0: boot builder-tpl with a long qrexec timeout and show why qubes-rootfs-resize failed there
for vm in builder-tpl work-qubesos; do qvm-prefs "$vm" qrexec_timeout 900; done
echo "start $(date -u +%FT%TZ)"
qvm-start --skip-if-running builder-tpl
echo "up $(date -u +%FT%TZ)"
qvm-run -q -p -u root builder-tpl 'systemctl status qubes-rootfs-resize --no-pager -l | tail -20; journalctl -b -u qubes-rootfs-resize --no-pager | tail -25; lsblk; df -h /; cat /usr/lib/qubes/resize-rootfs-if-needed.sh 2>/dev/null | head -40'
