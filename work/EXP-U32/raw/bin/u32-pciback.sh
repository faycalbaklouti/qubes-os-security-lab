#!/bin/bash
# EXP-U32 dom0 helper: switch qubes-pciback.sh between the stock file and the class-0805 fix (patch from the lane).
# Usage: u32-pciback.sh stock|fixed     (the stock copy is saved on first use; the fix is applied with patch(1))
set -eu
F=/usr/lib/dracut/modules.d/90qubes-pciback/qubes-pciback.sh
S=/root/completion-20261212/EXP-U32/fix
mkdir -p "$S"
[ -e "$S/qubes-pciback.sh.stock" ] || cp -a "$F" "$S/qubes-pciback.sh.stock"
case "${1:?stock|fixed}" in
stock) install -m 0755 "$S/qubes-pciback.sh.stock" "$F" ;;
fixed)
  cp "$S/qubes-pciback.sh.stock" "$S/qubes-pciback.sh.fixed"
  patch -p3 --no-backup-if-mismatch "$S/qubes-pciback.sh.fixed" < "$S/0001-pciback-0805.patch"
  install -m 0755 "$S/qubes-pciback.sh.fixed" "$F" ;;
*) echo "usage: $0 stock|fixed" >&2; exit 2 ;;
esac
echo "### $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) installed: $1"
sha256sum "$S/qubes-pciback.sh.stock" "$F"
rpm -qf "$F"
rpm -V qubes-core-dom0-linux | grep pciback || echo "rpm -V qubes-core-dom0-linux: pciback hook matches the package"
grep -n "re='" "$F"
