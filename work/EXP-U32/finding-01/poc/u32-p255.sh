#!/bin/bash
# EXP-U32 dom0 helper: apply or revert QubesOS/qubes-core-admin-linux#255 (LVM devices file in the hostonly initramfs)
# on the installed 90qubes-udev dracut module.  Usage: u32-p255.sh apply|revert
set -eu
F=/usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
S=/root/completion-20261212/EXP-U32/fix
[ -e "$S/module-setup.sh.stock" ] || cp -a "$F" "$S/module-setup.sh.stock"
case "${1:?apply|revert}" in
revert) install -m 0755 "$S/module-setup.sh.stock" "$F" ;;
apply)
  cp "$S/module-setup.sh.stock" "$S/module-setup.sh.p255"
  patch --no-backup-if-mismatch "$S/module-setup.sh.p255" < "$S/0001-p255-lvm-devices-file.patch"
  install -m 0755 "$S/module-setup.sh.p255" "$F" ;;
*) echo "usage: $0 apply|revert" >&2; exit 2 ;;
esac
echo "### $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) 90qubes-udev: $1"
sha256sum "$S/module-setup.sh.stock" "$F"
rpm -qf "$F"
rpm -V qubes-core-dom0-linux | grep 90qubes-udev || echo "rpm -V qubes-core-dom0-linux: 90qubes-udev/module-setup.sh matches the package"
cat "$F"
