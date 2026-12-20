#!/bin/bash
set -u
D=/root/e2e/run
T=arch-published
IMG=$D/builder/build/qubeized_images/archlinux/root.img
echo "== import step 2 on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
ls -ls "$IMG"
sha256sum "$IMG"
qvm-volume import --size="$(stat -c %s "$IMG")" "$T:root" "$IMG"; echo "import rc=$?"
qvm-volume info "$T:root" | grep -E '^(size|usage|pool|vid)'
rm -rf "$D/builder" "$D/rpmdb"
ls -la "$D"
echo "== done $(date -u +%FT%TZ)"
