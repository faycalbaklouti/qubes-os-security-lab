#!/bin/bash
# run 1 dom0 helper: switch 00-qubes-ignore-devices.rules between the stock file and the SD-card fix, reload udev.
# Usage: u32-udevrule.sh stock|fixed   (fixed = the file from the patch branch, installed only over upstream's stock)
set -eu
F=/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
S=/root/test/fix
[ -e "$S/00-qubes-ignore-devices.rules.stock" ] || cp -a "$F" "$S/00-qubes-ignore-devices.rules.stock"
if ! cmp -s "$S/00-qubes-ignore-devices.rules.stock" "$S/00-qubes-ignore-devices.rules.stock-expected"; then
  echo "saved stock file differs from upstream main's; not touching $F"
  diff -u "$S/00-qubes-ignore-devices.rules.stock-expected" "$S/00-qubes-ignore-devices.rules.stock" || true
  exit 1
fi
case "${1:?stock|fixed}" in
stock) install -m 0644 "$S/00-qubes-ignore-devices.rules.stock" "$F" ;;
fixed) install -m 0644 "$S/00-qubes-ignore-devices.rules.fixed" "$F" ;;
*) echo "usage: $0 stock|fixed" >&2; exit 2 ;;
esac
udevadm control --reload
echo "### $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) installed: $1"
sha256sum "$S/00-qubes-ignore-devices.rules.stock" "$S/00-qubes-ignore-devices.rules.fixed" "$F"
rpm -qf "$F"
rpm -V qubes-core-dom0-linux | grep ignore-devices || echo "rpm -V qubes-core-dom0-linux: 00-qubes-ignore-devices.rules matches the package"
grep -n -E 'mmc' "$F" || echo "(no mmc rule)"
