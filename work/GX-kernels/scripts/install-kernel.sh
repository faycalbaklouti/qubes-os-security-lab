#!/bin/bash
# Run in perf2bm dom0 as root: install-kernel.sh <kver>
# Expects /root/e2e/GX-build/<kver>.tar (lib/modules/<kver> + boot/vmlinuz-<kver>).
set -euo pipefail
K=$1
W=/root/e2e/GX-build
exec 9>/root/e2e/LOCK
flock 9
echo "== $(date -u) lock taken"
for p in /lib/modules/$K /boot/vmlinuz-$K /var/lib/qubes/vm-kernels/$K; do
  [ ! -e "$p" ] || { echo "exists already: $p"; exit 1; }
done
rc=0
tar -C / --no-same-permissions -xf $W/$K.tar
chmod -R go-w /lib/modules/$K /boot/vmlinuz-$K
chown -R root:root /lib/modules/$K /boot/vmlinuz-$K
qubes-prepare-vm-kernel "$K" || rc=$?
rm -rf "/lib/modules/$K" "/boot/vmlinuz-$K"
ls -la /var/lib/qubes/vm-kernels/$K
ls /lib/modules /boot | grep -c gx || true
echo "== $(date -u) done rc=$rc"
exit $rc
