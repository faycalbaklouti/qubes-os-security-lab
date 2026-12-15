#!/bin/bash
# EXP-U32 dom0 helper: switch 00-qubes-ignore-devices.rules between the stock file and the SD-card fix, reload udev.
# Usage: u32-udevrule.sh stock|fixed     (the stock copy is saved on first use; the fix is applied with patch(1))
set -eu
F=/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
S=/root/completion-20261212/EXP-U32/fix
mkdir -p "$S"
[ -e "$S/00-qubes-ignore-devices.rules.stock" ] || cp -a "$F" "$S/00-qubes-ignore-devices.rules.stock"
case "${1:?stock|fixed}" in
stock) install -m 0644 "$S/00-qubes-ignore-devices.rules.stock" "$F" ;;
fixed)
  cp "$S/00-qubes-ignore-devices.rules.stock" "$S/00-qubes-ignore-devices.rules.fixed"
  patch --no-backup-if-mismatch "$S/00-qubes-ignore-devices.rules.fixed" < "$S/0001-udev-sd.patch"
  install -m 0644 "$S/00-qubes-ignore-devices.rules.fixed" "$F" ;;
*) echo "usage: $0 stock|fixed" >&2; exit 2 ;;
esac
udevadm control --reload
echo "### $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) installed: $1"
sha256sum "$S/00-qubes-ignore-devices.rules.stock" "$F"
rpm -qf "$F"
rpm -V qubes-core-dom0-linux | grep ignore-devices || echo "rpm -V qubes-core-dom0-linux: 00-qubes-ignore-devices.rules matches the package"
grep -n -E 'mmc|SD' "$F" || echo "(no SD rule)"
