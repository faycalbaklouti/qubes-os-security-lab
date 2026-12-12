#!/bin/bash
# Run in bare-metal host dom0 as root: install_nk.sh <kver>
# Expects /root/e2e/GX-misc/<kver>.tar (lib/modules/<kver> + boot/vmlinuz-<kver>).
# Never extracts into /: the archive is unpacked into a staging dir and only
# /lib/modules/<kver> and /boot/vmlinuz-<kver> are copied in (as root, go-w),
# then removed again after qubes-prepare-vm-kernel. Checks the /lib symlink.
set -euo pipefail
K=$1
W=/root/e2e/GX-misc
exec 9>/root/e2e/LOCK
flock 9
echo "== $(date -u) lock taken boot_id=$(cat /proc/sys/kernel/random/boot_id)"
[ -L /lib ] || { echo "ABORT: /lib is not a symlink"; exit 1; }
BOOTSTAT=$(stat -c '%U:%G %a' /boot)
for p in /lib/modules/$K /boot/vmlinuz-$K /var/lib/qubes/vm-kernels/$K; do
  [ ! -e "$p" ] || { echo "exists already: $p"; exit 1; }
done
S=$(mktemp -d /var/tmp/gxmisc-stage.XXXXXX)
tar -C "$S" --no-same-owner -xf $W/$K.tar
[ -d "$S/lib/modules/$K" ] && [ -f "$S/boot/vmlinuz-$K" ] || { echo "bad archive"; rm -rf "$S"; exit 1; }
chown -R root:root "$S/lib/modules/$K" "$S/boot/vmlinuz-$K"
chmod -R go-w "$S/lib/modules/$K"
mv "$S/lib/modules/$K" "/lib/modules/$K"
install -m 0644 "$S/boot/vmlinuz-$K" "/boot/vmlinuz-$K"
rm -rf "$S"
rc=0
qubes-prepare-vm-kernel "$K" || rc=$?
rm -rf "/lib/modules/$K" "/boot/vmlinuz-$K"
[ -L /lib ] || { echo "ALERT: /lib is no longer a symlink"; rc=2; }
[ "$(stat -c '%U:%G %a' /boot)" = "$BOOTSTAT" ] || { echo "ALERT: /boot owner/mode changed"; rc=2; }
ls -la /var/lib/qubes/vm-kernels/$K
echo "== $(date -u) done rc=$rc"
echo "$(date -u +%FT%TZ) GX-misc installed vm-kernel $K (remove: rm -rf /var/lib/qubes/vm-kernels/$K)" >> /root/e2e/SWAP.log
exit $rc
